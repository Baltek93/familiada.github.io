import 'package:flutter/material.dart';

import 'add_question_screen.dart';
import 'host_screen.dart';
import 'participant_screen.dart';
import 'question_list_screen.dart';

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
                              'Jak uruchomić dwie instancje:',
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
                          '1. Terminal 1: flutter run -t lib/main_participants.dart -d chrome --web-port=8085',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            backgroundColor: Colors.grey[200],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '2. Terminal 2: flutter run -t lib/main_host.dart -d chrome --web-port=8086',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            backgroundColor: Colors.grey[200],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '✅ Oba ekrany będą zsynchronizowane przez SharedPreferences!',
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
                      // Otwórz ekran uczestników
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => ParticipantScreen()),
                      );

                      // Po krótkiej chwili otwórz ekran prowadzącego
                      Future.delayed(Duration(milliseconds: 500), () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => HostScreen()),
                        );
                      });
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
