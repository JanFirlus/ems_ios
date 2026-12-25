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
CONSENT_PATH = "/api/v1/assistant/consent"
STAMP = re.compile(r'"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?)(Z|[+-]\d\d:\d\d)?"')
FIXTURES = json.loads((Path(__file__).parent / "mock" / "fixtures.json").read_text(encoding="utf-8"))
FIXTURES["/api/v1/help"]["sections"].append({"title": "Einstellungen", "pages": [
    {"id": "assistent", "title": "KI-Assistent", "summary": "Fragen zu deinen Energiedaten stellen."}]})
FIXTURES["/api/v1/help"]["contexts"]["assistant"] = "assistent"
CONSENT_TEXT = {
    "text_version": "1", "title": "Nutzung externer KI-Dienste",
    "accept_label": "Zustimmen und KI-Assistent nutzen", "decline_label": "Ablehnen",
    # Wortlaut aus docs/ki-anbieter.md
    "paragraphs": [
        "Der KI-Assistent verwendet einen externen KI-Anbieter, den Ihr EMS-Betreiber mit eigenem Konto eingerichtet hat. Bei der Nutzung werden Ihre Anfragen, der bisherige Gesprächsverlauf sowie für die Beantwortung relevante Anlagen-, Verbrauchs-, Tarif- und Gerätedaten einschließlich Gerätenamen, Ladeständen, Zählerständen und Kontostand beim Stromanbieter an diesen Anbieter übertragen.",
        "Ihr EMS sendet KI-Anfragen direkt an den ausgewählten KI-Anbieter, nicht über Server von Webservice Firlus. Webservice Firlus stellt die Software mit dieser Schnittstelle bereit.",
        "Der KI-Anbieter verarbeitet die Daten nach seinen Vertrags- und Datenschutzbedingungen, gegebenenfalls auch außerhalb der EU. Welche Bedingungen gelten, hängt vom Konto Ihres EMS-Betreibers ab. Ihr EMS-Betreiber wählt den Anbieter aus, schließt die nötigen Verträge und beantwortet Fragen zur Verarbeitung.",
        "Geben Sie keine vertraulichen Angaben und keine unnötigen personenbezogenen Daten ein, auch nicht über andere Personen.",
        "Die Nutzung ist freiwillig. Ohne Zustimmung bleibt nur der KI-Assistent gesperrt. Sie können Ihre Zustimmung jederzeit unter Konto → Datenschutz mit Wirkung für die Zukunft widerrufen. Für bereits übermittelte Daten gelten die Löschregelungen des KI-Anbieters.",
    ],
}
CONSENT_NOTES = [
    "Laut Anthropic (Stand 24.12.2026) werden Inhalte aus der API nicht zum Training verwendet und in der Regel innerhalb von 30 Tagen gelöscht. Bei Verdacht auf Regelverstöße können sie bis zu 2 Jahre gespeichert bleiben, zugehörige Bewertungen bis zu 7 Jahre.",
    "Die API ist nach den Bedingungen von Anthropic nicht für die Nutzung durch Verbraucher bestimmt.",
]
# Zustimmungen des Admins: Anbieter -> Zeitpunkt. Jede Anmeldung beginnt ohne.
CONSENTS: dict[str, str] = {}
# Für die Uhr: Ausschnitt aus GET /api/v1/vehicles/summary
FIXTURES["/api/v1/vehicles/summary"] = {"vehicles": [
    {"id": "demo-vehicle-elroq", "name": "Škoda Elroq", "enabled": True, "soc_percent": 64.0, "soc_estimated": True,
     "charge_point_id": "demo-wallbox-carport", "charge_point_name": "Carport", "power_w": 11000.0, "charging": True},
    {"id": "demo-vehicle-second", "name": "Zweitwagen", "enabled": True, "soc_percent": None, "soc_estimated": False,
     "charge_point_id": "demo-wallbox-garage", "charge_point_name": "Garage", "power_w": 0.0, "charging": False}]}
WALLBOXES = {"demo-wallbox-garage": "Garage", "demo-wallbox-carport": "Carport"}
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

    def consent(self) -> dict:
        if self.is_demo:
            return {"available": False, "unavailable_reason": "demo", "providers": []}
        return {"available": True, "unavailable_reason": None, **CONSENT_TEXT, "default_provider": "a", "providers": [
            {"id": p, "label": f"Anbieter {p.upper()}", "company": f"Beispielfirma {p.upper()} GmbH", "configured": True,
             "privacy_url": "https://example.com/privacy", "terms_url": "https://example.com/terms",
             "notes": CONSENT_NOTES,
             "state": "granted" if p in CONSENTS else "missing", "consented_at": CONSENTS.get(p),
             "consented_version": "1" if p in CONSENTS else None} for p in "ab"]}

    def do_GET(self) -> None:
        url = urlsplit(self.path)
        if url.path == CONSENT_PATH:
            return self.reply(200, self.consent())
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
            CONSENTS.clear()
            return self.reply(200, self.token(data.get("username", "")))
        if self.path == "/api/v1/auth/refresh":
            return self.reply(200, self.token(data.get("refresh_token", "").removeprefix("refresh-")))
        if self.path == "/api/v1/auth/app-logout":
            return self.reply(200, {})
        if not self.is_demo and self.path == CONSENT_PATH:
            if self.command == "DELETE":
                CONSENTS.clear()
            else:
                CONSENTS[data["provider"]] = RECORDED.isoformat()  # wird auf "jetzt" verschoben
            return self.reply(200, self.consent())
        if not self.is_demo and self.path == "/api/v1/assistant/chat":
            if data.get("provider") not in CONSENTS:
                return self.reply(403, {"detail": "Zustimmung fehlt", "code": "ai_consent_required"})
            return self.reply(200, {"conversation_id": "c1", "reply": "Antwort der Attrappe", "provider": data["provider"],
                                    "provider_label": f"Anbieter {data['provider'].upper()}"})
        if not self.is_demo and self.path == "/api/v1/auth/me/app-sessions":
            return self.reply(200, {"id": "uhr", "device_name": data["device_name"], "refresh_token": "refresh-admin"})
        if not self.is_demo and self.path == "/api/v1/vehicles/authorize":
            box = data.get("wallbox_id")
            if box is None:
                return self.reply(409, {"detail": {"message": "Wallbox wählen", "wallboxes": [
                    {"id": i, "name": n, "state": "assigned" if n == "Carport" else "free", "vehicle_name": "Škoda Elroq",
                     "plugged_for_s": 1200} for i, n in WALLBOXES.items()]}})
            return self.reply(200, {"result": "started", "wallbox_id": box, "wallbox_name": WALLBOXES[box],
                                    "vehicle_id": data["vehicle_id"], "vehicle_name": "Škoda Elroq"})
        if not self.is_demo and self.path.startswith("/api/v1/charging/points/") and self.path.endswith(("/pause", "/resume")):
            return self.reply(200, FIXTURES["/api/v1/charging"])
        return self.reply(403, {"detail": READ_ONLY})

    do_PUT = do_PATCH = do_DELETE = do_POST

    def log_message(self, *args) -> None:
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
