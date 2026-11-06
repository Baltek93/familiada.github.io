#!/bin/bash
# Familiada — start jednym kliknięciem (dwuklik w Finderze).
# Uruchamia lokalny serwer z grą i otwiera dwa okna Chrome:
#   - ekran prowadzącego (/#/host)
#   - planszę na projektor (/#/board, okno bez paska adresu)
# Działa bez internetu. Zamknij to okno terminala (albo Ctrl+C), żeby zatrzymać grę.

cd "$(dirname "$0")" || exit 1

PORT=8080
URL="http://localhost:$PORT"
BUILD=build/web/main.dart.js

# Zbuduj grę, jeśli nie ma buildu albo kod/pytania zmieniły się od ostatniego buildu.
if [ ! -f "$BUILD" ] || [ -n "$(find lib assets pubspec.yaml -newer "$BUILD" 2>/dev/null | head -1)" ]; then
  echo "🔧 Buduję grę (pierwszy raz lub po zmianach)..."
  if ! fvm flutter build web --no-web-resources-cdn; then
    echo "❌ Build nie powiódł się."
    read -r -p "Naciśnij Enter, aby zamknąć..."
    exit 1
  fi
fi

# Zwolnij port, jeśli coś na nim zostało z poprzedniego uruchomienia.
lsof -ti:"$PORT" -sTCP:LISTEN | xargs kill 2>/dev/null

python3 -m http.server "$PORT" --bind 127.0.0.1 --directory build/web >/dev/null 2>&1 &
SERVER_PID=$!
trap 'kill $SERVER_PID 2>/dev/null' EXIT

# Poczekaj, aż serwer odpowie.
for _ in $(seq 1 50); do
  curl -sf "$URL" >/dev/null && break
  sleep 0.2
done

open -na "Google Chrome" --args --app="$URL/#/board"
sleep 1
open -na "Google Chrome" --args --new-window "$URL/#/host"

echo ""
echo "✅ Familiada działa!"
echo "   Prowadzący: $URL/#/host"
echo "   Plansza:    $URL/#/board  → przeciągnij na projektor, pełny ekran: Ctrl+Cmd+F"
echo ""
echo "Kliknij raz w okno planszy, żeby przeglądarka pozwoliła grać dźwięki."
echo "Zamknij to okno (lub Ctrl+C), aby zatrzymać grę."

wait $SERVER_PID
