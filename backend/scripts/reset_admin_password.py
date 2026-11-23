"""Reset the existing AgriAssist administrator password once, on explicit invocation."""

import getpass
import hmac
import os
import sys
from pathlib import Path

import psycopg2
from dotenv import load_dotenv
from werkzeug.security import generate_password_hash


BACKEND_DIR = Path(__file__).resolve().parents[1]
load_dotenv(BACKEND_DIR / ".env")


def connect_to_database():
    database_url = os.getenv("DATABASE_URL")
    if database_url:
        return psycopg2.connect(database_url)

    return psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "agriassist_db"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD", "postgres"),
    )


def prompt_for_password():
    password = getpass.getpass("New admin password: ")
    confirmation = getpass.getpass("Confirm new admin password: ")

    if len(password) < 8:
        raise ValueError("Password must contain at least 8 characters.")
    if not hmac.compare_digest(password, confirmation):
        raise ValueError("The passwords do not match.")

    return password


def main():
    try:
        password = prompt_for_password()
    except ValueError as error:
        print(str(error), file=sys.stderr)
        return 1

    password_hash = generate_password_hash(password)
    connection = None

    try:
        connection = connect_to_database()
        with connection.cursor() as cursor:
            cursor.execute(
                """
                UPDATE users
                SET password_hash = %s
                WHERE id = %s
                  AND username = %s
                  AND user_type = %s
                """,
                (password_hash, 1, "admin", "Administrator"),
            )

            if cursor.rowcount != 1:
                updated_rows = cursor.rowcount
                connection.rollback()
                print(
                    "No changes committed: the account guard matched "
                    f"{updated_rows} rows; expected exactly 1.",
                    file=sys.stderr,
                )
                return 1

        connection.commit()
    except psycopg2.Error as error:
        if connection is not None:
            connection.rollback()
        print(
            "Password reset failed and the transaction was rolled back "
            f"({type(error).__name__}). Check the backend database configuration.",
            file=sys.stderr,
        )
        return 1
    finally:
        if connection is not None:
            connection.close()

    print("Administrator password reset successfully for user ID 1 (admin).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
