import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'add_question_screen.dart';
import 'host_screen.dart';
import 'participant_screen.dart';
import 'question_list_screen.dart';
import 'sync/sync_channel.dart';

/// Przeglądarka zablokowała okno planszy — drugie kliknięcie (nowy gest
/// użytkownika) zwykle przechodzi przez blokadę wyskakujących okien.
void _showBoardBlockedDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Przeglądarka zablokowała okno planszy'),
      content: const Text(
        'Kliknij „Otwórz planszę”. Jeśli to nie pomoże, zezwól na wyskakujące '
        'okna dla tej strony (ikona w pasku adresu) albo otwórz ręcznie '
        'ten sam adres z końcówką #/board.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Zamknij'),
        ),
        FilledButton(
          onPressed: () {
            if (openBoardWindow()) Navigator.pop(dialogContext);
          },
          child: const Text('Otwórz planszę'),
        ),
      ],
    ),
  );
}

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Image.asset(
          "assets/images/background.jpg",
          height: MediaQuery.of(context).size.height,
          width: MediaQuery.of(context).size.width,
          fit: BoxFit.cover,
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0.0,
            actions: [
              IconButton(
                icon: Icon(Icons.add_circle, color: Colors.white),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => AddQuestionScreen()),
                  );
                },
                tooltip: 'Dodaj pytanie',
              ),
            ],
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Instrukcje dla dwóch instancji
                Card(
                  color: Colors.white.withOpacity(0.9),
                  margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.deepPurple),
                            SizedBox(width: 8),
                            Text(
                              'Gra na dwóch oknach:',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                            '1. Kliknij "Uruchom grę (oba ekrany)" — plansza otworzy się w nowym oknie.'),
                        SizedBox(height: 8),
                        Text(
                            '2. Przeciągnij okno planszy na projektor i włącz pełny ekran.'),
                        SizedBox(height: 8),
                        Text(
                            '3. Prowadź grę z tego okna (ekran prowadzącego).'),
                        SizedBox(height: 8),
                        Text(
                          '✅ Okna synchronizują się same — bez internetu i bez serwera.',
                          style: TextStyle(
                            color: Colors.green[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: ElevatedButton(
                    onPressed: () {
                      // Plansza w nowym oknie (na projektor), a w tym oknie
                      // ekran prowadzącego. Okna synchronizuje GameSync.
                      final opened = openBoardWindow();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => HostScreen()),
                      );
                      if (!opened && kIsWeb) _showBoardBlockedDialog(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text('Uruchom grę (oba ekrany)'),
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => ParticipantScreen()),
                      );
                    },
                    child: Text('Tylko ekran uczestników'),
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => HostScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Tylko ekran prowadzącego'),
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => AddQuestionScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Dodaj nowe pytanie'),
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 20.0),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => QuestionListScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Przeglądaj pytania'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
