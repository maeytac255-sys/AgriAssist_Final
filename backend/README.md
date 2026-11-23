# AgriAssist Backend

This folder contains the FastAPI backend for AgriAssist.

## Environment configuration

Copy `.env.example` to `.env` and update the values for your local PostgreSQL setup.

```bash
cd backend
copy .env.example .env
```

## Run locally

```bash
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
uvicorn api.main:app --host 127.0.0.1 --port 8000 --reload
```

## API docs

- Local API: http://127.0.0.1:8000
- Swagger UI: http://127.0.0.1:8000/docs
- Health check: http://127.0.0.1:8000/health
