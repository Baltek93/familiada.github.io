# Familiada - Synchronizowane Dwie Instancje

## 🎯 Rozwiązanie z dwoma instancjami

Problem: Nie można otworzyć dwóch prawdziwych okien w jednej instancji Flutter Web.
**Rozwiązanie: Uruchomić dwie oddzielne instancje aplikacji na różnych portach!**

## 🚀 Jak uruchomić

### Metoda 1: Oba ekrany na raz (ZALECANA)

Otwórz **dwa terminale** i uruchom następujące komendy:

#### Terminal 1 - Ekran Uczestników:
```bash
cd /Users/bartoszkoltuniak/Desktop/familiada/familiada
flutter run -t lib/main_participants.dart -d chrome --web-port=8085
```

#### Terminal 2 - Ekran Prowadzącego:
```bash
cd /Users/bartoszkoltuniak/Desktop/familiada/familiada
flutter run -t lib/main_host.dart -d chrome --web-port=8086
```

### Metoda 2: Uruchom gdy potrzebujesz

Możesz też uruchomić standardową aplikację i wybierać ekrany z menu:
```bash
flutter run -d chrome --web-port=8080
```

## 🔄 Jak działa synchronizacja

### Technologia:
- **SharedPreferences**: Stan gry zapisywany lokalnie w przeglądarce
- **Timer**: Co 500ms sprawdza czy stan się zmienił
- **Automatyczna synchronizacja**: Obie instancje automatycznie się synchronizują

### Co jest synchronizowane:
✅ **Aktualne pytanie** - numer i widoczność  
✅ **Wszystkie odpowiedzi** - które są pokazane/ukryte  
✅ **Punkty drużyn** - wyniki w czasie rzeczywistym  
✅ **Stan gry** - mnożnik, błędy, etap gry  
✅ **Nawigacja** - przejścia między pytaniami  

## 🎮 Przepływ pracy

1. **Uruchom oba terminale** - instancje startują jednocześnie
2. **Otwórz oba linki** - każdy w osobnej karcie/oknie
3. **Prowadź grę z ekranu prowadzącego** - widzisz wszystkie odpowiedzi
4. **Uczestnicy widzą zmiany na żywo** - automatyczna synchronizacja
5. **Pełna kontrola** - klawisze, przyciski, wszystko działa

## 📱 Adresy aplikacji

Po uruchomieniu będziesz mieć:
- **Ekran uczestników**: http://localhost:8085
- **Ekran prowadzącego**: http://localhost:8086
- **Główne menu**: http://localhost:8080 (standardowa aplikacja)

## ⚡ Zalety tego rozwiązania

✅ **Prawdziwe oddzielne okna** - nie tylko karty w przeglądarce  
✅ **Pełna synchronizacja** - zmiany widoczne natychmiast  
✅ **Niezależność** - każde okno można przenosić/skalować  
✅ **Stabilność** - każda instancja ma własny proces  
✅ **Łatwość użycia** - proste komendy terminala  
✅ **Offline synchronizacja** - działa bez internetu  

## 🔧 Rozwiązywanie problemów

### Problem: "Port już używany"
```bash
# Zabij proces na porcie
lsof -ti:8085 | xargs kill -9
lsof -ti:8086 | xargs kill -9
```

### Problem: Brak synchronizacji
- Sprawdź czy oba ekrany mają zielony wskaźnik "SYNC" w pasku
- Odśwież strony (F5)
- Sprawdź czy SharedPreferences są włączone w przeglądarce

### Problem: Błędy kompilacji
```bash
flutter clean
flutter pub get
flutter run -t lib/main_participants.dart -d chrome --web-port=8085
```

## 🎊 Wynik

Teraz masz profesjonalny system do prowadzenia Familiady z dwoma zsynchronizowanymi ekranami działającymi w oddzielnych oknach przeglądarki! 

Prowadzący może kontrolować grę, a uczestnicy widzą zmiany na żywo bez żadnych opóźnień.