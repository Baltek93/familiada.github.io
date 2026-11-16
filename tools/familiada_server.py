#!/usr/bin/env python3
"""Serwer gry Familiada (bez internetu, tylko biblioteka standardowa).

- serwuje zbudowaną grę z build/web,
- GET  /api/wyniki  -> zawartość wyniki/wyniki.json (404, gdy jeszcze nie ma),
- PUT  /api/wyniki  -> zapisuje tabelę wyników do wyniki/wyniki.json
                       i wyniki/wyniki.csv (do otwarcia w Excelu).

Użycie: python3 tools/familiada_server.py [--port 8080]
"""

import argparse
import csv
import http.server
import io
import json
import os
import sys
from functools import partial

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB_DIR = os.path.join(ROOT, "build", "web")
DATA_DIR = os.path.join(ROOT, "wyniki")
JSON_PATH = os.path.join(DATA_DIR, "wyniki.json")
CSV_PATH = os.path.join(DATA_DIR, "wyniki.csv")
MAX_BODY = 1024 * 1024  # 1 MB — tabela wyników jest malutka


def write_atomic(path, data: bytes):
    """Zapis przez plik tymczasowy — przerwany zapis nie psuje pliku."""
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)


def scoreboard_csv(state) -> bytes:
    """Tabela wyników jako CSV dla polskiego Excela (średnik, UTF-8 z BOM)."""
    teams = state.get("teamNames") or ["Drużyna 1", "Drużyna 2"]
    competitions = state.get("competitions") or []
    out = io.StringIO()
    w = csv.writer(out, delimiter=";")
    header = ["Konkurencja"]
    for t in teams:
        header += [f"{t} – punkty", f"{t} – szyfr"]
    w.writerow(header)
    totals = [0] * len(teams)
    ciphers = [""] * len(teams)
    for c in competitions:
        row = [c.get("name", "")]
        points = c.get("points") or []
        letters = c.get("letters") or []
        for i in range(len(teams)):
            p = points[i] if i < len(points) else None
            l = letters[i] if i < len(letters) else ""
            row += ["" if p is None else p, l]
            totals[i] += p or 0
            ciphers[i] += l or ""
        w.writerow(row)
    suma = ["Suma"]
    for i in range(len(teams)):
        suma += [totals[i], ciphers[i]]
    w.writerow(suma)
    return ("﻿" + out.getvalue()).encode("utf-8")


class Handler(http.server.SimpleHTTPRequestHandler):
    def _api(self):
        return self.path.split("?", 1)[0] == "/api/wyniki"

    def _send(self, code, body=b"", content_type="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if body:
            self.wfile.write(body)

    def do_GET(self):
        if not self._api():
            return super().do_GET()
        if not os.path.exists(JSON_PATH):
            return self._send(404, b'{"error":"brak zapisanych wynikow"}')
        with open(JSON_PATH, "rb") as f:
            self._send(200, f.read())

    def do_PUT(self):
        if not self._api():
            return self._send(405, b'{"error":"tylko /api/wyniki"}')
        length = int(self.headers.get("Content-Length") or 0)
        if length <= 0 or length > MAX_BODY:
            return self._send(400, b'{"error":"zly rozmiar"}')
        raw = self.rfile.read(length)
        try:
            state = json.loads(raw.decode("utf-8"))
            if not isinstance(state, dict) or "competitions" not in state:
                raise ValueError("brak tabeli")
        except (ValueError, UnicodeDecodeError) as e:
            return self._send(400, json.dumps({"error": str(e)}).encode())
        os.makedirs(DATA_DIR, exist_ok=True)
        write_atomic(
            JSON_PATH,
            json.dumps(state, ensure_ascii=False, indent=2).encode("utf-8"),
        )
        write_atomic(CSV_PATH, scoreboard_csv(state))
        self._send(204)

    def log_message(self, fmt, *args):
        # Bez zaśmiecania terminala żądaniami o pliki gry; zapisy wyników widać.
        if self._api() and self.command == "PUT":
            sys.stderr.write("💾 Zapisano wyniki do wyniki/wyniki.json i wyniki.csv\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--bind", default="127.0.0.1")
    args = parser.parse_args()
    if not os.path.isdir(WEB_DIR):
        sys.exit("Brak build/web — najpierw: fvm flutter build web --no-web-resources-cdn")
    handler = partial(Handler, directory=WEB_DIR)
    server = http.server.ThreadingHTTPServer((args.bind, args.port), handler)
    print(f"Serwer gry: http://localhost:{args.port}  (wyniki: {DATA_DIR})")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
