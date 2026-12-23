#!/usr/bin/env python3
"""Attrappe des EMS für Oberflächentests: beantwortet die GET-Aufrufe der App aus mock/fixtures.json.

    python3 tools/mock_ems.py [port]      # Standard 8099

Alle Werte sind simuliert. Zeitstempel werden auf "jetzt" verschoben, damit nichts veraltet aussieht.
Benutzer "demo" bekommt die Rolle user (wie die öffentliche Demo), jeder andere die Rolle admin.
"""
import json
import re
import sys
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

RECORDED = datetime.fromisoformat("2026-12-23T19:49:05+00:00")
STAMP = re.compile(r'"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?)(Z|[+-]\d\d:\d\d)?"')
FIXTURES = json.loads((Path(__file__).parent / "mock" / "fixtures.json").read_text(encoding="utf-8"))
READ_ONLY = "Die Demo ist nur zum Ansehen."


def shifted(value) -> bytes:
    delta = datetime.now(timezone.utc) - RECORDED

    def move(m: re.Match) -> str:
        t = datetime.fromisoformat(m[1] + (m[2] or "").replace("Z", "+00:00")) + delta
        return f'"{t.isoformat()}"'

    return STAMP.sub(move, json.dumps(value, ensure_ascii=False)).encode()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def reply(self, code: int, value) -> None:
        body = shifted(value)
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def body(self) -> dict:
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        return json.loads(raw) if raw else {}

    @property
    def is_demo(self) -> bool:
        return self.headers.get("Authorization") == "Bearer access-demo"

    @staticmethod
    def token(user: str) -> dict:
        return {"access_token": "access-demo" if user == "demo" else "access-admin", "expires_in": 1800,
                "refresh_token": f"refresh-{user}", "username": user, "role": "user" if user == "demo" else "admin"}

    def do_GET(self) -> None:
        url = urlsplit(self.path)
        if url.path == "/api/v1/demo" and not self.is_demo:
            return self.reply(200, {"demo": False})
        if url.path == "/api/v1/auth/me" and self.is_demo:
            return self.reply(200, {"id": "1", "username": "demo", "role": "user"})
        if url.path == "/api/v1/health":
            return self.reply(200, {"status": "ok"})
        key = url.path
        if key == "/api/v1/energy/summary":
            key += "?period=" + parse_qs(url.query).get("period", ["day"])[0]
        if key in FIXTURES:
            return self.reply(200, FIXTURES[key])
        return self.reply(404, {"detail": "Not Found"})

    def do_POST(self) -> None:
        data = self.body()
        if self.path == "/api/v1/auth/app-login":
            return self.reply(200, self.token(data.get("username", "")))
        if self.path == "/api/v1/auth/refresh":
            return self.reply(200, self.token(data.get("refresh_token", "").removeprefix("refresh-")))
        if self.path == "/api/v1/auth/app-logout":
            return self.reply(200, {})
        return self.reply(403, {"detail": READ_ONLY})

    do_PUT = do_PATCH = do_DELETE = do_POST

    def log_message(self, *args) -> None:
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
