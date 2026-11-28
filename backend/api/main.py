import hashlib
import hmac
import json
import logging
import os
import re
import secrets
import smtplib
import ssl
import uuid
import urllib.error
import urllib.parse
import urllib.request
import jwt

from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
from email.utils import formataddr
from io import BytesIO
from typing import Optional

import psycopg2
from psycopg2.extras import RealDictCursor
from PIL import Image, UnidentifiedImageError

from fastapi import (
    FastAPI,
    File,
    UploadFile,
    HTTPException,
    Depends,
    Header,
    Request,
)

from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import JSONResponse, Response
from starlette.datastructures import UploadFile as StarletteUploadFile

from werkzeug.security import check_password_hash, generate_password_hash
from dotenv import load_dotenv

from ml.predictor import SUPPORTED_PEST_SLUGS, predict_image


# ============================================================
# ENVIRONMENT
# ============================================================

load_dotenv()

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

UPLOAD_DIR = os.path.join(ROOT, "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)
COMMUNITY_UPLOAD_DIR = os.path.join(UPLOAD_DIR, "community")
os.makedirs(COMMUNITY_UPLOAD_DIR, exist_ok=True)

logger = logging.getLogger(__name__)
COMMUNITY_IMAGE_MAX_BYTES = 5 * 1024 * 1024
COMMUNITY_IMAGE_FORMATS = {
    "JPEG": (".jpg", "image/jpeg"),
    "PNG": (".png", "image/png"),
    "WEBP": (".webp", "image/webp"),
}

SECRET = os.getenv(
    "API_SECRET_KEY",
    os.getenv(
        "SECRET_KEY",
        "change-this-secret-key-before-deployment"
    )
)

ALGO = "HS256"
TOKEN_HOURS = 8
PASSWORD_RESET_TOKEN_MINUTES = 30
PASSWORD_RESET_EMAIL_LIMIT = 3
PASSWORD_RESET_EMAIL_WINDOW_MINUTES = 15
PASSWORD_RESET_IP_LIMIT = 10
PASSWORD_RESET_IP_WINDOW_HOURS = 1
EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


# ============================================================
# FASTAPI APP
# ============================================================

app = FastAPI(
    title="AgriAssist REST API",
    version="2.0.0"
)


# ============================================================
# CORS
# ============================================================

def _cors_origins():
    raw = os.getenv(
        "CORS_ORIGINS",
        "http://localhost:3000,http://127.0.0.1:3000,http://localhost:8080,http://127.0.0.1:8080,http://localhost:5173,http://127.0.0.1:5173,http://localhost:8000,http://127.0.0.1:8000"
    )
    origins = [
        origin.strip()
        for origin in raw.split(",")
        if origin.strip() and origin.strip() != "*"
    ]
    if not origins:
        origins = [
            "http://localhost:3000",
            "http://127.0.0.1:3000",
            "http://localhost:8080",
            "http://127.0.0.1:8080",
            "http://localhost:5173",
            "http://127.0.0.1:5173",
            "http://localhost:8000",
            "http://127.0.0.1:8000",
        ]
    return origins


app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins(),
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ============================================================
# STATIC UPLOADS
# ============================================================

app.mount(
    "/uploads",
    StaticFiles(directory=UPLOAD_DIR),
    name="uploads"
)


# ============================================================
# DATABASE CONNECTION
# ============================================================

def db():
    """
    Create and return a PostgreSQL database connection.
    Uses DATABASE_URL if available.
    Otherwise uses individual DB_* environment variables.
    """

    url = os.getenv("DATABASE_URL")

    if url:
        return psycopg2.connect(url)

    return psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "agriassist_db"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD", "postgres"),
    )


# ============================================================
# DATABASE QUERY HELPER
# ============================================================

def q(
    sql,
    params=(),
    one=False,
    commit=False
):
    """
    Execute a database query.

    one=True:
        Return one row.

    one=False:
        Return all rows.

    commit=True:
        Commit changes.

    This version correctly supports queries
    with RETURNING clauses.
    """

    conn = db()

    try:
        with conn.cursor(
            cursor_factory=RealDictCursor
        ) as cur:

            cur.execute(sql, params)

            # SELECT or INSERT/UPDATE/DELETE ... RETURNING
            if cur.description is not None:

                if one:
                    result = cur.fetchone()
                else:
                    result = cur.fetchall()

                if commit:
                    conn.commit()

                return result

            # INSERT/UPDATE/DELETE without RETURNING
            if commit:
                conn.commit()

            return None

    except Exception:
        conn.rollback()
        raise

    finally:
        conn.close()


# ============================================================
# JWT TOKEN
# ============================================================

def make_token(user):
    now = datetime.now(timezone.utc)

    payload = {
        "sub": str(user["id"]),
        "role": user["user_type"],
        "ver": int(user.get("auth_version") or 0),
        "iat": now,
        "exp": now + timedelta(hours=TOKEN_HOURS),
    }

    return jwt.encode(
        payload,
        SECRET,
        algorithm=ALGO
    )


# ============================================================
# CURRENT USER
# ============================================================

def current_user(
    authorization: Optional[str] = Header(None)
):

    if not authorization:
        raise HTTPException(
            status_code=401,
            detail="Authentication required"
        )

    if not authorization.lower().startswith("bearer "):
        raise HTTPException(
            status_code=401,
            detail="Invalid authorization header"
        )

    token = authorization.split(
        " ",
        1
    )[1].strip()

    try:

        payload = jwt.decode(
            token,
            SECRET,
            algorithms=[ALGO]
        )

        uid = int(payload["sub"])
        token_version = int(payload.get("ver", 0))

    except (
        jwt.PyJWTError,
        ValueError,
        TypeError,
        KeyError
    ):

        raise HTTPException(
            status_code=401,
            detail="Invalid or expired token"
        )

    user = q(
        """
        SELECT
            id,
            full_name,
            username,
            email,
            user_type,
            location,
            avatar_filename,
            auth_version
        FROM users
        WHERE id = %s
        """,
        (uid,),
        one=True
    )

    if not user:
        raise HTTPException(
            status_code=401,
            detail="User not found"
        )

    if token_version != int(user.get("auth_version") or 0):
        raise HTTPException(
            status_code=401,
            detail="Session expired. Please sign in again."
        )

    return user


# ============================================================
# ADMIN USER
# ============================================================

def admin_user(
    user=Depends(current_user)
):

    if user["user_type"] != "Administrator":

        raise HTTPException(
            status_code=403,
            detail="Administrator access required"
        )

    return user


def _safe_user(user):
    return {
        "id": user["id"],
        "full_name": user["full_name"],
        "username": user["username"],
        "email": user["email"],
        "user_type": user["user_type"],
        "location": user.get("location"),
        "avatar_url": (
            f"/uploads/{user['avatar_filename']}"
            if user.get("avatar_filename")
            else None
        ),
    }


def ensure_schema():
    statements = [
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_filename VARCHAR(255)",
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS auth_version INTEGER NOT NULL DEFAULT 0",
        "ALTER TABLE community_posts ADD COLUMN IF NOT EXISTS category VARCHAR(40) DEFAULT 'Experiences'",
        "ALTER TABLE community_posts ADD COLUMN IF NOT EXISTS image_path VARCHAR(255)",
        "ALTER TABLE tips ADD COLUMN IF NOT EXISTS category VARCHAR(40)",
        """
        CREATE TABLE IF NOT EXISTS password_reset_requests (
            id BIGSERIAL PRIMARY KEY,
            user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
            email_hash CHAR(64) NOT NULL,
            ip_hash CHAR(64) NOT NULL,
            token_hash CHAR(64) UNIQUE,
            expires_at TIMESTAMPTZ,
            used_at TIMESTAMPTZ,
            created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
        """,
        "CREATE INDEX IF NOT EXISTS idx_password_reset_email_created ON password_reset_requests (email_hash, created_at)",
        "CREATE INDEX IF NOT EXISTS idx_password_reset_ip_created ON password_reset_requests (ip_hash, created_at)",
        "CREATE INDEX IF NOT EXISTS idx_password_reset_created ON password_reset_requests (created_at)",
        """
        CREATE TABLE IF NOT EXISTS user_notification_preferences (
            user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
            pest_alert_notifications BOOLEAN NOT NULL DEFAULT TRUE,
            agricultural_tips_updates BOOLEAN NOT NULL DEFAULT TRUE,
            community_activity BOOLEAN NOT NULL DEFAULT FALSE
        )
        """,
    ]
    for sql in statements:
        try:
            q(sql, commit=True)
        except psycopg2.Error:
            logger.exception(
                "Could not ensure a database schema requirement; "
                "dependent endpoints may be unavailable."
            )


ensure_schema()


# ============================================================
# HEALTH CHECK
# ============================================================

@app.get("/health")
def health():

    try:

        q(
            "SELECT 1",
            one=True
        )

        model = os.getenv(
            "AGRIASSIST_MODEL",
            os.path.join(
                ROOT,
                "ml",
                "weights",
                "best.pt"
            )
        )

        return {
            "status": "ok",
            "database": "postgresql",
            "cnn_model_available": os.path.exists(model)
        }

    except Exception as e:

        return JSONResponse(
            status_code=500,
            content={
                "status": "error",
                "database": str(e)
            }
        )


# ============================================================
# REGISTER
# ============================================================

@app.post("/api/auth/register")
def register(payload: dict):

    required = [
        "full_name",
        "username",
        "email",
        "user_type",
        "location",
        "password"
    ]

    # Check required fields
    for key in required:

        if not str(
            payload.get(key, "")
        ).strip():

            raise HTTPException(
                status_code=400,
                detail="Complete all required fields"
            )

    password = str(
        payload.get("password", "")
    )

    if len(password) < 8:

        raise HTTPException(
            status_code=400,
            detail="Password must contain at least 8 characters"
        )

    allowed_roles = {
        "Farmer",
        "Agricultural Worker",
        "Community Member"
    }

    if payload["user_type"] not in allowed_roles:

        raise HTTPException(
            status_code=400,
            detail="Invalid user type"
        )

    username = str(
        payload["username"]
    ).strip()

    email = str(
        payload["email"]
    ).strip().lower()

    # Check duplicate account
    existing = q(
        """
        SELECT id
        FROM users
        WHERE username = %s
           OR email = %s
        LIMIT 1
        """,
        (
            username,
            email
        ),
        one=True
    )

    if existing:

        raise HTTPException(
            status_code=409,
            detail="Username or email already registered"
        )

    password_hash = generate_password_hash(
        password
    )

    user = q(
        """
        INSERT INTO users (
            full_name,
            username,
            email,
            password_hash,
            user_type,
            location
        )
        VALUES (
            %s,
            %s,
            %s,
            %s,
            %s,
            %s
        )
        RETURNING
            id,
            full_name,
            username,
            email,
            user_type,
            location
        """,
        (
            str(payload["full_name"]).strip(),
            username,
            email,
            password_hash,
            payload["user_type"],
            str(payload["location"]).strip()
        ),
        one=True,
        commit=True
    )

    return {
        "message": "Account created",
        "user": user
    }


# ============================================================
# LOGIN
# ============================================================

@app.post("/api/auth/login")
def login(payload: dict):

    username = str(
        payload.get("username", "")
    ).strip()

    password = str(
        payload.get("password", "")
    )

    if not username or not password:

        raise HTTPException(
            status_code=400,
            detail="Username/email and password are required"
        )

    user = q(
        """
        SELECT *
        FROM users
        WHERE username = %s
           OR email = %s
        LIMIT 1
        """,
        (
            username,
            username.lower()
        ),
        one=True
    )

    if not user:

        raise HTTPException(
            status_code=401,
            detail="Invalid username/email or password"
        )

    # ========================================================
    # ACCOUNT LOCKOUT
    # ========================================================

    locked_until = user.get(
        "locked_until"
    )

    now = datetime.utcnow()

    if locked_until:

        # PostgreSQL timestamp may be timezone-aware
        if getattr(
            locked_until,
            "tzinfo",
            None
        ) is not None:

            current_time = datetime.now(
                timezone.utc
            )

        else:

            current_time = now

        if locked_until > current_time:

            raise HTTPException(
                status_code=429,
                detail="Account temporarily locked. Try again later."
            )

    # ========================================================
    # PASSWORD CHECK
    # ========================================================

    password_hash = user.get(
        "password_hash"
    )

    if not password_hash:

        raise HTTPException(
            status_code=500,
            detail="User password data is missing"
        )

    password_valid = check_password_hash(
        password_hash,
        password
    )

    if not password_valid:

        attempts = int(
            user.get("failed_attempts") or 0
        ) + 1

        # Five failed attempts
        if attempts >= 5:

            lock_time = datetime.utcnow() + timedelta(
                seconds=60
            )

            q(
                """
                UPDATE users
                SET
                    failed_attempts = 0,
                    locked_until = %s
                WHERE id = %s
                """,
                (
                    lock_time,
                    user["id"]
                ),
                commit=True
            )

            raise HTTPException(
                status_code=429,
                detail="Too many failed attempts. Account locked for 60 seconds."
            )

        else:

            q(
                """
                UPDATE users
                SET failed_attempts = %s
                WHERE id = %s
                """,
                (
                    attempts,
                    user["id"]
                ),
                commit=True
            )

        raise HTTPException(
            status_code=401,
            detail="Invalid username/email or password"
        )

    # ========================================================
    # SUCCESSFUL LOGIN
    # ========================================================

    q(
        """
        UPDATE users
        SET
            failed_attempts = 0,
            locked_until = NULL
        WHERE id = %s
        """,
        (
            user["id"],
        ),
        commit=True
    )

    safe_user = {
        "id": user["id"],
        "full_name": user["full_name"],
        "username": user["username"],
        "email": user["email"],
        "user_type": user["user_type"],
        "location": user["location"],
        "auth_version": int(user.get("auth_version") or 0),
    }

    token = make_token(
        safe_user
    )

    return {
        "access_token": token,
        "token_type": "bearer",
        "user": _safe_user(user)
    }


# ============================================================
# PASSWORD RESET
# ============================================================

def _password_reset_email_settings():
    host = os.getenv("SMTP_HOST", "").strip()
    port_value = os.getenv("SMTP_PORT", "").strip()
    from_email = os.getenv("SMTP_FROM_EMAIL", "").strip()
    username = os.getenv("SMTP_USERNAME", "").strip()
    password = os.getenv("SMTP_PASSWORD", "")

    if not host or not port_value or not from_email:
        raise HTTPException(
            status_code=503,
            detail=(
                "Password reset email is not configured. Set SMTP_HOST, "
                "SMTP_PORT, and SMTP_FROM_EMAIL in the backend environment."
            )
        )

    try:
        port = int(port_value)
    except ValueError:
        raise HTTPException(
            status_code=503,
            detail="Password reset email is not configured: SMTP_PORT must be a number."
        )

    if (username and not password) or (password and not username):
        raise HTTPException(
            status_code=503,
            detail=(
                "Password reset email is not configured: set both "
                "SMTP_USERNAME and SMTP_PASSWORD, or leave both empty."
            )
        )

    return {
        "host": host,
        "port": port,
        "from_email": from_email,
        "from_name": os.getenv("SMTP_FROM_NAME", "AgriAssist").strip() or "AgriAssist",
        "username": username,
        "password": password,
    }


def _send_password_reset_email(email, token, settings):
    message = EmailMessage()
    message["Subject"] = "Your AgriAssist password reset token"
    message["From"] = formataddr((settings["from_name"], settings["from_email"]))
    message["To"] = email
    message.set_content(
        "A password reset was requested for your AgriAssist account.\n\n"
        "Enter this one-time token in the Forgot Password form in AgriAssist:\n\n"
        f"{token}\n\n"
        "The token expires in 30 minutes. If you did not request this change, "
        "you can ignore this email."
    )

    context = ssl.create_default_context()
    if settings["port"] == 465:
        with smtplib.SMTP_SSL(
            settings["host"],
            settings["port"],
            timeout=15,
            context=context
        ) as server:
            if settings["username"]:
                server.login(settings["username"], settings["password"])
            server.send_message(message)
    else:
        with smtplib.SMTP(
            settings["host"],
            settings["port"],
            timeout=15
        ) as server:
            server.starttls(context=context)
            if settings["username"]:
                server.login(settings["username"], settings["password"])
            server.send_message(message)


def _password_reset_fingerprint(purpose, value):
    return hmac.new(
        SECRET.encode("utf-8"),
        f"{purpose}:{value}".encode("utf-8"),
        hashlib.sha256
    ).hexdigest()


def _create_password_reset_request(email, client_ip):
    token = secrets.token_urlsafe(32)
    token_hash = hashlib.sha256(token.encode("utf-8")).hexdigest()
    email_hash = _password_reset_fingerprint("email", email)
    ip_hash = _password_reset_fingerprint("ip", client_ip)
    conn = db()

    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            for lock_key in sorted((f"email:{email_hash}", f"ip:{ip_hash}")):
                cur.execute(
                    "SELECT pg_advisory_xact_lock(hashtext(%s))",
                    (lock_key,)
                )

            cur.execute(
                """
                SELECT COUNT(*) AS count
                FROM password_reset_requests
                WHERE email_hash = %s
                  AND created_at >= CURRENT_TIMESTAMP - (%s * INTERVAL '1 minute')
                """,
                (email_hash, PASSWORD_RESET_EMAIL_WINDOW_MINUTES)
            )
            email_count = int(cur.fetchone()["count"])
            cur.execute(
                """
                SELECT COUNT(*) AS count
                FROM password_reset_requests
                WHERE ip_hash = %s
                  AND created_at >= CURRENT_TIMESTAMP - (%s * INTERVAL '1 hour')
                """,
                (ip_hash, PASSWORD_RESET_IP_WINDOW_HOURS)
            )
            ip_count = int(cur.fetchone()["count"])
            if (
                email_count >= PASSWORD_RESET_EMAIL_LIMIT
                or ip_count >= PASSWORD_RESET_IP_LIMIT
            ):
                raise HTTPException(
                    status_code=429,
                    detail="Too many password reset requests. Please try again later."
                )

            cur.execute(
                "SELECT id FROM users WHERE email = %s",
                (email,),
            )
            user = cur.fetchone()

            cur.execute(
                """
                DELETE FROM password_reset_requests
                WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '24 hours'
                """
            )

            if user:
                cur.execute(
                    """
                    UPDATE password_reset_requests
                    SET used_at = CURRENT_TIMESTAMP
                    WHERE user_id = %s
                      AND token_hash IS NOT NULL
                      AND used_at IS NULL
                    """,
                    (user["id"],)
                )

            cur.execute(
                """
                INSERT INTO password_reset_requests (
                    user_id,
                    email_hash,
                    ip_hash,
                    token_hash,
                    expires_at
                )
                VALUES (%s, %s, %s, %s, %s)
                RETURNING id
                """,
                (
                    user["id"] if user else None,
                    email_hash,
                    ip_hash,
                    token_hash if user else None,
                    (
                        datetime.now(timezone.utc)
                        + timedelta(minutes=PASSWORD_RESET_TOKEN_MINUTES)
                    ) if user else None,
                )
            )
            request_id = cur.fetchone()["id"]
        conn.commit()
        return request_id, (token if user else None)
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


@app.post("/api/auth/forgot-password")
def forgot_password(payload: dict, request: Request):
    email = str(payload.get("email", "")).strip().lower()
    if len(email) > 254 or not EMAIL_PATTERN.fullmatch(email):
        raise HTTPException(
            status_code=400,
            detail="Enter a valid email address."
        )

    settings = _password_reset_email_settings()
    client_ip = request.client.host if request.client else "unknown"
    request_id, token = _create_password_reset_request(email, client_ip)

    if token is not None:
        try:
            _send_password_reset_email(email, token, settings)
        except (smtplib.SMTPException, OSError, TimeoutError):
            q(
                """
                UPDATE password_reset_requests
                SET used_at = CURRENT_TIMESTAMP
                WHERE id = %s
                """,
                (request_id,),
                commit=True
            )
            logger.exception("Password reset email delivery failed.")

    return {
        "message": (
            "If an account exists for that email, the recovery request has "
            "been received. If a reset token arrives, enter it below."
        )
    }


@app.post("/api/auth/reset-password")
def reset_password(payload: dict):
    token = str(payload.get("token", "")).strip()
    new_password = str(payload.get("new_password", ""))

    if not token or len(token) > 256:
        raise HTTPException(
            status_code=400,
            detail="The password reset token is invalid or expired."
        )
    if len(new_password) < 8:
        raise HTTPException(
            status_code=400,
            detail="Password must contain at least 8 characters."
        )

    token_hash = hashlib.sha256(token.encode("utf-8")).hexdigest()
    conn = db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                SELECT id, user_id
                FROM password_reset_requests
                WHERE token_hash = %s
                  AND user_id IS NOT NULL
                  AND used_at IS NULL
                  AND expires_at > CURRENT_TIMESTAMP
                FOR UPDATE
                """,
                (token_hash,)
            )
            reset_request = cur.fetchone()
            if not reset_request:
                raise HTTPException(
                    status_code=400,
                    detail="The password reset token is invalid or expired."
                )

            cur.execute(
                """
                UPDATE users
                SET
                    password_hash = %s,
                    auth_version = auth_version + 1
                WHERE id = %s
                """,
                (
                    generate_password_hash(new_password),
                    reset_request["user_id"],
                )
            )
            if cur.rowcount != 1:
                raise HTTPException(
                    status_code=400,
                    detail="The password reset token is invalid or expired."
                )

            cur.execute(
                """
                UPDATE password_reset_requests
                SET used_at = CURRENT_TIMESTAMP
                WHERE user_id = %s
                  AND token_hash IS NOT NULL
                  AND used_at IS NULL
                """,
                (reset_request["user_id"],)
            )
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()

    return {"message": "Password updated. Please sign in with your new password."}


# ============================================================
# CURRENT SESSION
# ============================================================

@app.get("/api/auth/me")
def me(user: dict = Depends(current_user)):
    row = q(
        """
        SELECT
            id,
            full_name,
            username,
            email,
            user_type,
            location,
            avatar_filename
        FROM users
        WHERE id = %s
        """,
        (user["id"],),
        one=True
    )
    return _safe_user(row)


# ============================================================
# UPDATE PROFILE
# ============================================================

@app.put("/api/auth/profile")
def update_profile(
    payload: dict,
    user: dict = Depends(current_user)
):
    full_name = str(payload.get("full_name", "")).strip()
    username = str(payload.get("username", "")).strip()
    email = str(payload.get("email", "")).strip().lower()
    location = str(payload.get("location", user.get("location") or "")).strip()

    if not full_name or not username or not email:
        raise HTTPException(
            status_code=400,
            detail="Full name, username, and email are required"
        )

    existing = q(
        """
        SELECT id
        FROM users
        WHERE (username = %s OR email = %s)
          AND id <> %s
        LIMIT 1
        """,
        (username, email, user["id"]),
        one=True
    )
    if existing:
        raise HTTPException(
            status_code=409,
            detail="Username or email already registered"
        )

    row = q(
        """
        UPDATE users
        SET
            full_name = %s,
            username = %s,
            email = %s,
            location = %s
        WHERE id = %s
        RETURNING
            id,
            full_name,
            username,
            email,
            user_type,
            location,
            avatar_filename
        """,
        (full_name, username, email, location, user["id"]),
        one=True,
        commit=True
    )
    return {"message": "Profile updated", "user": _safe_user(row)}


# ============================================================
# CHANGE PASSWORD
# ============================================================

@app.post("/api/auth/change-password")
def change_password(
    payload: dict,
    user: dict = Depends(current_user)
):
    current = str(payload.get("current_password", ""))
    new_password = str(payload.get("new_password", ""))

    if not current or not new_password:
        raise HTTPException(
            status_code=400,
            detail="Current and new passwords are required"
        )
    if len(new_password) < 8:
        raise HTTPException(
            status_code=400,
            detail="Password must contain at least 8 characters"
        )

    row = q(
        "SELECT password_hash FROM users WHERE id = %s",
        (user["id"],),
        one=True
    )
    if not row or not check_password_hash(row["password_hash"], current):
        raise HTTPException(
            status_code=401,
            detail="Current password is incorrect"
        )

    q(
        """
        UPDATE users
        SET
            password_hash = %s,
            auth_version = auth_version + 1
        WHERE id = %s
        """,
        (generate_password_hash(new_password), user["id"]),
        commit=True
    )
    return {"message": "Password updated"}


# ============================================================
# PROFILE PHOTO
# ============================================================

@app.post("/api/auth/photo")
async def update_photo(
    image: UploadFile = File(...),
    user: dict = Depends(current_user)
):
    allowed = {"image/jpeg", "image/png", "image/webp"}
    if image.content_type not in allowed:
        raise HTTPException(
            status_code=400,
            detail="Only JPG, PNG, and WEBP images are allowed"
        )
    data = await image.read()
    if len(data) > 5 * 1024 * 1024:
        raise HTTPException(
            status_code=413,
            detail="Image must be 5 MB or smaller"
        )
    extensions = {
        "image/jpeg": "jpg",
        "image/png": "png",
        "image/webp": "webp"
    }
    filename = (
        "avatar_"
        + str(user["id"])
        + "_"
        + uuid.uuid4().hex
        + "."
        + extensions[image.content_type]
    )
    path = os.path.join(UPLOAD_DIR, filename)
    with open(path, "wb") as f:
        f.write(data)

    row = q(
        """
        UPDATE users
        SET avatar_filename = %s
        WHERE id = %s
        RETURNING
            id,
            full_name,
            username,
            email,
            user_type,
            location,
            avatar_filename
        """,
        (filename, user["id"]),
        one=True,
        commit=True
    )
    return {"message": "Photo updated", "user": _safe_user(row)}


# ============================================================
# PROFILE ACTIVITY AND NOTIFICATION PREFERENCES
# ============================================================

@app.get("/api/dashboard/stats")
def profile_stats(user: dict = Depends(current_user)):
    identifications = q(
        "SELECT COUNT(*) AS count FROM identifications WHERE user_id = %s",
        (user["id"],),
        one=True
    )
    community_posts = q(
        "SELECT COUNT(*) AS count FROM community_posts WHERE user_id = %s",
        (user["id"],),
        one=True
    )
    member_since = q(
        "SELECT created_at FROM users WHERE id = %s",
        (user["id"],),
        one=True
    )
    return {
        "identifications": int(identifications["count"] if identifications else 0),
        "community_posts": int(community_posts["count"] if community_posts else 0),
        "member_since": member_since["created_at"] if member_since else None,
    }


@app.get("/api/notifications/preferences")
def notification_preferences(user: dict = Depends(current_user)):
    row = q(
        """
        SELECT *
        FROM user_notification_preferences
        WHERE user_id = %s
        """,
        (user["id"],),
        one=True
    )
    if not row:
        row = q(
            """
            INSERT INTO user_notification_preferences (user_id)
            VALUES (%s)
            RETURNING *
            """,
            (user["id"],),
            one=True,
            commit=True
        )
    return {
        "pest_alert_notifications": bool(row["pest_alert_notifications"]),
        "agricultural_tips_updates": bool(row["agricultural_tips_updates"]),
        "community_activity": bool(row["community_activity"]),
    }


@app.put("/api/notifications/preferences")
def update_notification_preferences(
    payload: dict,
    user: dict = Depends(current_user)
):
    allowed = {
        "pest_alert_notifications": True,
        "agricultural_tips_updates": True,
        "community_activity": False,
    }
    current = notification_preferences(user)
    values = {
        key: bool(payload[key]) if key in payload else current[key]
        for key in allowed
    }
    row = q(
        """
        INSERT INTO user_notification_preferences (
            user_id,
            pest_alert_notifications,
            agricultural_tips_updates,
            community_activity
        )
        VALUES (%s, %s, %s, %s)
        ON CONFLICT (user_id)
        DO UPDATE SET
            pest_alert_notifications = EXCLUDED.pest_alert_notifications,
            agricultural_tips_updates = EXCLUDED.agricultural_tips_updates,
            community_activity = EXCLUDED.community_activity
        RETURNING *
        """,
        (
            user["id"],
            values["pest_alert_notifications"],
            values["agricultural_tips_updates"],
            values["community_activity"],
        ),
        one=True,
        commit=True
    )
    return {
        "pest_alert_notifications": bool(row["pest_alert_notifications"]),
        "agricultural_tips_updates": bool(row["agricultural_tips_updates"]),
        "community_activity": bool(row["community_activity"]),
    }


# ============================================================
# DASHBOARD
# ============================================================

def _weather_condition(code):
    try:
        value = int(code)
    except (TypeError, ValueError):
        return "Unknown"
    if value == 0:
        return "Clear sky"
    if value in (1, 2):
        return "Partly cloudy"
    if value == 3:
        return "Overcast"
    if value in (45, 48):
        return "Fog"
    if value in (51, 53, 55, 56, 57):
        return "Drizzle"
    if value in (61, 63, 65, 66, 67, 80, 81, 82):
        return "Rain"
    if value in (71, 73, 75, 77, 85, 86):
        return "Snow"
    if value in (95, 96, 99):
        return "Thunderstorm"
    return "Cloudy"


def _fetch_weather(location: str):
    place = (location or "").strip()
    if not place or place.lower() in {"system", "current farm"}:
        return None
    try:
        geo_query = urllib.parse.urlencode({"name": place, "count": 1, "language": "en"})
        geo_url = f"https://geocoding-api.open-meteo.com/v1/search?{geo_query}"
        with urllib.request.urlopen(geo_url, timeout=4) as response:
            geo = json.loads(response.read().decode("utf-8"))
        results = geo.get("results") or []
        if not results:
            return None
        match = results[0]
        latitude = match.get("latitude")
        longitude = match.get("longitude")
        if latitude is None or longitude is None:
            return None
        forecast_query = urllib.parse.urlencode(
            {
                "latitude": latitude,
                "longitude": longitude,
                "current": "temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m",
                "daily": "precipitation_sum",
                "forecast_days": 1,
                "wind_speed_unit": "kmh",
                "timezone": "auto",
            }
        )
        forecast_url = f"https://api.open-meteo.com/v1/forecast?{forecast_query}"
        with urllib.request.urlopen(forecast_url, timeout=4) as response:
            forecast = json.loads(response.read().decode("utf-8"))
        current = forecast.get("current") or {}
        daily = forecast.get("daily") or {}
        rainfall_values = daily.get("precipitation_sum") or []
        rainfall = rainfall_values[0] if rainfall_values else current.get("precipitation")
        city = match.get("name") or place
        admin = match.get("admin1")
        country = match.get("country")
        label = city
        if admin and admin.lower() not in city.lower():
            label = f"{city}, {admin}"
        elif country and country.lower() not in city.lower():
            label = f"{city}, {country}"
        updated = current.get("time")
        return {
            "available": True,
            "location": label,
            "message": "",
            "temperature": current.get("temperature_2m"),
            "humidity": current.get("relative_humidity_2m"),
            "rainfall": rainfall,
            "wind": current.get("wind_speed_10m"),
            "condition": _weather_condition(current.get("weather_code")),
            "updated_at": updated,
        }
    except (urllib.error.URLError, TimeoutError, ValueError, json.JSONDecodeError, OSError):
        return None


@app.get("/api/dashboard")
def dashboard(user: dict = Depends(current_user)):
    identifications = q(
        "SELECT COUNT(*) AS count FROM identifications WHERE user_id = %s",
        (user["id"],),
        one=True
    )
    identifications_week = q(
        """
        SELECT COUNT(*) AS count
        FROM identifications
        WHERE user_id = %s
          AND created_at >= CURRENT_DATE - INTERVAL '6 days'
        """,
        (user["id"],),
        one=True
    )
    pests_count = q("SELECT COUNT(*) AS count FROM pests", one=True)
    posts_count = q("SELECT COUNT(*) AS count FROM community_posts", one=True)
    alerts_count = q(
        "SELECT COUNT(*) AS count FROM alerts WHERE is_active = true",
        one=True
    )
    recent = q(
        """
        SELECT
            i.id,
            i.predicted_label,
            i.confidence,
            i.image_filename,
            i.created_at,
            p.common_name,
            p.slug,
            p.management
        FROM identifications i
        LEFT JOIN pests p ON p.id = i.pest_id
        WHERE i.user_id = %s
        ORDER BY i.created_at DESC
        LIMIT 6
        """,
        (user["id"],)
    )
    latest_tip = q(
        """
        SELECT *
        FROM tips
        WHERE is_published = true
        ORDER BY created_at DESC
        LIMIT 1
        """,
        one=True
    )
    latest_alerts = q(
        """
        SELECT *
        FROM alerts
        WHERE is_active = true
        ORDER BY created_at DESC
        LIMIT 4
        """
    )
    analytics_rows = q(
        """
        SELECT
            TO_CHAR(created_at::date, 'YYYY-MM-DD') AS period,
            COUNT(*) AS value
        FROM identifications
        WHERE user_id = %s
          AND created_at >= CURRENT_DATE - INTERVAL '6 days'
        GROUP BY created_at::date
        ORDER BY created_at::date ASC
        """,
        (user["id"],)
    )
    by_day = {
        str(row.get("period")): int(row.get("value") or 0)
        for row in (analytics_rows or [])
    }
    analytics = []
    today = datetime.now().date()
    for offset in range(6, -1, -1):
        day = today - timedelta(days=offset)
        key = day.isoformat()
        analytics.append({"period": key, "value": by_day.get(key, 0)})
    top_pest = q(
        """
        SELECT
            p.common_name AS label,
            COUNT(*) AS value
        FROM identifications i
        LEFT JOIN pests p ON p.id = i.pest_id
        WHERE i.user_id = %s AND i.pest_id IS NOT NULL
        GROUP BY p.id, p.common_name
        ORDER BY value DESC, p.common_name ASC
        LIMIT 1
        """,
        (user["id"],)
    )
    successful_count = q(
        "SELECT COUNT(*) AS count FROM identifications WHERE user_id = %s AND pest_id IS NOT NULL",
        (user["id"],),
        one=True
    )
    distribution = q(
        """
        WITH totals AS (
            SELECT COUNT(*)::numeric AS total
            FROM identifications
            WHERE user_id = %s AND pest_id IS NOT NULL
        )
        SELECT
            p.common_name AS label,
            COUNT(*) AS value,
            ROUND((COUNT(*) * 100.0) / NULLIF(totals.total, 0), 1) AS percentage
        FROM identifications i
        JOIN pests p ON p.id = i.pest_id
        CROSS JOIN totals
        WHERE i.user_id = %s AND i.pest_id IS NOT NULL
        GROUP BY p.id, p.common_name, totals.total
        ORDER BY value DESC
        """,
        (user["id"], user["id"])
    )
    user_posts = q(
        """
        SELECT
            cp.id,
            cp.title,
            cp.content,
            cp.created_at,
            'community_post' AS type
        FROM community_posts cp
        WHERE cp.user_id = %s
        ORDER BY cp.created_at DESC
        LIMIT 5
        """,
        (user["id"],)
    )
    successful_total = int(successful_count["count"] if successful_count else 0)
    recent_activity = []
    for row in recent or []:
        pest_name = row.get("common_name") or row.get("predicted_label") or "rice pest"
        recent_activity.append({
            "id": row.get("id"),
            "type": "identification",
            "title": f"You identified a rice pest ({pest_name})",
            "description": f"{float(row.get('confidence') or 0):.1f}% confidence",
            "timestamp": row.get("created_at"),
        })
    for row in user_posts or []:
        post_title = row.get("title") or "Update"
        recent_activity.append({
            "id": row.get("id"),
            "type": "community_post",
            "title": f'New community post: "{post_title}"',
            "description": (row.get("content") or post_title)[:120],
            "timestamp": row.get("created_at"),
        })
    recent_activity.sort(key=lambda item: item.get("timestamp") or "", reverse=True)
    recent_activity = recent_activity[:8]
    grouped_distribution = list(distribution or [])
    if len(grouped_distribution) > 4:
        head = grouped_distribution[:4]
        rest = grouped_distribution[4:]
        others_value = sum(int(item.get("value") or 0) for item in rest)
        others_pct = round(sum(float(item.get("percentage") or 0) for item in rest), 1)
        head.append({"label": "Others", "value": others_value, "percentage": others_pct})
        grouped_distribution = head
    top = top_pest[0] if top_pest else {"label": "No data", "value": 0}
    top_value = int(top.get("value") or 0)
    top["percentage"] = round((top_value * 100.0) / successful_total, 1) if successful_total else 0
    live_weather = _fetch_weather(user.get("location") or "")
    weather = live_weather or {
        "available": False,
        "location": user.get("location") or "Current farm",
        "message": "Live weather is unavailable for this location right now.",
        "condition": "",
    }
    return {
        "identifications": int(identifications["count"] if identifications else 0),
        "identifications_this_week": int(identifications_week["count"] if identifications_week else 0),
        "pests": int(pests_count["count"] if pests_count else 0),
        "community_posts": int(posts_count["count"] if posts_count else 0),
        "active_alerts": int(alerts_count["count"] if alerts_count else 0),
        "recent_identifications": recent or [],
        "latest_tip": latest_tip,
        "latest_alerts": latest_alerts or [],
        "analytics": analytics,
        "top_pest": top,
        "successful_identifications": successful_total,
        "pest_distribution": grouped_distribution,
        "recent_activity": recent_activity,
        "weather": weather,
    }


# ============================================================
# PEST INFORMATION
# ============================================================

@app.get("/api/pests")
def pests(
    _: dict = Depends(current_user)
):

    return q(
        """
        SELECT *
        FROM pests
        WHERE slug = ANY(%s)
        ORDER BY common_name
        """,
        (list(SUPPORTED_PEST_SLUGS),)
    )


# ============================================================
# AGRICULTURAL TIPS
# ============================================================

@app.get("/api/tips")
def tips(
    _: dict = Depends(current_user)
):

    return q(
        """
        SELECT *
        FROM tips
        WHERE is_published = true
        ORDER BY created_at DESC
        """
    )


# ============================================================
# PUBLIC ENDPOINTS
# ============================================================

@app.get("/api/public/alerts")
def public_alerts():
    """Public endpoint for latest pest alert - no authentication required."""
    alerts = q(
        """
        SELECT *
        FROM alerts
        WHERE is_active = true
        ORDER BY created_at DESC
        LIMIT 1
        """
    )
    if alerts and len(alerts) > 0:
        return alerts[0]
    return None

@app.get("/api/public/stats")
def public_stats():
    """Public endpoint for homepage statistics - no authentication required."""
    registered_farmers = q(
        "SELECT COUNT(*) AS count FROM users WHERE user_type IN ('Farmer', 'Agricultural Worker', 'Community Member')",
        one=True
    )
    identifications = q(
        "SELECT COUNT(*) AS count FROM identifications",
        one=True
    )
    library_entries = q(
        "SELECT COUNT(*) AS count FROM pests",
        one=True
    )
    successful_identifications = q(
        "SELECT COUNT(*) AS count FROM identifications WHERE pest_id IS NOT NULL",
        one=True
    )
    total_identifications = int(identifications["count"] if identifications else 0)
    successful = int(successful_identifications["count"] if successful_identifications else 0)
    accuracy = round((successful * 100.0) / total_identifications, 1) if total_identifications > 0 else 0.0
    
    return {
        "registered_farmers": int(registered_farmers["count"] if registered_farmers else 0),
        "identifications": total_identifications,
        "library_entries": int(library_entries["count"] if library_entries else 0),
        "accuracy": f"{accuracy}%"
    }


# ============================================================
# PEST ALERTS
# ============================================================

@app.get("/api/alerts")
def alerts(
    _: dict = Depends(current_user)
):

    return q(
        """
        SELECT *
        FROM alerts
        WHERE is_active = true
        ORDER BY created_at DESC
        """
    )


# ============================================================
# COMMUNITY POSTS - GET
# ============================================================

@app.get("/api/community")
def community(
    user: dict = Depends(current_user)
):

    return q(
        """
        SELECT
            cp.id,
            cp.title,
            cp.content,
            cp.category,
            CASE
                WHEN cp.image_path IS NOT NULL
                THEN '/uploads/' || cp.image_path
                ELSE NULL
            END AS image_url,
            cp.created_at,
                cp.user_id = %s AS is_owner,
            u.full_name,
            u.user_type
        FROM community_posts cp
        JOIN users u
            ON u.id = cp.user_id
        ORDER BY cp.created_at DESC
        """,
        (user["id"],),
    )


# ============================================================
# COMMUNITY POSTS - CREATE
# ============================================================

async def _store_community_image(upload: StarletteUploadFile) -> str:
    try:
        filename = upload.filename or ""
        extension = os.path.splitext(filename)[1].lower()
        allowed_extensions = {".jpg", ".jpeg", ".png", ".webp"}
        if extension not in allowed_extensions:
            raise HTTPException(
                status_code=415,
                detail="Choose a JPG, JPEG, PNG, or WEBP image.",
            )

        content = await upload.read(COMMUNITY_IMAGE_MAX_BYTES + 1)
        if not content:
            raise HTTPException(
                status_code=400,
                detail="The selected image is empty.",
            )
        if len(content) > COMMUNITY_IMAGE_MAX_BYTES:
            raise HTTPException(
                status_code=413,
                detail="Images must be 5 MB or smaller.",
            )

        try:
            with Image.open(BytesIO(content)) as image:
                image_format = image.format
                width, height = image.size
                if width <= 0 or height <= 0 or width * height > 40_000_000:
                    raise HTTPException(
                        status_code=400,
                        detail="The image dimensions are invalid or too large.",
                    )
                image.verify()
        except HTTPException:
            raise
        except (
            UnidentifiedImageError,
            OSError,
            Image.DecompressionBombError,
        ) as error:
            raise HTTPException(
                status_code=400,
                detail="The selected file is not a valid supported image.",
            ) from error

        image_details = COMMUNITY_IMAGE_FORMATS.get(image_format or "")
        if image_details is None:
            raise HTTPException(
                status_code=415,
                detail="Choose a JPG, JPEG, PNG, or WEBP image.",
            )
        expected_extension, expected_content_type = image_details
        matching_extensions = (
            {".jpg", ".jpeg"}
            if image_format == "JPEG"
            else {expected_extension}
        )
        if extension not in matching_extensions:
            raise HTTPException(
                status_code=400,
                detail="The image contents do not match its file extension.",
            )
        if upload.content_type:
            matching_types = (
                {expected_content_type, "image/jpg"}
                if image_format == "JPEG"
                else {expected_content_type}
            )
            if upload.content_type.lower() not in matching_types:
                raise HTTPException(
                    status_code=400,
                    detail="The image contents do not match its file type.",
                )

        stored_name = f"{uuid.uuid4().hex}{expected_extension}"
        relative_path = f"community/{stored_name}"
        destination = os.path.join(COMMUNITY_UPLOAD_DIR, stored_name)
        created = False
        try:
            with open(destination, "xb") as image_file:
                created = True
                image_file.write(content)
        except OSError as error:
            if created:
                try:
                    os.remove(destination)
                except FileNotFoundError:
                    pass
                except OSError:
                    logger.exception("Could not remove a partial community image.")
            raise HTTPException(
                status_code=500,
                detail="The image could not be saved.",
            ) from error
        return relative_path
    finally:
        await upload.close()


async def _read_community_post_fields(request: Request):
    image = None
    content_type = request.headers.get("content-type", "")
    if content_type.startswith("multipart/form-data"):
        try:
            form = await request.form()
        except Exception as error:
            raise HTTPException(
                status_code=400,
                detail="The multipart post request is invalid.",
            ) from error
        title = form.get("title", "")
        content = form.get("content", "")
        category = form.get("category", "Experiences")
        image_field = form.get("image")
        if isinstance(image_field, StarletteUploadFile):
            image = image_field
    elif content_type.startswith("application/json"):
        try:
            payload = await request.json()
        except json.JSONDecodeError as error:
            raise HTTPException(
                status_code=400,
                detail="The post request contains invalid JSON.",
            ) from error
        if not isinstance(payload, dict):
            raise HTTPException(
                status_code=400,
                detail="The post request must contain an object.",
            )
        title = payload.get("title", "")
        content = payload.get("content", "")
        category = payload.get("category", "Experiences")
    else:
        raise HTTPException(
            status_code=415,
            detail="Send a JSON or multipart community post.",
        )

    title = str(title or "").strip()
    content = str(content or "").strip()
    category = str(category or "Experiences").strip() or "Experiences"

    allowed_categories = {
        "Questions",
        "Experiences",
        "Success Stories",
        "Announcements",
    }
    if category not in allowed_categories:
        category = "Experiences"

    if not title or not content:
        raise HTTPException(
            status_code=400,
            detail="Title and content are required",
        )

    return title, content, category, image


def _remove_community_image(image_path: Optional[str]) -> None:
    if not image_path or not image_path.startswith("community/"):
        return
    stored_image = os.path.join(COMMUNITY_UPLOAD_DIR, os.path.basename(image_path))
    try:
        os.remove(stored_image)
    except FileNotFoundError:
        pass
    except OSError:
        logger.exception("Could not remove a community post image.")


@app.post("/api/community")
async def post(
    request: Request,
    user: dict = Depends(current_user),
):
    title, content, category, image = await _read_community_post_fields(request)
    image_path = (
        await _store_community_image(image)
        if image is not None
        else None
    )
    try:
        result = q(
            """
            INSERT INTO community_posts (
                user_id,
                title,
                content,
                category,
                image_path
            )
            VALUES (%s, %s, %s, %s, %s)
            RETURNING *
            """,
            (
                user["id"],
                title,
                content,
                category,
                image_path,
            ),
            one=True,
            commit=True,
        )
    except Exception:
        _remove_community_image(image_path)
        raise

    response = dict(result)
    response["image_url"] = (
        f"/uploads/{image_path}" if image_path is not None else None
    )
    response["is_owner"] = True
    return response


@app.put("/api/community/{post_id}")
async def update_community_post(
    post_id: int,
    request: Request,
    user: dict = Depends(current_user),
):
    title, content, category, image = await _read_community_post_fields(request)
    existing = q(
        """
        SELECT image_path
        FROM community_posts
        WHERE id = %s AND user_id = %s
        """,
        (post_id, user["id"]),
        one=True,
    )
    if existing is None:
        raise HTTPException(status_code=404, detail="Community post not found.")

    image_path = (
        await _store_community_image(image)
        if image is not None
        else None
    )
    try:
        result = q(
            """
            UPDATE community_posts
            SET title = %s,
                content = %s,
                category = %s,
                image_path = COALESCE(%s, image_path)
            WHERE id = %s AND user_id = %s
            RETURNING *
            """,
            (
                title,
                content,
                category,
                image_path,
                post_id,
                user["id"],
            ),
            one=True,
            commit=True,
        )
    except Exception:
        _remove_community_image(image_path)
        raise

    if result is None:
        _remove_community_image(image_path)
        raise HTTPException(status_code=404, detail="Community post not found.")

    if image_path is not None:
        _remove_community_image(existing.get("image_path"))

    response = dict(result)
    response["image_url"] = (
        f"/uploads/{response['image_path']}"
        if response.get("image_path")
        else None
    )
    response["is_owner"] = True
    return response


@app.delete("/api/community/{post_id}", status_code=204)
def delete_community_post(
    post_id: int,
    user: dict = Depends(current_user),
):
    result = q(
        """
        DELETE FROM community_posts
        WHERE id = %s AND user_id = %s
        RETURNING image_path
        """,
        (post_id, user["id"]),
        one=True,
        commit=True,
    )
    if result is None:
        raise HTTPException(status_code=404, detail="Community post not found.")

    _remove_community_image(result.get("image_path"))


# ============================================================
# IDENTIFICATION HISTORY
# ============================================================

@app.get("/api/history")
def history(
    user: dict = Depends(current_user)
):

    return q(
        """
        SELECT
            i.*,
            p.common_name,
            p.management
        FROM identifications i
        LEFT JOIN pests p
            ON p.id = i.pest_id
        WHERE i.user_id = %s
        ORDER BY i.created_at DESC
        """,
        (
            user["id"],
        )
    )


@app.delete("/api/history/{identification_id}", status_code=204)
def delete_history(
    identification_id: int,
    user: dict = Depends(current_user)
):
    deleted = q(
        """
        DELETE FROM identifications
        WHERE id = %s
          AND user_id = %s
        RETURNING id
        """,
        (identification_id, user["id"]),
        one=True,
        commit=True
    )
    if not deleted:
        raise HTTPException(
            status_code=404,
            detail="Identification not found"
        )
    return Response(status_code=204)


# ============================================================
# IMAGE IDENTIFICATION
# ============================================================

@app.post("/api/identify")
async def identify(
    image: UploadFile = File(...),
    user: dict = Depends(current_user)
):

    allowed = {
        "image/jpeg",
        "image/png",
        "image/webp"
    }

    if image.content_type not in allowed:

        raise HTTPException(
            status_code=400,
            detail="Only JPG, PNG, and WEBP images are allowed"
        )

    data = await image.read()

    if len(data) > 5 * 1024 * 1024:

        raise HTTPException(
            status_code=413,
            detail="Image must be 5 MB or smaller"
        )

    extensions = {
        "image/jpeg": "jpg",
        "image/png": "png",
        "image/webp": "webp"
    }

    ext = extensions[
        image.content_type
    ]

    filename = (
        datetime.utcnow().strftime(
            "%Y%m%d%H%M%S%f"
        )
        + "_"
        + uuid.uuid4().hex
        + "."
        + ext
    )

    path = os.path.join(
        UPLOAD_DIR,
        filename
    )

    with open(
        path,
        "wb"
    ) as f:

        f.write(data)

    # ========================================================
    # CNN / YOLO PREDICTION
    # ========================================================

    try:

        prediction = predict_image(
            path
        )

    except FileNotFoundError as e:

        raise HTTPException(
            status_code=503,
            detail=str(e)
        )

    except Exception as e:

        raise HTTPException(
            status_code=500,
            detail=f"Image analysis failed: {e}"
        )

    # ========================================================
    # FIND PEST INFORMATION
    # ========================================================

    pest = None

    if prediction.get("slug"):

        pest = q(
            """
            SELECT *
            FROM pests
            WHERE slug = %s
            LIMIT 1
            """,
            (
                prediction.get("slug"),
            ),
            one=True
        )

    # ========================================================
    # SAVE IDENTIFICATION
    # ========================================================

    detection_count = len(
        prediction.get(
            "detections",
            []
        )
    )

    record = q(
        """
        INSERT INTO identifications (
            user_id,
            pest_id,
            image_filename,
            predicted_label,
            confidence,
            detection_count,
            model_name
        )
        VALUES (
            %s,
            %s,
            %s,
            %s,
            %s,
            %s,
            %s
        )
        RETURNING
            id,
            created_at
        """,
        (
            user["id"],
            pest["id"] if pest else None,
            filename,
            prediction["label"],
            prediction["confidence"],
            detection_count,
            "CNN-YOLOv8"
        ),
        one=True,
        commit=True
    )

    return {
        "prediction": prediction,
        "pest": pest,
        "record": record,
        "image_url": f"/uploads/{filename}"
    }


# ============================================================
# ADMIN - USERS
# ============================================================

@app.get("/api/admin/users")
def admin_users(
    page: int = 1,
    page_size: int = 20,
    search: str = "",
    user_type: str = "all",
    sort: str = "newest",
    _: dict = Depends(admin_user)
):
    if page < 1:
        raise HTTPException(status_code=400, detail="Page must be at least 1")
    if page_size < 1 or page_size > 100:
        raise HTTPException(
            status_code=400,
            detail="Page size must be between 1 and 100"
        )

    allowed_user_types = {
        "Farmer",
        "Agricultural Worker",
        "Community Member",
        "Administrator",
    }
    if user_type != "all" and user_type not in allowed_user_types:
        raise HTTPException(status_code=400, detail="Invalid user type")
    if sort not in {"newest", "oldest"}:
        raise HTTPException(status_code=400, detail="Invalid registration date sort")

    conditions = []
    params = []
    if user_type != "all":
        conditions.append("user_type = %s")
        params.append(user_type)
    search = search.strip()
    if search:
        escaped_search = (
            search.replace("\\", "\\\\")
            .replace("%", "\\%")
            .replace("_", "\\_")
        )
        conditions.append(
            "(full_name ILIKE %s ESCAPE '\\' "
            "OR username ILIKE %s ESCAPE '\\' "
            "OR email ILIKE %s ESCAPE '\\')"
        )
        search_pattern = f"%{escaped_search}%"
        params.extend([search_pattern, search_pattern, search_pattern])

    where_clause = f"WHERE {' AND '.join(conditions)}" if conditions else ""
    order_direction = "ASC" if sort == "oldest" else "DESC"
    offset = (page - 1) * page_size

    try:
        count = q(
            f"SELECT COUNT(*) AS total FROM users {where_clause}",
            tuple(params),
            one=True
        )
        users = q(
            f"""
            SELECT
                id,
                full_name,
                username,
                email,
                user_type,
                location,
                created_at
            FROM users
            {where_clause}
            ORDER BY created_at {order_direction}, id {order_direction}
            LIMIT %s OFFSET %s
            """,
            tuple(params + [page_size, offset])
        )
    except psycopg2.Error:
        logger.exception("Could not load admin user list")
        raise HTTPException(
            status_code=500,
            detail="Unable to load registered users"
        )

    total = int(count["total"]) if count else 0
    return {
        "items": users,
        "total": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size,
    }


@app.get("/api/admin/stats")
def admin_stats(
    _: dict = Depends(admin_user)
):
    try:
        stats = q(
            """
            SELECT
                COUNT(*) AS total_users,
                COUNT(*) FILTER (WHERE user_type = 'Farmer') AS farmers,
                COUNT(*) FILTER (WHERE user_type = 'Agricultural Worker') AS agricultural_workers,
                COUNT(*) FILTER (WHERE user_type = 'Community Member') AS community_members,
                COUNT(*) FILTER (WHERE user_type = 'Administrator') AS administrators,
                COUNT(*) FILTER (
                    WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'
                ) AS newly_registered
            FROM users
            """,
            one=True
        )
    except psycopg2.Error:
        logger.exception("Could not load admin user statistics")
        raise HTTPException(
            status_code=500,
            detail="Unable to load user statistics"
        )
    return {key: int(value) for key, value in stats.items()}


@app.get("/api/admin/users/{user_id}")
def admin_user_details(
    user_id: int,
    _: dict = Depends(admin_user)
):
    try:
        user = q(
            """
            SELECT
                id,
                full_name,
                username,
                email,
                user_type,
                location,
                created_at
            FROM users
            WHERE id = %s
            """,
            (user_id,),
            one=True
        )
    except psycopg2.Error:
        logger.exception("Could not load admin user details")
        raise HTTPException(
            status_code=500,
            detail="Unable to load user details"
        )
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user


# ============================================================
# ADMIN - IDENTIFICATIONS
# ============================================================

@app.get("/api/admin/identifications")
def admin_identifications(
    _: dict = Depends(admin_user)
):

    return q(
        """
        SELECT
            i.*,
            u.full_name,
            p.common_name
        FROM identifications i
        JOIN users u
            ON u.id = i.user_id
        LEFT JOIN pests p
            ON p.id = i.pest_id
        ORDER BY i.created_at DESC
        LIMIT 100
        """
    )


# ============================================================
# ADMIN - TIPS
# ============================================================

@app.post("/api/admin/tips")
def admin_tip(
    payload: dict,
    _: dict = Depends(admin_user)
):

    title = str(
        payload.get("title", "")
    ).strip()

    content = str(
        payload.get("content", "")
    ).strip()

    if not title or not content:

        raise HTTPException(
            status_code=400,
            detail="Title and content required"
        )

    return q(
        """
        INSERT INTO tips (
            title,
            content
        )
        VALUES (
            %s,
            %s
        )
        ON CONFLICT(title)
        DO UPDATE SET
            content = EXCLUDED.content
        RETURNING *
        """,
        (
            title,
            content
        ),
        one=True,
        commit=True
    )


# ============================================================
# ADMIN - ALERTS
# ============================================================

@app.post("/api/admin/alerts")
def admin_alert(
    payload: dict,
    _: dict = Depends(admin_user)
):

    title = str(
        payload.get("title", "")
    ).strip()

    content = str(
        payload.get("content", "")
    ).strip()

    severity = str(
        payload.get(
            "severity",
            "INFO"
        )
    ).strip()

    if not title or not content:

        raise HTTPException(
            status_code=400,
            detail="Title and content required"
        )

    return q(
        """
        INSERT INTO alerts (
            title,
            content,
            severity
        )
        VALUES (
            %s,
            %s,
            %s
        )
        ON CONFLICT(title)
        DO UPDATE SET
            content = EXCLUDED.content,
            severity = EXCLUDED.severity,
            is_active = true
        RETURNING *
        """,
        (
            title,
            content,
            severity
        ),
        one=True,
        commit=True
    )


# ============================================================
# ADMIN - PESTS
# ============================================================

@app.post("/api/admin/pests")
def admin_pest(
    payload: dict,
    _: dict = Depends(admin_user)
):

    keys = [
        "slug",
        "common_name",
        "scientific_name",
        "description",
        "symptoms",
        "damage",
        "management"
    ]

    for key in keys:

        if not str(
            payload.get(key, "")
        ).strip():

            raise HTTPException(
                status_code=400,
                detail="All pest fields are required"
            )

    sql = """
        INSERT INTO pests (
            slug,
            common_name,
            scientific_name,
            description,
            symptoms,
            damage,
            management
        )
        VALUES (
            %s,
            %s,
            %s,
            %s,
            %s,
            %s,
            %s
        )
        ON CONFLICT(slug)
        DO UPDATE SET
            common_name = EXCLUDED.common_name,
            scientific_name = EXCLUDED.scientific_name,
            description = EXCLUDED.description,
            symptoms = EXCLUDED.symptoms,
            damage = EXCLUDED.damage,
            management = EXCLUDED.management
        RETURNING *
    """

    values = tuple(
        str(
            payload[k]
        ).strip()
        for k in keys
    )

    return q(
        sql,
        values,
        one=True,
        commit=True
    )


# ============================================================
# END
# ============================================================