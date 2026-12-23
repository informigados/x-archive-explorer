# Contributing 🤝

Thanks for contributing to **X Archive Explorer**.

## 📌 Ground Rules

- Keep changes focused and production-ready.
- Preserve existing behavior unless the change explicitly modifies it.
- Add tests for new behavior and bug fixes whenever possible.
- Keep documentation aligned with code changes.

## 🛠️ Local Setup

1. Create and activate a virtual environment (Python 3.12+):

```bash
python --version
python -m venv .venv
source .venv/bin/activate
```

On Windows (PowerShell), activate with:

```powershell
.venv\Scripts\Activate.ps1
```

2. Install dependencies:

```bash
python -m pip install -r requirements-dev.txt
```

3. Apply migrations:

```bash
python -m flask --app run.py db upgrade
```

4. Run tests:

```bash
python -m pytest -q
```

## ✅ Pull Request Checklist

- Clear title and scope.
- Reproducible steps for bug fixes.
- Regression coverage for changes to import, search, exports, and permissions.
- Sample archives and screenshots use fictional posts, accounts, and media.
- Review the staged files with `git diff --cached --name-status`. Keep credentials, private notes, databases, uploads, exports, and browser artifacts outside Git.
- README updated when behavior changes.
- Report vulnerabilities through the private channel in [SECURITY.md](SECURITY.md).

## 🧩 Code Style

- Follow existing project style and naming.
- Prefer small, readable functions.
- Keep user-facing text consistent with i18n strategy.
