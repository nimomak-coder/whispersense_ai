# Security Overview — WhisperSense AI

- **No Client Secrets:** `GEMINI_API_KEY` lives strictly in backend environment variables (`backend/.env` or Cloud Run secrets).
- **Stateless AI Calls:** Every Gemini Interactions API request sets `store: false`.
- **Rate Limiting:** Backend enforces per-IP/user request rate limits and daily free session quotas.
- **No Sensitive Logging:** Transcripts, audio, and images are never written to console logs or analytics.
- **App Check & Auth Ready:** Headers `Authorization` and `X-Firebase-AppCheck` are supported in both `ApiService` and backend CORS rules.
- **No Autonomous Execution:** AI output is strictly advisory text.
