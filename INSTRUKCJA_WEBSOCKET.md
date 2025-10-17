# Instrukcja WebSocket - Kierunkowa Synchronizacja 

## System WebSocket z kierunkową synchronizacją

Aplikacja została zaktualizowana do systemu WebSocket z jednokierunkową synchronizacją:

### Architektura
- **Ekran Prowadzącego**: TYLKO WYSYŁA dane (HostWebSocketSyncService)
- **Ekran Uczestników**: TYLKO ODBIERA dane (ParticipantWebSocketSyncService)
- **WebSocket Serwer**: Zarządza komunikacją i utrzymuje stan gry

### Uruchamianie systemu

1. **Uruchom WebSocket serwer** (w osobnym terminalu):
   ```bash
   cd /Users/bartoszkoltuniak/Desktop/familiada/familiada
   dart websocket_server.dart
   ```
   Serwer zostanie uruchomiony na `ws://localhost:8091`

2. **Uruchom aplikację Flutter**:
   ```bash
   cd /Users/bartoszkoltuniak/Desktop/familiada/familiada
   flutter run -d web-server --web-port=8090 --target lib/main_unified.dart
   ```
   Aplikacja będzie dostępna na `http://localhost:8090`

### Testowanie synchronizacji

1. **Otwórz ekran prowadzącego**:
   - Przejdź do `http://localhost:8090`
   - Wybierz "Ekran Prowadzącego"
   - Status połączenia powinien pokazać "ONLINE" (zielony)

2. **Otwórz ekran uczestników** (w nowej karcie przeglądarki):
   - Przejdź do `http://localhost:8090`
   - Wybierz "Ekran Uczestników"
   - Status połączenia powinien pokazać "ONLINE" (zielony)

3. **Testuj synchronizację**:
   - Na ekranie prowadzącego: wykonuj akcje (rozpocznij grę, odkryj odpowiedzi, itp.)
   - Na ekranie uczestników: obserwuj czy zmiany są automatycznie synchronizowane

### Charakterystyki systemu

#### Ekran Prowadzącego (Host):
- **Funkcja**: Kontrola gry i wysyłanie stanu
- **Komunikacja**: Tylko wysyła dane do serwera
- **Ignoruje**: Wszystkie przychodzące wiadomości WebSocket
- **Status**: Zielony = połączony z serwerem

#### Ekran Uczestników (Participants):
- **Funkcja**: Wyświetlanie aktualnego stanu gry
- **Komunikacja**: Tylko odbiera dane z serwera
- **Blokuje**: Wszystkie próby zapisu stanu (metoda saveGameState wyłączona)
- **Status**: Zielony = połączony z serwerem

#### WebSocket Serwer:
- **Port**: 8091
- **Funkcje**: 
  - Zarządzanie połączeniami klientów
  - Rozgłaszanie zmian stanu do wszystkich klientów (oprócz nadawcy)
  - Utrzymywanie aktualnego stanu gry
  - Obsługa żądań stanu (`request_state`)

### Rozwiązywanie problemów

1. **Brak połączenia WebSocket**:
   - Sprawdź czy serwer WebSocket jest uruchomiony
   - Sprawdź konsole przeglądarki pod kątem błędów

2. **Synchronizacja nie działa**:
   - Upewnij się, że oba ekrany pokazują status "ONLINE"
   - Sprawdź logi serwera WebSocket

3. **Błędy kompilacji**:
   - Upewnij się, że wszystkie pliki serwisów są w katalogu `lib/src/services/`
   - Sprawdź czy importy są poprawne

### Struktura plików

```
lib/
├── main_unified.dart          # Główna aplikacja z wyborem trybu
└── src/
    ├── services/
    │   ├── host_websocket_sync_service.dart      # Serwis tylko do wysyłania
    │   └── participant_websocket_sync_service.dart # Serwis tylko do odbierania
    ├── host_screen.dart       # Ekran prowadzącego
    ├── participant_screen.dart # Ekran uczestników
    └── game_model.dart        # Model stanu gry

websocket_server.dart          # Serwer WebSocket
```

### Logika kierunkowa

- **Host → Server**: Wszystkie zmiany stanu są wysyłane do serwera
- **Server → Participants**: Serwer rozgłasza zmiany do wszystkich uczestników
- **Participants**: Tylko odbierają i wyświetlają, nie mogą modyfikować stanu

Ten system eliminuje konflikty synchronizacji i zapewnia, że tylko prowadzący może kontrolować stan gry.