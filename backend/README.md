# AgriAssist Backend

This folder contains the FastAPI backend for AgriAssist.

## Environment configuration

Copy `.env.example` to `.env` and update the values for your local PostgreSQL setup.

```bash
cd backend
copy .env.example .env
```

Password recovery also requires SMTP settings in `backend/.env`:

- `SMTP_HOST`, `SMTP_PORT`, and `SMTP_FROM_EMAIL` are required.
- Set both `SMTP_USERNAME` and `SMTP_PASSWORD` when the relay requires authentication; otherwise leave both empty.
- `SMTP_FROM_NAME` is optional and defaults to `AgriAssist`.
- Port `465` uses implicit TLS; other ports use STARTTLS.
- Use provider-generated SMTP credentials where applicable. Never commit `backend/.env`.

The user receives a one-time reset token by email and enters it in the Forgot Password dialog. Tokens expire after 30 minutes. If SMTP is missing, the endpoint responds with a configuration error rather than claiming that an email was sent.

## Database migration

For an existing PostgreSQL database, apply the additive, repeatable migration before deploying the updated backend:

```bash
psql "$env:DATABASE_URL" -f ..\database\migrations\20261124_password_reset.sql
```

Alternatively, run the migration against the configured database with `psql -d agriassist_db -f ..\database\migrations\20261124_password_reset.sql`. It adds the `users.auth_version` column and the password-reset request table and indexes; it does not drop existing data.

## Run locally

```bash
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
uvicorn api.main:app --host 127.0.0.1 --port 8000 --reload
```

## Tests

From `backend`, run the backend test suite with:

```bash
python -m unittest discover -s tests -v
```

## API docs

- Local API: http://127.0.0.1:8000
- Swagger UI: http://127.0.0.1:8000/docs
- Health check: http://127.0.0.1:8000/health
