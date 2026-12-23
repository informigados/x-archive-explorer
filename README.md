# 🗃️ X Archive Explorer

A local-first explorer for archived X (Twitter) posts and replies. The primary workflow uses your official export for local indexing, filtered search, and export.

[![CI](https://github.com/informigados/x-archive-explorer/actions/workflows/ci.yml/badge.svg)](https://github.com/informigados/x-archive-explorer/actions/workflows/ci.yml)
![Python](https://img.shields.io/badge/Python-3.12%2B-3776AB?logo=python&logoColor=white)
![Flask](https://img.shields.io/badge/Flask-3.1-black?logo=flask&logoColor=white)
![Tests](https://img.shields.io/badge/Tests-Pytest-0A9EDC?logo=pytest&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-yellow.svg)
[![DeepWiki](docs/assets/deepwiki.svg)](https://deepwiki.com/informigados/x-archive-explorer)

## 🖼️ Screenshot

![X Archive Explorer in English, showing search filters, navigation icons, and fictional posts](docs/assets/search-english.png)

The screenshot uses fictional posts.

## ✨ Current Status

**Current release** [v1.1.1](https://github.com/informigados/x-archive-explorer/releases/tag/v1.1.1)

- 🔐 Local admin authentication
- 🔑 Sign in with email or username
- 👥 Full user management (create/edit/delete/change password)
- 🧭 Role-based access control (`admin` / `viewer`)
- 🛡️ Protected default user (cannot be deleted; password can be changed)
- 🚦 Login rate limiting (IP-based temporary block after repeated failures)
- 🗂️ Archive/project creation
- 📦 Official X archive import (`.zip` / `.js`) and JSON post import
- 🔁 Reimport modes: `merge` and `overwrite`
- 🧩 Parser/normalizer for posts, replies, hashtags, mentions, URLs, media
- 🗄️ SQLite storage + FTS5 full-text search
- 🔎 Rich filters (date range, author, language, replies/media/links only)
- 🧵 Conversation view by `conversation_id`
- 📤 CSV / JSON / HTML export
- 🧰 Async import queue with worker, retry, progress
- 🖼️ Local media extraction/preview from archive ZIP
- 🌐 Optional sync via official X API (`username`/`user_id`, incremental `since_id`)
- 🧠 Adaptive API rate-limit handling per endpoint + retry/backoff
- 📚 Advanced conversation reply pagination (`next_token`, multiple pages per conversation)
- ⏱️ Conversation reply time-window filter for the last seven days
- 📈 Operational logs + persisted operational metrics (`operation_metrics`)
- 🩺 Runtime probes: `/healthz` (liveness) and `/readyz` (database readiness)
- 🧷 Request correlation with `X-Request-ID` on every response
- 🌍 Default UI in Brazilian Portuguese with language switch (Portuguese/English)

## 🧱 Stack

- Backend: `Flask`
- Database: `SQLite` + `FTS5`
- Frontend: `Jinja2` + CSS
- Auth: `Flask-Login`
- Security: `Flask-WTF` (CSRF), upload validation, upload size limits

## 📁 Project Structure

```text
x-archive-explorer/
├─ app/
├─ instance/
├─ uploads/
├─ migrations/
├─ tests/
├─ run.py
├─ start-x-archive-explorer.bat
└─ docker-compose.yml
```

## ⚙️ Quick Start (Windows, Smart Launcher)

Install Python 3.12 or newer with the Windows Python launcher, then run:

```bat
start-x-archive-explorer.bat
```

What it does automatically:

- Creates `.venv` if missing
- Installs dependencies from `requirements.txt`
- Uses `XAE_PORT` when set or finds a free port between `5000` and `5100`
- Identifies compatible SQLite schemas that predate migration tracking
- Runs DB migrations (`flask db upgrade`)
- Prints current default login variables for local bootstrap
- Opens browser automatically
- Starts the app on the selected port using `waitress` (production-grade WSGI server)

Default local bootstrap access:

- Username: `admin`
- Email: `admin@localhost`
- Password: set by `XAE_ADMIN_PASSWORD` or generated on the first development launch
- The launcher saves a generated password in `instance/bootstrap-admin-password.txt` with restricted local permissions and preserves it on restart.
- Sign in with either the username or the email.

Security recommendation:

- Change the default password immediately after first sign-in.
- Go to **Users** in the top navigation and update the password of the default account.

If the default password no longer works on an existing database, reset it with:

```bash
.venv\Scripts\flask.exe --app run.py reset-user-password --identity admin@localhost --password "<new-password>"
```

If you upgraded code and the app reports outdated schema, run:

```bash
flask --app run.py db upgrade
```

## 🛠️ Manual Local Setup

On Linux or macOS, create a virtual environment and install dependencies:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
export XAE_ADMIN_PASSWORD='<choose a strong password>'
python -m flask --app run.py db upgrade
python run.py
```

On Windows PowerShell, use the launcher above or run:

```powershell
py -3 -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:XAE_ADMIN_PASSWORD = '<choose a strong password>'
.venv\Scripts\python.exe -m flask --app run.py db upgrade
.venv\Scripts\python.exe run.py
```

Open [http://127.0.0.1:5000](http://127.0.0.1:5000) and sign in as `admin`. Local imports run immediately by default. Set `XAE_IMPORT_ASYNC=true` and start a worker in a second terminal to use the import queue.

## 🐳 Docker

Copy `.env.production.example` to `.env` and set a unique `XAE_SECRET_KEY` and `XAE_ADMIN_PASSWORD`. For a local HTTP-only installation, set `XAE_SECURE_COOKIES=false` and `XAE_TRUST_PROXY_HEADERS=false` in that file.

```bash
docker compose up -d --build
```

- `x-archive-explorer` (web, served by Gunicorn)
- `x-archive-worker` (queue worker)
- The web container applies migrations on startup. The worker starts after the web container passes its readiness check.
- The published port binds to `127.0.0.1` by default. Use `XAE_PORT` to change the port and `XAE_BIND_ADDRESS` to change the host interface.
- The containers share the host's `instance/` and `uploads/` directories. On Linux, make both writable by the image's `appuser` (UID 1000 with the default build).

## 🚢 Production Deployment (Recommended)

1. Copy `.env.production.example` (or `.env.example`) to `.env.production` and set strong values:

```bash
XAE_ENV=production
XAE_SECRET_KEY=<64+ char random secret>
XAE_ADMIN_PASSWORD=<strong bootstrap password>
XAE_SECURE_COOKIES=true
XAE_TRUST_PROXY_HEADERS=true
XAE_ENABLE_HSTS=true
```

2. Start services with the production env file:

```bash
docker compose --env-file .env.production up -d --build
```

3. Verify runtime probes:

```bash
curl http://127.0.0.1:5000/healthz
curl http://127.0.0.1:5000/readyz
```

4. Sign in using:

- Username: `admin` (or your `XAE_ADMIN_USERNAME`)
- Email: `admin@localhost` (or your `XAE_ADMIN_EMAIL`)
- Password: value from `XAE_ADMIN_PASSWORD`

5. Immediately rotate the bootstrap password in **Users** after first login.

## 📥 How to Bring X Data In

### 1) Account Export Import (Recommended baseline)

- In X, request your account archive.
- Import the original `.zip` for account and media context, or select an individual `tweets.js` file. You can also import a compatible JSON file of posts.

To request archive in the X interface:

- English UI path: **More > Settings and privacy > Your account > Download an archive of your data**
- Portuguese UI path: **Mais > Configurações e Privacidade > Sua Conta > Faça download de um arquivo com seus dados**

Official references:

- https://help.x.com/en/managing-your-account/accessing-your-x-data
- https://help.x.com/en/managing-your-account/how-to-download-your-x-archive

### 2) Official X API Sync (Optional)

- Enable API sync in env variables.
- Open archive detail.
- Click **Sync API X**.
- Provide `username` or `user_id`.
- Incremental sync remembers the timeline position for the current account. If a merge sync reaches its page limit, run another incremental merge to continue the same timeline.
- Optional conversation reply collection with multiple pages per conversation.
- The X recent search endpoint covers up to seven days. A window of `0` uses its default. [X API documentation](https://docs.x.com/x-api/posts/search-recent-posts)
- API overwrite requires a non-empty result and a complete timeline within the configured page limit.

Official API references:

- https://docs.x.com/x-api/posts/search/introduction
- https://docs.x.com/x-api/posts/search-recent-posts
- https://docs.x.com/x-api/users/get-posts
- https://docs.x.com/x-api/getting-started/pricing

Developer rules:

- https://docs.x.com/developer-guidelines

### 3) TweetClaw JSON Export (Optional)

- Export reviewed public X/Twitter rows from [TweetClaw](https://github.com/Xquik-dev/tweetclaw).
- Upload the `.json` file through the same archive import flow.
- The importer recognizes `tweets`, `items`, `results`, and `data` wrappers, plus `id`, `text`, `author`, `url`, and `media` fields.
- Use this when you need a local, searchable snapshot beside official archive data.

## 🔄 Main Usage Flow

1. Sign in
2. Create archive/project
3. Import official export (`merge` or `overwrite`)
4. Search with filters
5. Open details and conversation threads
6. Export results
7. Optionally sync with X API

## 👤 User Roles

- `admin`: full access (archives import/sync, user management, retry operations)
- `viewer`: read-only operations (dashboard/search/archive details) + own password change
- Default system account is protected and always preserved as administrator
- All signed-in users can read and export all archives in the instance.

## 🌐 Language

- Default language: **Português (Brasil)**
- Language switch available in the top bar
- English is supported as an alternate UI language

## 🧵 Worker Commands

Run one queued job:

```bash
flask --app run.py run-import-worker --once
```

Run continuously. Use `--max-jobs N` to stop after processing a fixed number of jobs.

```bash
flask --app run.py run-import-worker
```

## 📊 Operational Metrics

Authenticated JSON endpoint:

```text
/ops/metrics
```

Prune old metrics:

```bash
flask --app run.py prune-op-metrics --days 90
```

## 🔐 Security Notes

- Set a strong `XAE_SECRET_KEY` in production
- The app refuses to boot in non-development with missing/weak `XAE_SECRET_KEY`
- Store `XAE_ADMIN_PASSWORD` securely
- Keep `instance/`, `uploads/`, database backups, and export files private.
- Posts with remote images can cause the browser to contact the image host.
- Run behind HTTPS reverse proxy (Nginx/Caddy)
- Enable trusted proxy headers only behind your own reverse proxy (`XAE_TRUST_PROXY_HEADERS=true`)
- Keep secure cookies enabled in production (`XAE_SECURE_COOKIES=true`)
- Enable HSTS in production (`XAE_ENABLE_HSTS=true`) with TLS end-to-end
- Use `X-Request-ID` in client/proxy logs to correlate app requests end-to-end
- Back up the SQLite database and local media together. See the [security policy](SECURITY.md) for reporting.

## 🧪 Tests

```bash
pip install -r requirements-dev.txt
python -m pytest -q
```

## ✅ Upgrade

Stop the web app and worker, then back up `instance/` and `uploads/`. Check out `v1.1.1` and run the Windows launcher, rebuild with Docker Compose, or run `python -m flask --app run.py db upgrade` in your existing environment before restarting both processes.

## 🌱 Environment Variables (Key)

- `XAE_IMPORT_ASYNC=true|false`
- `XAE_IMPORT_MAX_RETRIES=2`
- `XAE_IMPORT_WORKER_SLEEP_SECONDS=2`
- `XAE_IMPORT_STALLED_JOB_MINUTES=30`
- `XAE_LOGIN_RATE_LIMIT_WINDOW_SECONDS=300`
- `XAE_LOGIN_RATE_LIMIT_MAX_ATTEMPTS=5`
- `XAE_LOGIN_RATE_LIMIT_BLOCK_SECONDS=300`
- `XAE_ARCHIVE_MEMBER_MAX_FILE_MB=25`
- `XAE_ARCHIVE_MAX_TOTAL_MB=200`
- `XAE_STORE_RAW_JSON=true|false`
- `XAE_EXPORT_MAX_POSTS=5000`
- `XAE_MEDIA_MAX_FILE_MB=25`
- `XAE_MEDIA_MAX_TOTAL_MB=500`
- `XAE_MEDIA_MAX_FILES=5000`
- `XAE_USER_ITEMS_PER_PAGE=25`
- `XAE_ARCHIVE_DETAIL_ITEMS_PER_PAGE=20`
- `XAE_CONVERSATION_ITEMS_PER_PAGE=50`
- `XAE_ARCHIVE_FILTER_MAX_OPTIONS=300`
- `XAE_DASHBOARD_ARCHIVES_PER_PAGE=8`
- `XAE_DASHBOARD_CACHE_TTL_SECONDS=30`
- `XAE_ADMIN_USERNAME=admin`
- `XAE_ADMIN_EMAIL=admin@localhost`
- `XAE_ADMIN_PASSWORD=<set-strong-password>`
- `XAE_X_API_ENABLED=false`
- `XAE_X_API_BASE_URL=https://api.x.com/2`
- `XAE_X_API_BEARER_TOKEN=...`
- `XAE_X_API_TIMEOUT_SECONDS=20`
- `XAE_X_API_MAX_RETRIES=2`
- `XAE_X_API_BACKOFF_SECONDS=1.0`
- `XAE_X_API_MAX_BACKOFF_SECONDS=10.0`
- `XAE_X_API_ADAPTIVE_RATE_LIMIT_ENABLED=true|false`
- `XAE_X_API_RATE_LIMIT_MAX_WAIT_SECONDS=60`
- `XAE_OPS_METRICS_RETENTION_DAYS=90`
- `XAE_LOG_LEVEL=INFO|WARNING|ERROR`
- `XAE_ACCESS_LOG_ENABLED=true|false`
- `XAE_REQUEST_ID_HEADER=X-Request-ID`
- `XAE_REQUEST_ID_ACCEPT_INCOMING=true|false`
- `XAE_GUNICORN_WORKERS=2`
- `XAE_GUNICORN_THREADS=2`
- `XAE_GUNICORN_TIMEOUT=60`
- `XAE_SECURE_COOKIES=true|false`
- `XAE_TRUST_PROXY_HEADERS=true|false`
- `XAE_PROXY_FIX_X_FOR=1`
- `XAE_PROXY_FIX_X_PROTO=1`
- `XAE_PROXY_FIX_X_HOST=0`
- `XAE_PROXY_FIX_X_PORT=0`
- `XAE_PROXY_FIX_X_PREFIX=0`
- `XAE_FORCE_HTTPS=true|false`
- `XAE_ENABLE_HSTS=true|false`
- `XAE_HSTS_MAX_AGE_SECONDS=31536000`
- `XAE_HSTS_INCLUDE_SUBDOMAINS=true|false`
- `XAE_HSTS_PRELOAD=true|false`
- `XAE_PREFERRED_URL_SCHEME=https|http`
- `XAE_PORT=5000` (optional, app runtime port)

## 🧭 Positioning

> A lightweight local-first explorer for archived X posts and replies.  
> Import, search, filter, inspect, sync, and export with speed and clarity.

## 📝 Changelog

### 2026-12-23 (1.1.1)

- Localized form options, validation, status labels, and archive history.
- Added icons to navigation, buttons, and action links.
- Replaced the screenshot with an English-language capture from the updated app.

### 2026-12-23 (1.1.0)

- Added standalone X archive JS uploads and documented TweetClaw JSON imports.
- Made post replacement and full-text indexing atomic. Empty or unreadable imports preserve existing posts.
- Added resumable API timeline sync, scoped to the current source account.
- Improved the Windows launcher, queue worker, Docker readiness checks, and public documentation.

### 2026-04-07 (1.0.0)

- Initial release.

## 🤝 Contributing

Contributions are welcome. Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) before opening a pull request.

## 👥 Authors

- [Alex Brito](https://github.com/alexbritodev)
- [INformigados](https://github.com/informigados)

## 📄 License

This project is licensed under the [MIT License](LICENSE).
