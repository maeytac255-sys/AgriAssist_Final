import asyncio
import hashlib
import json
import smtplib
import unittest
from unittest.mock import MagicMock, patch

from fastapi import HTTPException
from fastapi.testclient import TestClient
from starlette.requests import Request
from werkzeug.security import check_password_hash

with patch("psycopg2.connect") as connect:
    connection = MagicMock()
    cursor = MagicMock()
    cursor.description = None
    connection.cursor.return_value.__enter__.return_value = cursor
    connect.return_value = connection

    from api import main


def _request():
    return Request(
        {
            "type": "http",
            "method": "POST",
            "path": "/api/auth/forgot-password",
            "headers": [],
            "client": ("127.0.0.1", 12345),
            "server": ("testserver", 80),
            "scheme": "http",
            "query_string": b"",
        }
    )


class IdentificationHistoryDeleteTests(unittest.TestCase):
    def test_delete_route_requires_authentication(self):
        response = TestClient(main.app).delete("/api/history/41")

        self.assertEqual(response.status_code, 401)

    def test_authenticated_delete_route_returns_no_content(self):
        token = main.make_token(
            {"id": 7, "user_type": "Farmer", "auth_version": 0}
        )
        with patch.object(main, "q", side_effect=[
            {"id": 7, "auth_version": 0},
            {"id": 41},
        ]):
            response = TestClient(main.app).delete(
                "/api/history/41",
                headers={"Authorization": f"Bearer {token}"},
            )

        self.assertEqual(response.status_code, 204)

    def test_delete_is_scoped_to_the_authenticated_owner(self):
        with patch.object(main, "q", return_value={"id": 41}) as query:
            response = main.delete_history(41, {"id": 7})

        self.assertEqual(response.status_code, 204)
        sql, params = query.call_args.args[:2]
        self.assertIn("WHERE id = %s", sql)
        self.assertIn("AND user_id = %s", sql)
        self.assertEqual(params, (41, 7))
        self.assertTrue(query.call_args.kwargs["commit"])

    def test_missing_or_unowned_record_returns_not_found(self):
        with patch.object(main, "q", return_value=None):
            with self.assertRaises(HTTPException) as raised:
                main.delete_history(41, {"id": 8})

        self.assertEqual(raised.exception.status_code, 404)


class CommunityPostOwnershipTests(unittest.TestCase):
    def test_list_marks_only_the_authenticated_user_posts_as_owned(self):
        with patch.object(main, "q", return_value=[]) as query:
            main.community({"id": 7})

        self.assertIn("cp.user_id = %s AS is_owner", query.call_args.args[0])
        self.assertEqual(query.call_args.args[1], (7,))

    def test_delete_is_scoped_to_the_authenticated_owner(self):
        with patch.object(main, "q", return_value={"image_path": None}) as query:
            main.delete_community_post(41, {"id": 7})

        sql, params = query.call_args.args[:2]
        self.assertIn("WHERE id = %s AND user_id = %s", sql)
        self.assertEqual(params, (41, 7))
        self.assertTrue(query.call_args.kwargs["commit"])

    def test_missing_or_unowned_post_returns_not_found(self):
        with patch.object(main, "q", return_value=None):
            with self.assertRaises(HTTPException) as raised:
                main.delete_community_post(41, {"id": 8})

        self.assertEqual(raised.exception.status_code, 404)

    def test_update_is_scoped_to_the_authenticated_owner(self):
        async def receive():
            return {
                "type": "http.request",
                "body": json.dumps(
                    {
                        "title": "Updated title",
                        "content": "Updated content",
                        "category": "Questions",
                    }
                ).encode(),
                "more_body": False,
            }

        request = Request(
            {
                "type": "http",
                "method": "PUT",
                "path": "/api/community/41",
                "headers": [(b"content-type", b"application/json")],
                "client": ("127.0.0.1", 12345),
                "server": ("testserver", 80),
                "scheme": "http",
                "query_string": b"",
            },
            receive=receive,
        )
        updated = {
            "id": 41,
            "title": "Updated title",
            "content": "Updated content",
            "category": "Questions",
            "image_path": None,
        }
        with patch.object(
            main,
            "q",
            side_effect=[{"image_path": None}, updated],
        ) as query:
            result = asyncio.run(
                main.update_community_post(41, request, {"id": 7})
            )

        update_sql, update_params = query.call_args.args[:2]
        self.assertIn("WHERE id = %s AND user_id = %s", update_sql)
        self.assertEqual(update_params[-2:], (41, 7))
        self.assertEqual(result["title"], "Updated title")
        self.assertTrue(result["is_owner"])


class PasswordRecoveryTests(unittest.TestCase):
    def test_known_and_unknown_emails_receive_the_same_response(self):
        settings = {"host": "smtp.example.test"}
        with (
            patch.object(main, "_password_reset_email_settings", return_value=settings),
            patch.object(main, "_create_password_reset_request", return_value=(1, "secret-token")),
            patch.object(main, "_send_password_reset_email") as send_email,
        ):
            known = main.forgot_password(
                {"email": "farmer@example.test"},
                _request(),
            )
            send_email.assert_called_once_with(
                "farmer@example.test",
                "secret-token",
                settings,
            )

        with (
            patch.object(main, "_password_reset_email_settings", return_value=settings),
            patch.object(main, "_create_password_reset_request", return_value=(2, None)),
            patch.object(main, "_send_password_reset_email") as send_email,
        ):
            unknown = main.forgot_password(
                {"email": "unknown@example.test"},
                _request(),
            )
            send_email.assert_not_called()

        self.assertEqual(known, unknown)

    def test_invalid_email_is_rejected(self):
        with self.assertRaises(HTTPException) as raised:
            main.forgot_password({"email": "not-an-email"}, _request())

        self.assertEqual(raised.exception.status_code, 400)

    def test_missing_smtp_configuration_is_reported(self):
        with patch.dict(main.os.environ, {}, clear=True):
            with self.assertRaises(HTTPException) as raised:
                main._password_reset_email_settings()

        self.assertEqual(raised.exception.status_code, 503)
        self.assertIn("SMTP_HOST", raised.exception.detail)

    def test_email_delivery_failure_keeps_generic_response_and_invalidates_token(self):
        settings = {"host": "smtp.example.test"}
        with (
            patch.object(main, "_password_reset_email_settings", return_value=settings),
            patch.object(main, "_create_password_reset_request", return_value=(3, "one-time-token")),
            patch.object(
                main,
                "_send_password_reset_email",
                side_effect=smtplib.SMTPException("delivery failed"),
            ),
            patch.object(main, "q") as query,
            patch.object(main.logger, "exception"),
        ):
            response = main.forgot_password(
                {"email": "farmer@example.test"},
                _request(),
            )

        self.assertEqual(
            response["message"],
            (
                "If an account exists for that email, the recovery request has "
                "been received. If a reset token arrives, enter it below."
            ),
        )
        self.assertEqual(query.call_args.args[1], (3,))

    def test_rate_limit_blocks_before_creating_another_request(self):
        connection = MagicMock()
        cursor = MagicMock()
        cursor.fetchone.side_effect = [
            {"count": main.PASSWORD_RESET_EMAIL_LIMIT},
            {"count": 0},
        ]
        connection.cursor.return_value.__enter__.return_value = cursor

        with patch.object(main, "db", return_value=connection):
            with self.assertRaises(HTTPException) as raised:
                main._create_password_reset_request(
                    "farmer@example.test",
                    "127.0.0.1",
                )

        self.assertEqual(raised.exception.status_code, 429)
        self.assertTrue(connection.rollback.called)
        self.assertFalse(
            any(
                "INSERT INTO password_reset_requests" in call.args[0]
                for call in cursor.execute.call_args_list
            )
        )

    def test_only_a_hash_of_the_reset_token_is_stored(self):
        connection = MagicMock()
        cursor = MagicMock()
        cursor.fetchone.side_effect = [
            {"count": 0},
            {"count": 0},
            {"id": 7},
            {"id": 11},
        ]
        connection.cursor.return_value.__enter__.return_value = cursor
        token = "raw-reset-token"

        with (
            patch.object(main, "db", return_value=connection),
            patch.object(main.secrets, "token_urlsafe", return_value=token),
        ):
            request_id, returned_token = main._create_password_reset_request(
                "farmer@example.test",
                "127.0.0.1",
            )

        insert_call = next(
            call
            for call in cursor.execute.call_args_list
            if "INSERT INTO password_reset_requests" in call.args[0]
        )
        self.assertEqual(request_id, 11)
        self.assertEqual(returned_token, token)
        self.assertEqual(
            insert_call.args[1][3],
            hashlib.sha256(token.encode("utf-8")).hexdigest(),
        )
        self.assertNotIn(token, insert_call.args[1])

    def test_valid_token_updates_password_and_consumes_reset_tokens(self):
        connection = MagicMock()
        cursor = MagicMock()
        cursor.fetchone.return_value = {"id": 9, "user_id": 7}
        cursor.rowcount = 1
        connection.cursor.return_value.__enter__.return_value = cursor
        old_token = "one-time-reset-token"

        with patch.object(main, "db", return_value=connection):
            response = main.reset_password(
                {"token": old_token, "new_password": "new-password-123"}
            )

        self.assertIn("Password updated", response["message"])
        statements = [call.args[0] for call in cursor.execute.call_args_list]
        self.assertTrue(any("auth_version = auth_version + 1" in sql for sql in statements))
        self.assertTrue(any("used_at = CURRENT_TIMESTAMP" in sql for sql in statements))
        self.assertNotIn(old_token, str(cursor.execute.call_args_list))
        password_update = next(
            call
            for call in cursor.execute.call_args_list
            if "UPDATE users" in call.args[0]
        )
        self.assertTrue(check_password_hash(password_update.args[1][0], "new-password-123"))
        self.assertTrue(connection.commit.called)

    def test_invalid_or_reused_token_is_rejected(self):
        connection = MagicMock()
        cursor = MagicMock()
        cursor.fetchone.return_value = None
        connection.cursor.return_value.__enter__.return_value = cursor

        with patch.object(main, "db", return_value=connection):
            with self.assertRaises(HTTPException) as raised:
                main.reset_password(
                    {"token": "already-used-token", "new_password": "new-password-123"}
                )

        self.assertEqual(raised.exception.status_code, 400)
        self.assertIn("used_at IS NULL", cursor.execute.call_args.args[0])
        self.assertIn("expires_at > CURRENT_TIMESTAMP", cursor.execute.call_args.args[0])
        self.assertTrue(connection.rollback.called)

    def test_password_reset_invalidates_existing_jwt_versions(self):
        with (
            patch.object(
                main.jwt,
                "decode",
                return_value={"sub": "7", "ver": 0},
            ),
            patch.object(
                main,
                "q",
                return_value={"id": 7, "auth_version": 1},
            ),
        ):
            with self.assertRaises(HTTPException) as raised:
                main.current_user("Bearer existing-token")

        self.assertEqual(raised.exception.status_code, 401)


if __name__ == "__main__":
    unittest.main()
