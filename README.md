# Familiada

Gra Familiada we Flutterze (web). Prowadzący steruje grą w jednym oknie, a plansza wyświetla się w drugim oknie na projektorze. Okna synchronizują się same — **bez internetu i bez serwera** (BroadcastChannel w przeglądarce).

## Wymagania (jednorazowo)

- [FVM](https://fvm.app) — `brew install fvm` (wersja Fluttera jest przypięta w `.fvmrc`)
- Google Chrome
- Internet tylko przy pierwszej instalacji:

```bash
fvm install          # pobiera wersję Fluttera z .fvmrc
fvm flutter pub get  # pobiera paczki
```

## Start jednym kliknięciem (najprościej)

Kliknij dwukrotnie **`Familiada.command`** w Finderze (albo `./Familiada.command` w terminalu). Skrypt:

1. buduje grę, jeśli to pierwszy raz albo zmieniły się kod/pytania (wtedy potrzebny jest Flutter przez FVM),
2. uruchamia lokalny serwer (bez internetu),
3. otwiera dwa okna Chrome: **planszę** (bez paska adresu — przeciągnij na projektor, `Ctrl+Cmd+F`) i **ekran prowadzącego**.

Zamknięcie okna terminala zatrzymuje grę.

**Z VS Code:** zakładka *Run and Debug* → wybierz **„Familiada — 2 ekrany (release)”** → F5. Uruchamia ten sam skrypt w terminalu VS Code (zatrzymanie: Ctrl+C w terminalu).

## Szybki start (do testów)

```bash
fvm flutter run -d chrome --release --web-port=8080
```

Otworzy się Chrome z menu gry.

> Używaj `--release`. W trybie debug (bez tej flagi) debugger Fluttera obsługuje tylko jedno okno — po otwarciu planszy w drugim oknie zgłasza błędy zerwanego połączenia (`WebSocketConnectionClosed`). Dalej jak w sekcji [Gra na dwóch oknach](#gra-na-dwóch-oknach).

## Na imprezę: laptop + projektor, bez internetu

Zbuduj grę wcześniej (gdy jeszcze masz internet):

```bash
fvm flutter build web --no-web-resources-cdn
```

`--no-web-resources-cdn` pakuje silnik renderujący razem z grą, żeby nie był pobierany z internetu.

Na miejscu uruchom lokalny serwer:

```bash
python3 -m http.server 8080 --directory build/web
```

i otwórz w Chrome: <http://localhost:8080>

> Przetestuj to wcześniej z **wyłączonym Wi-Fi**, żeby mieć pewność, że wszystko działa offline.

## Gra na dwóch oknach

1. W menu kliknij **„Uruchom grę (oba ekrany)”**.
2. Otworzy się nowe okno z planszą — przeciągnij je na projektor i włącz pełny ekran (`Ctrl+Cmd+F` na Macu).
3. W pierwszym oknie zostaje **ekran prowadzącego** — z niego prowadzisz grę.
4. Kliknij raz w okno planszy, żeby przeglądarka pozwoliła odtwarzać dźwięki.

Oba ekrany można też otworzyć ręcznie (ważne: **ten sam adres i port**):

| Ekran | Adres |
|---|---|
| Menu | <http://localhost:8080> |
| Prowadzący | <http://localhost:8080/#/host> |
| Plansza (projektor) | <http://localhost:8080/#/board> |

Odświeżenie któregoś okna (F5) nie kasuje gry — okno pobiera aktualny stan od drugiego.

### Sterowanie (okno prowadzącego)

Całą grę prowadzisz z okna prowadzącego — plansza tylko wyświetla, nie ma na niej przycisków.

- **Pytanie** — kliknij kartę pytania, żeby pokazać je na planszy.
- **Odpowiedzi** — kliknij odpowiedź na liście, żeby ją odkryć (z dźwiękiem). Obok widać sumę punktów.
- **Panel drużyny** (po jednym dla każdej):
  - **Błąd** — w pojedynku (zanim padnie pierwsza odpowiedź) daje duży X, potem małe X (maks. 3),
  - **+N pkt z pytania** — dodaje sumę odkrytych odpowiedzi × mnożnik.
- **Mnożnik** — `−` / `+`; zeruje się do x1 po dodaniu punktów.
- **Następne pytanie** — jeśli zostały nieodkryte odpowiedzi, gra zapyta o potwierdzenie. Na ostatnim pytaniu przycisk przechodzi do podsumowania.
- **Ręczna korekta punktów** — ustaw liczbę (±1 / ±10) i dodaj wybranej drużynie (bez mnożnika), np. gdy coś poszło nie tak.

| Klawisz | Akcja |
|---|---|
| Spacja | pokaż pytanie |
| 1–6 | odkryj odpowiedź |
| N | następne pytanie |
| R | reset pytań (z potwierdzeniem) |

Tryb jednego okna („Tylko ekran uczestników” w menu) działa jak dawniej — z przyciskami na planszy.

## Pytania

Pytania są w `assets/questions.json`. W menu są też ekrany „Dodaj nowe pytanie” i „Przeglądaj pytania”.

## Rozwiązywanie problemów

- **Okna się nie synchronizują** — oba muszą być otwarte w tej samej przeglądarce, pod tym samym adresem i portem (np. oba `localhost:8080`).
- **Nie otwiera się okno planszy** — przeglądarka zablokowała popup; zezwól na wyskakujące okna dla `localhost` albo otwórz `/#/board` ręcznie.
- **Port zajęty** — `lsof -ti:8080 | xargs kill -9` albo użyj innego portu.
- **Błędy po zmianie wersji** — `fvm flutter clean && fvm flutter pub get`.

## Dla deweloperów

```bash
fvm flutter analyze   # analiza kodu
fvm flutter test      # testy
```

Synchronizacja okien: `lib/src/sync/` (`GameSync` + `SyncChannel`).
