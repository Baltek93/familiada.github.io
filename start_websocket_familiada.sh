#!/bin/bash

# Familiada WebSocket Setup Script
# Ten skrypt uruchamia WebSocket server i aplikację Flutter

echo "🚀 Familiada WebSocket Setup"
echo "============================"

# Sprawdź czy Dart jest zainstalowany
if ! command -v dart &> /dev/null; then
    echo "❌ Dart nie jest zainstalowany. Zainstaluj Flutter/Dart SDK."
    exit 1
fi

# Sprawdź czy Flutter jest zainstalowany
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter nie jest zainstalowany. Zainstaluj Flutter SDK."
    exit 1
fi

echo "✅ Dart i Flutter znalezione"

# Funkcja do zatrzymania procesów po Ctrl+C
cleanup() {
    echo ""
    echo "🛑 Zatrzymywanie serwerów..."
    pkill -f "dart.*websocket_server.dart" 2>/dev/null
    pkill -f "flutter.*main_unified.dart" 2>/dev/null
    echo "✅ Wszystkie procesy zatrzymane"
    exit 0
}

# Ustaw handler dla Ctrl+C
trap cleanup SIGINT

# Przejdź do katalogu projektu
cd "$(dirname "$0")"

echo "📁 Kataloג projektu: $(pwd)"

# Uruchom WebSocket server w tle
echo "🌐 Uruchamianie WebSocket server na porcie 8091..."
dart websocket_server.dart &
SERVER_PID=$!

# Poczekaj chwilę na uruchomienie serwera
sleep 2

# Sprawdź czy serwer działa
if ps -p $SERVER_PID > /dev/null; then
    echo "✅ WebSocket server uruchomiony (PID: $SERVER_PID)"
else
    echo "❌ Nie udało się uruchomić WebSocket server"
    exit 1
fi

# Uruchom aplikację Flutter
echo "📱 Uruchamianie aplikacji Flutter na porcie 8090..."
echo ""
echo "🌍 Dostępne adresy:"
echo "   • Główny: http://localhost:8090"
echo "   • Uczestnicy: http://localhost:8090/#/participants"
echo "   • Prowadzący: http://localhost:8090/#/host"
echo ""
echo "💡 Naciśnij Ctrl+C aby zatrzymać wszystkie serwery"
echo ""

flutter run -d chrome --target lib/main_unified.dart --web-port 8090

# Jeśli Flutter się zakończy, zatrzymaj wszystko
cleanup