# Smalltalk Web

This tree lives on the `web` branch. iOS without auth is `main`; iOS with local login is `auth-enabled`.

Smalltalk Web is the bilingual browser edition of the iOS conversation-practice app. It keeps the ticket metaphor, five-section product structure, sharing studio, and English-first practice flow while adapting the layout for phone, tablet, and desktop browsers.

## Local development

Requirements: Node.js 24+ and pnpm 11+.

```sh
cd web
corepack enable
pnpm install
cp .env.example .env
pnpm validate:content
pnpm dev
```

The client runs at `http://localhost:5173` and proxies `/api` and the speech WebSocket to `http://localhost:8787`. No API key is required: practice uses a deterministic local partner, speech recognition falls back to the browser, and TTS falls back to `speechSynthesis`.

Useful checks:

```sh
pnpm typecheck
pnpm test
pnpm build
pnpm start
```

After `pnpm build`, the Fastify process at port 8787 serves the client, REST API, WebSocket, PWA manifest, and deep links from one origin.

## Shared content

`../shared/content/cards.json` and `../shared/content/trending.json` are the only card and Trending data sources for Web and iOS. The companion JSON Schemas document the file format; the TypeScript validator also enforces unique IDs, known tags, exactly four distinct tone variants, and non-empty English/Chinese fields.

Content rules:

- Do not change an existing card ID or reorder cards without a persistence and daily-card migration.
- Every UI-facing content field must contain both `en` and `zhCN`.
- English practice lines use `{ "text": "...", "translation": "..." }`; `text` is always the spoken English.
- Run `pnpm validate:content` before building. Validation fails instead of silently falling back to another language.
- iOS decodes the same JSON but deliberately maps only the English UI fields. The Widget reads the same `cards.json` resource.

## Language and storage behavior

The first Web visit chooses `zh-CN` only when the browser language starts with `zh`; every other browser language starts in English. The segmented language control updates the UI, `<html lang>`, dates, relative times, labels, errors, and share posters immediately. English dialogue remains the primary training content in both modes. In Chinese mode, translations and coaching appear as Chinese auxiliary copy.

Locale, tone, saved cards, recent cards, and practice sessions are stored in IndexedDB (`smalltalk-web`, schema version 2). Practice history is capped at 40 sessions and 80 turns; Saved can resume, delete, or export sessions as JSON. There is no account, iOS import, cloud sync, cross-browser sync, notification registration, Widget, or Today shortcut. The service worker caches the application shell and lazily caches self-hosted fonts; generated practice content is not an offline cloud feature.

## API surface

- `GET /api/health`
- `GET /api/capabilities`
- `POST /api/practice/opening`
- `POST /api/practice/reply`
- `WS /api/speech/asr`
- `POST /api/speech/tts`

Provider credentials stay on the server. Requests are schema-validated and rate-limited; security headers, body/audio caps, WebSocket origin checks, and provider timeouts are enabled. Logs redact authorization, practice history, and TTS text. The partner reply is always short English; `locale` controls only coaching and API error language.

## Production

Build from the repository root so the image can copy shared content:

```sh
cp web/.env.example web/.env
docker compose -f web/docker-compose.yml up --build -d
curl http://localhost:8787/api/health
```

The multi-stage image runs one unprivileged Node process and contains only the deployed server, built client, and shared content. For microphone access outside `localhost`, terminate HTTPS in front of the container. `deploy/nginx.conf.example` includes WebSocket forwarding and an HTTPS template; replace the host and certificate paths before enabling it.
