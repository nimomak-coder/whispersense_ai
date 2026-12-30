'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createServer, heuristicFallback } = require('./server');

test('heuristicFallback detects OTP scam warning', () => {
  const result = heuristicFallback('Please read me your OTP verification code', 'en');
  assert.equal(result[0].level, 'critical');
  assert.match(result[0].text, /OTP/i);
});

test('backend health, usage limit, reward claim, and analyze endpoints work', async () => {
  const server = createServer();
  await new Promise((resolve) => server.listen(0, resolve));
  const { port } = server.address();
  const base = `http://127.0.0.1:${port}`;
  const headers = {
    'Content-Type': 'application/json',
    'X-Client-User-Id': 'test-user-1',
  };

  try {
    // Health
    const health = await fetch(`${base}/v1/health`).then((r) => r.json());
    assert.equal(health.status, 'ok');
    assert.equal(health.storeDisabled, true);

    // Start 3 sessions (allowed)
    for (let i = 0; i < 3; i++) {
      const r = await fetch(`${base}/v1/usage/start`, { method: 'POST', headers });
      assert.equal(r.status, 200);
    }
    // 4th session should be blocked
    const blocked = await fetch(`${base}/v1/usage/start`, { method: 'POST', headers });
    assert.equal(blocked.status, 429);

    // Claim reward grants +1 bonus session
    const claim = await fetch(`${base}/v1/rewards/claim`, {
      method: 'POST',
      headers,
      body: JSON.stringify({ rewardToken: 'valid-reward-token-123' }),
    });
    assert.equal(claim.status, 200);
    const claimData = await claim.json();
    assert.equal(claimData.bonusSessions, 1);

    // Analyze endpoint returns stateless advice
    const analyze = await fetch(`${base}/v1/interactions/analyze`, {
      method: 'POST',
      headers,
      body: JSON.stringify({
        mode: 'scam_alert',
        language: 'en',
        transcript: 'Send the OTP urgently right now',
      }),
    });
    assert.equal(analyze.status, 200);
    const data = await analyze.json();
    assert.equal(data.stored, false);
    assert.ok(Array.isArray(data.advice) && data.advice.length > 0);
  } finally {
    server.close();
  }
});
