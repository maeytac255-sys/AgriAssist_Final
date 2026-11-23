# AgriAssist

AgriAssist is a machine learning-powered rice pest identification and community support system for rice farmers. The project is split into a Flutter web frontend and a FastAPI backend that connects to PostgreSQL and the ML model.

## Final folder structure

```text
AgriAssist_Final/
├── frontend/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── data/
│   │   ├── models/
│   │   ├── services/
│   │   ├── screens/
│   │   ├── theme/
│   │   └── widgets/
│   ├── assets/
│   │   └── images/
│   ├── test/
│   ├── web/
│   ├── pubspec.yaml
│   ├── pubspec.lock
│   ├── analysis_options.yaml
│   └── README.md
├── backend/
│   ├── api/
│   ├── ml/
│   ├── uploads/
│   ├── requirements.txt
│   ├── .env.example
│   ├── .env
│   ├── README.md
│   └── .venv/
├── database/
│   └── database.sql
├── dataset/
├── design_references/
├── .gitignore
├── README.md
└── .git
```

## Prerequisites

- Flutter SDK (3.13+ recommended)
- Dart SDK (included with Flutter)
- Python 3.11+
- PostgreSQL 15+
- Git

## Configure the backend .env

Create a local backend environment file from the example:

```bash
cd backend
copy .env.example .env
```

Update the values in `.env` to match your local PostgreSQL database and a secure secret key.

## Run PostgreSQL

Create a database and load the schema:

```bash
createdb agriassist_db
psql -d agriassist_db -f database/database.sql
```

If you prefer the project root database script, use:

```bash
psql -d agriassist_db -f database/database.sql
```

## Start the FastAPI backend

```bash
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
uvicorn api.main:app --host 127.0.0.1 --port 8000 --reload
```

## Start the Flutter web frontend

```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port 8080
```

## Local URLs

- Frontend: http://localhost:8080
- Backend: http://127.0.0.1:8000
- Swagger docs: http://127.0.0.1:8000/docs
- Health check: http://127.0.0.1:8000/health

## Test the frontend-backend connection

1. Start PostgreSQL.
2. Start the backend.
3. Verify the API responds:

```bash
curl http://127.0.0.1:8000/health
```

4. Open the frontend in the browser and log in or register a user. The Flutter client uses the configured API base URL that defaults to `http://127.0.0.1:8000`.
5. Confirm that image uploads and pest identification requests reach the backend through `/api/identify` and that results render on the screen.

## Notes

- Keep `.env` private; do not commit secrets.
- The backend CORS configuration allows local Flutter development origins such as `http://localhost:8080`.
- The frontend uses a centralized API client for JSON requests and multipart upload requests.
