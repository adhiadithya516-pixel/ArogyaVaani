# Server setup

1. Install dependencies with `npm install` from this directory.
2. Copy `.env.example` to `.env` and replace each placeholder with the values
   for your local environment. Keep `.env` private and do not commit it.
3. Start the API with `npm start`.

## Gemini configuration

`GEMINI_API_KEY` is the API key used by the server's Google Gemini client.
Create or retrieve a key through Google AI Studio, then put it in the server's
`.env` file. Never put a real key in `.env.example` or source control.

`GEMINI_MODEL` selects the Gemini model used for content generation. The
example defaults to `gemini-3.5-flash-lite`; change it in `.env` to another
model available to your API key when needed. If omitted, the service uses that
same default.
