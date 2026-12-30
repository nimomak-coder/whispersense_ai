# Data Flow — WhisperSense AI

1. **User Action:** User explicitly accepts the first-launch disclosure and taps **Start Live Co-Pilot**.
2. **In-Memory Capture:** Speech-to-text (and optional single camera frame capture) is buffered temporarily in memory only.
3. **Encrypted Transport:** Payload is sent via HTTPS to the WhisperSense AI backend (`/v1/interactions/analyze`). No API keys are stored in the mobile app.
4. **AI Processing:** Backend forwards the request to the Gemini Interactions API (`gemini-4-hydrogen`, fallback `gemini-2.5-flash`) with `store: false`.
5. **Response & Alert:** Short structured advice is returned, sorted by urgency, shown in the UI, and optionally whispered via local TTS / haptic vibration.
6. **Cleanup:** Stopping a session clears in-memory speech buffers immediately. No audio, video, or transcripts are logged or persisted.
