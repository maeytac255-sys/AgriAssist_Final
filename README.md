# AgriAssist
### A Machine Learning-Based Rice Pest Identification and Community Agricultural Support

## 1. Project Description

AgriAssist is a machine learning-based agricultural support application designed to help users identify common rice pests through image detection and access relevant agricultural information.

The system integrates a Flutter Web frontend, Python FastAPI backend, PostgreSQL database, and YOLOv8 object detection model.

It aims to provide a convenient platform for rice pest identification, pest information, identification history, and community agricultural support.

## 2. Main Features

- **User Authentication** – User registration and login.
- **AI Rice Pest Identification** – Upload an image for rice pest detection using YOLOv8.
- **Pest Library** – View information about supported rice pests.
- **Identification History** – Access previous identification records.
- **Community Support** – Access community posts and agricultural discussions.
- **Tips and Pest Alerts** – View agricultural tips and informational alerts.
- **Profile Management** – Manage user profile information.
- **Administrator Functions** – Access administrative features based on user roles.

*Note: Only describe features that are actually implemented and working in the submitted version.*

## 3. Supported Rice Pest Classes

AgriAssist supports the following six rice pest categories:

1. Brown Planthopper
2. Green Leafhopper
3. Leaf Folder
4. Rice Bug
5. Stem Borer
6. Whorl Maggot

## 4. Technologies Used

| Component | Technology |
|---|---|
| Frontend | Flutter Web and Dart |
| Backend | Python FastAPI |
| Database | PostgreSQL |
| Database Management | pgAdmin 4 |
| Machine Learning | YOLOv8 |
| API Communication | REST API |

## 5. System Requirements

- Windows 10 or Windows 11
- Python
- Flutter SDK
- Dart SDK (included with Flutter)
- PostgreSQL
- pgAdmin 4
- Google Chrome or another modern browser
- Git

## 6. Project Structure

The repository contains the following main components:

- `frontend/` – Flutter Web application.
- `backend/` – FastAPI backend and machine learning integration.
- `dataset/` – Dataset configuration and related files, if included.
- `.github/workflows/` – GitHub Actions workflow files, if included.
- `README.md` – Project documentation.

## 7. Installation and Setup

### A. Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
cd AgriAssist_Final
```

### B. Backend Setup

Open a terminal inside the backend directory:

```bash
cd backend
python -m venv .venv
```

Activate the virtual environment in Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Install the required dependencies:

```bash
pip install -r requirements.txt
```

Create the `.env` file using the provided `.env.example` and configure the required PostgreSQL database credentials.

### C. Database Setup

1. Open pgAdmin 4.
2. Connect to your PostgreSQL server.
3. Create or configure the database required by the application.
4. Apply the project's database schema or migration instructions.
5. Configure the database connection in the backend `.env` file.

### D. Frontend Setup

Open another terminal and navigate to the frontend directory:

```bash
cd frontend
flutter pub get
```

Run the Flutter Web application:

```bash
flutter run -d chrome
```

## 8. Environment Configuration

The backend requires database configuration. Use `.env.example` as a guide.

Example configuration:

```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME= agriassist_db
DB_USER=your_database_user
DB_PASSWORD=your_database_password
```

Use the actual environment variable names required by the backend configuration.

**Security reminder:** Never commit your actual `.env` file, passwords, API keys, or database credentials to GitHub.

## 9. Machine Learning Model

AgriAssist uses a YOLOv8 object detection model to identify supported rice pest categories from uploaded images.

The model produces detection results that include:

- Detected pest class
- Confidence score
- Bounding box coordinates
- Detection count

The displayed confidence score is a model output and should not be interpreted as a guaranteed probability of correctness.

## 10. Testing and Limitations

The application includes frontend, backend, database, and machine learning components.

Model performance should be evaluated using a reproducible held-out test dataset. Previously reported checkpoint validation values are not independently verified test results.

The application is a research prototype and does not replace professional agricultural assessment or field inspection.

## 11. Developers

**Project:** AgriAssist  
**Full Title:** A Machine Learning-Based Rice Pest Identification and Community Agricultural Support

**Researchers / Developers:**
- Yvone Xyrine P. Nobleza
- Shiela Achelle Mae B. Ytac

**Institution:** Department of Information Technology, Caraga State University–Cabadbaran Campus

## 12. Repository

GitHub Repository: https://github.com/maeytac255-sys/AgriAssist_Final?utm_source=chatgpt.com
