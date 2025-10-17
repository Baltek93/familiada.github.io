import 'dart:convert';

import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:familiada/src/websocket_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(ParticipantsApp());
}

class ParticipantsApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: readJson(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Ładowanie pytań...'),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Błąd: ${snapshot.error}'),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Brak danych'),
              ),
            ),
          );
        }

        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (context) => WebSocketSyncService()),
            ChangeNotifierProvider(
                create: (context) =>
                    GameModel(snapshot.data!.first, snapshot.data!.last)),
          ],
          child: Consumer2<GameModel, WebSocketSyncService>(
            builder: (context, gameModel, syncService, child) {
              // Inicjalizuj synchronizację
              WidgetsBinding.instance.addPostFrameCallback((_) {
                syncService.initialize(gameModel);
                gameModel.setSyncService(syncService);
              });
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                title: 'Familiada - Ekran Uczestników',
                theme: ThemeData(
                  primarySwatch: Colors.blue,
                ),
                home: Scaffold(
                  appBar: AppBar(
                    title: Row(
                      children: [
                        const Icon(Icons.people, color: Colors.white),
                        const SizedBox(width: 8),
                        const Text('Ekran Uczestników'),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'SYNC',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  body: ParticipantScreen(),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

Future<List<List<QuestionModel>>> readJson() async {
  final questionData =
      await json.decode(await rootBundle.loadString('assets/questions.json'));

  final List<List<QuestionModel>> listQuestions = [];
  final questions = (questionData["questions"] as List)
      .map((e) => QuestionModel.fromJson(e))
      .toList();

  listQuestions.add(questions);
  listQuestions.add([]); // Pusta lista finałowych pytań na razie

  return listQuestions;
}
