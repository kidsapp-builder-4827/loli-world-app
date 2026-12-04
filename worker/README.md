# AI proxy

Deploy worker.js as a Cloudflare Worker, add the secret GEMINI_KEY (Google AI Studio key) and a KV namespace bound as LIMITS.
Then set packs/config.json to {"aiEnabled": true, "aiEndpoint": "https://<worker>.workers.dev"}. The app picks it up on launch.
Never put the key in this repo or in the app.
