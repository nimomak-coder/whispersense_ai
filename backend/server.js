'use strict';

const http = require('node:http');
const crypto = require('node:crypto');

const PORT = Number(process.env.PORT || 8080);
const GEMINI_API_KEY = process.env.GEMINI_API_KEY || '';
const GEMINI_ENDPOINT =
  process.env.GEMINI_INTERACTIONS_ENDPOINT ||
  'https://generativelanguage.googleapis.com/v1beta/interactions';
const GEMINI_MODEL = process.env.GEMINI_MODEL || 'gemini-4-hydrogen';
const GEMINI_FALLBACK_MODEL = process.env.GEMINI_FALLBACK_MODEL || 'gemini-2.5-flash';

const FREE_MAX_SESSIONS_PER_DAY = Number(process.env.FREE_MAX_SESSIONS_PER_DAY || 3);
const FREE_MAX_SECONDS_PER_DAY = Number(process.env.FREE_MAX_SECONDS_PER_DAY || 300);
const RATE_LIMIT_WINDOW_MS = Number(process.env.RATE_LIMIT_WINDOW_MS || 60000);
const RATE_LIMIT_MAX_REQUESTS = Number(process.env.RATE_LIMIT_MAX_REQUESTS || 30);

// In-memory stores (replace with Firestore/Redis in multi-instance production).
const usageStore = new Map();
const rateStore = new Map();
const claimedRewards = new Set();

function utcDayKey() {
  return new Date().toISOString().slice(0, 10);
}

function nextUtcResetIso() {
  const now = new Date();
  const next = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1));
  return next.toISOString();
}

function getUsageRecord(userId) {
  const day = utcDayKey();
  const key = `${userId}:${day}`;
  let rec = usageStore.get(key);
  if (!rec) {
    rec = {
      sessionsUsed: 0,
      secondsUsed: 0,
      bonusSessions: 0,
      isPremium: false,
    };
    usageStore.set(key, rec);
  }
  return rec;
}

function formatUsage(rec) {
  return {
    sessionsUsed: rec.sessionsUsed,
    sessionsLimit: FREE_MAX_SESSIONS_PER_DAY,
    secondsUsed: rec.secondsUsed,
    secondsLimit: FREE_MAX_SECONDS_PER_DAY,
    bonusSessions: rec.bonusSessions,
    isPremium: rec.isPremium,
    resetAtUtc: nextUtcResetIso(),
  };
}

function checkRateLimit(clientKey) {
  const now = Date.now();
  const bucket = rateStore.get(clientKey);
  if (!bucket || now - bucket.windowStart > RATE_LIMIT_WINDOW_MS) {
    rateStore.set(clientKey, { windowStart: now, count: 1 });
    return true;
  }
  if (bucket.count >= RATE_LIMIT_MAX_REQUESTS) {
    return false;
  }
  bucket.count += 1;
  return true;
}

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': process.env.ALLOWED_ORIGINS || '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-Client-User-Id, X-Firebase-AppCheck',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Cache-Control': 'no-store',
  });
  res.end(body);
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 5 * 1024 * 1024) {
        reject(new Error('PAYLOAD_TOO_LARGE'));
      }
    });
    req.on('end', () => {
      if (!raw) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new Error('INVALID_JSON'));
      }
    });
    req.on('error', reject);
  });
}

function buildSystemPrompt(mode, language) {
  return [
    'You are WhisperSense AI, a calm real-time situational awareness co-pilot.',
    `Mode: ${mode}. Respond strictly in language code: ${language}.`,
    'Return ONLY a JSON object: {"advice":[{"text":"short actionable tip","level":"info|caution|high|critical","confidence":0.0-1.0,"isUncertain":boolean}]}.',
    'Keep each tip under 14 words. Prioritize urgent safety warnings first.',
    'Never claim certainty when evidence is weak. Distinguish suspicious behavior from confirmed fraud.',
  ].join(' ');
}

function heuristicFallback(transcript, language) {
  const t = (transcript || '').toLowerCase();
  const isOtp = /\b(otp|one[- ]time password|verification code|pin|cvv)\b/.test(t);
  const isUrgent = /\b(urgent|immediately|now or never|arrest|blocked|suspended|gift card|wire transfer)\b/.test(t);
  const now = new Date().toISOString();

  if (isOtp) {
    return [
      {
        id: crypto.randomUUID(),
        text: language === 'bn' ? 'আপনার OTP কখনো শেয়ার করবেন না।' : 'Do not share your OTP or verification code.',
        level: 'critical',
        confidence: 0.92,
        isUncertain: false,
        timestamp: now,
      },
    ];
  }
  if (isUrgent) {
    return [
      {
        id: crypto.randomUUID(),
        text: language === 'bn' ? 'তিন সেকেন্ড থামুন এবং চাপের মুখে সিদ্ধান্ত নেবেন না।' : 'Pause for three seconds. This may be pressure tactics.',
        level: 'high',
        confidence: 0.78,
        isUncertain: false,
        timestamp: now,
      },
    ];
  }
  return [
    {
      id: crypto.randomUUID(),
      text: language === 'bn' ? 'লিখিত নিশ্চিতকরণ চান এবং নিজে যাচাই করুন।' : 'Ask for written confirmation and verify independently.',
      level: 'info',
      confidence: 0.52,
      isUncertain: true,
      timestamp: now,
    },
  ];
}

async function callGeminiInteractions({ mode, language, transcript, imageBase64 }) {
  if (!GEMINI_API_KEY) {
    return { modelUsed: 'local-fallback', advice: heuristicFallback(transcript, language) };
  }

  const inputParts = [{ text: buildSystemPrompt(mode, language) }];
  if (transcript) {
    inputParts.push({ text: `Live snippet: ${transcript}` });
  }
  if (imageBase64) {
    inputParts.push({
      inlineData: {
        mimeType: 'image/jpeg',
        data: imageBase64,
      },
    });
  }

  const modelsToTry = [GEMINI_MODEL, GEMINI_FALLBACK_MODEL];
  for (const model of modelsToTry) {
    try {
      const resp = await fetch(`${GEMINI_ENDPOINT}?key=${encodeURIComponent(GEMINI_API_KEY)}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model,
          store: false,
          input: inputParts,
        }),
        signal: AbortSignal.timeout(15000),
      });
      if (!resp.ok) continue;
      const data = await resp.json();
      const text = JSON.stringify(data);
      const parsedMatch = text.match(/\{"advice"\s*:\s*\[[\s\S]*?\]\}/);
      if (parsedMatch) {
        const parsed = JSON.parse(parsedMatch[0]);
        if (Array.isArray(parsed.advice) && parsed.advice.length > 0) {
          return { modelUsed: model, advice: parsed.advice };
        }
      }
      return { modelUsed: model, advice: heuristicFallback(transcript, language) };
    } catch {
      // Try next fallback model silently without logging sensitive content.
    }
  }

  return { modelUsed: 'local-fallback', advice: heuristicFallback(transcript, language) };
}

function createServer() {
  return http.createServer(async (req, res) => {
    if (req.method === 'OPTIONS') {
      return sendJson(res, 204, {});
    }

    const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);
    const userId = String(req.headers['x-client-user-id'] || 'anonymous').slice(0, 128);
    const clientIp = String(req.socket.remoteAddress || 'unknown');

    if (!checkRateLimit(`${clientIp}:${userId}`)) {
      return sendJson(res, 429, { error: 'Too many requests. Please slow down.' });
    }

    if (req.method === 'GET' && url.pathname === '/v1/health') {
      return sendJson(res, 200, {
        status: 'ok',
        configuredModel: GEMINI_MODEL,
        geminiConfigured: Boolean(GEMINI_API_KEY),
        storeDisabled: true,
      });
    }

    if (req.method === 'GET' && url.pathname === '/v1/usage') {
      const rec = getUsageRecord(userId);
      return sendJson(res, 200, formatUsage(rec));
    }

    if (req.method === 'POST' && url.pathname === '/v1/usage/start') {
      const rec = getUsageRecord(userId);
      const allowed =
        rec.isPremium ||
        (rec.sessionsUsed < FREE_MAX_SESSIONS_PER_DAY + rec.bonusSessions &&
          rec.secondsUsed < FREE_MAX_SECONDS_PER_DAY);
      if (!allowed) {
        return sendJson(res, 429, {
          error: 'Daily free limit reached.',
          usage: formatUsage(rec),
        });
      }
      rec.sessionsUsed += 1;
      return sendJson(res, 200, formatUsage(rec));
    }

    if (req.method === 'POST' && url.pathname === '/v1/rewards/claim') {
      try {
        const body = await readJsonBody(req);
        const token = String(body.rewardToken || '').trim();
        if (!token || token.length < 8 || claimedRewards.has(token)) {
          return sendJson(res, 400, { error: 'Invalid or already used reward token.' });
        }
        claimedRewards.add(token);
        const rec = getUsageRecord(userId);
        rec.bonusSessions += 1;
        return sendJson(res, 200, formatUsage(rec));
      } catch {
        return sendJson(res, 400, { error: 'Invalid request body.' });
      }
    }

    if (req.method === 'POST' && url.pathname === '/v1/interactions/analyze') {
      try {
        const body = await readJsonBody(req);
        const mode = String(body.mode || 'scam_alert');
        const language = String(body.language || 'en').slice(0, 5);
        const transcript = typeof body.transcript === 'string' ? body.transcript.slice(0, 2000) : '';
        const imageBase64 = typeof body.imageBase64 === 'string' ? body.imageBase64 : '';

        if (!transcript && !imageBase64) {
          return sendJson(res, 400, { error: 'Provide transcript or imageBase64.' });
        }

        const result = await callGeminiInteractions({ mode, language, transcript, imageBase64 });
        return sendJson(res, 200, {
          model: result.modelUsed,
          stored: false,
          advice: result.advice,
        });
      } catch (err) {
        const msg = err && err.message === 'PAYLOAD_TOO_LARGE' ? 'Payload too large.' : 'Invalid request.';
        return sendJson(res, 400, { error: msg });
      }
    }

    return sendJson(res, 404, { error: 'Not found' });
  });
}

if (require.main === module) {
  const server = createServer();
  server.listen(PORT, () => {
    console.log(`WhisperSense AI backend running on http://localhost:${PORT}`);
  });
}

module.exports = { createServer, heuristicFallback };
