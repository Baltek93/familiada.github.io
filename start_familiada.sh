#!/bin/bash

# Skrypt do uruchamiania dwóch instancji Familiady
# Użycie: ./start_familiada.sh

echo "🎮 Uruchamianie Familiady - Dwa Ekrany"
echo "======================================="

# Sprawdź czy jesteśmy w odpowiednim katalogu
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Błąd: Uruchom skrypt z głównego katalogu projektu (tam gdzie jest pubspec.yaml)"
    exit 1
fi

# Sprawdź czy Flutter jest zainstalowany
if ! command -v flutter &> /dev/null; then
    echo "❌ Błąd: Flutter nie jest zainstalowany lub nie jest w PATH"
    exit 1
fi

echo "🔧 Przygotowywanie aplikacji..."
flutter pub get

echo ""
echo "🚀 Uruchamianie instancji..."
echo ""

# Terminal dla ekranu uczestników
echo "📺 Uruchamianie ekranu uczestników na porcie 8085..."
osascript -e 'tell app "Terminal" to do script "cd \"'$(pwd)'\" && flutter run -t lib/main_participants.dart -d chrome --web-port=8085"'

# Poczekaj chwilę
sleep 2

# Terminal dla ekranu prowadzącego  
echo "🎛️  Uruchamianie ekranu prowadzącego na porcie 8086..."
osascript -e 'tell app "Terminal" to do script "cd \"'$(pwd)'\" && flutter run -t lib/main_host.dart -d chrome --web-port=8086"'

echo ""
echo "✅ Oba terminale zostały uruchomione!"
echo ""
echo "📱 Adresy aplikacji:"
echo "   • Ekran uczestników: http://localhost:8085"
echo "   • Ekran prowadzącego: http://localhost:8086"
echo ""
echo "💡 Porady:"
echo "   • Poczekaj aż oba ekrany się załadują (może potrwać 1-2 minuty)"
echo "   • Sprawdź czy oba mają zielony wskaźnik 'SYNC' w pasku"
echo "   • Zmiany na jednym ekranie będą widoczne na drugim"
echo ""
echo "🛑 Aby zatrzymać: Zamknij oba okna terminala lub naciśnij Ctrl+C w każdym"