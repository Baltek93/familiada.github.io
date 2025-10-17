import 'dart:convert';

import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/host_screen.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:familiada/src/services/host_websocket_sync_service.dart';
import 'package:familiada/src/services/participant_websocket_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(FamiliadaApp());
}

class FamiliadaApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: readJson(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return MaterialApp(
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
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Brak danych'),
              ),
            ),
          );
        }

        return MultiProvider(
          providers: [
            ChangeNotifierProvider(
                create: (context) =>
                    GameModel(snapshot.data!.first, snapshot.data!.last)),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Familiada - Gra Rodzinna',
            theme: ThemeData(
              primarySwatch: Colors.blue,
            ),
            initialRoute: '/',
            routes: {
              '/': (context) => ModeSelectionScreen(),
              '/participants': (context) => ParticipantModeScreen(),
              '/host': (context) => HostModeScreen(),
            },
          ),
        );
      },
    );
  }
}

class ModeSelectionScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Familiada - Wybór trybu'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Wybierz tryb gry',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/participants');
              },
              icon: Icon(Icons.people),
              label: Text('Ekran Uczestników'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                textStyle: TextStyle(fontSize: 18),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/host');
              },
              icon: Icon(Icons.settings),
              label: Text('Ekran Prowadzącego'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                textStyle: TextStyle(fontSize: 18),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
            ),
            SizedBox(height: 40),
            Card(
              margin: EdgeInsets.symmetric(horizontal: 32),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instrukcja:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                        '1. Otwórz tę stronę w dwóch oknach/kartach przeglądarki'),
                    Text('2. W jednym oknie wybierz "Ekran Uczestników"'),
                    Text('3. W drugim oknie wybierz "Ekran Prowadzącego"'),
                    Text('4. Ekrany będą automatycznie zsynchronizowane!'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ParticipantModeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ParticipantWebSocketSyncService()),
      ],
      child: Consumer2<GameModel, ParticipantWebSocketSyncService>(
        builder: (context, gameModel, syncService, child) {
          // Inicjalizuj synchronizację
          WidgetsBinding.instance.addPostFrameCallback((_) {
            syncService.initialize(gameModel);
            gameModel.setSyncService(syncService);
          });
          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Icon(Icons.people, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Ekran Uczestników'),
                  Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: syncService.isConnected ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      syncService.isConnected ? 'ONLINE' : 'OFFLINE',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              leading: BackButton(
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ),
            body: ParticipantScreen(),
          );
        },
      ),
    );
  }
}

class HostModeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => HostWebSocketSyncService()),
      ],
      child: Consumer2<GameModel, HostWebSocketSyncService>(
        builder: (context, gameModel, syncService, child) {
          // Inicjalizuj synchronizację
          WidgetsBinding.instance.addPostFrameCallback((_) {
            syncService.initialize(gameModel);
            gameModel.setSyncService(syncService);
          });
          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Icon(Icons.settings, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Ekran Prowadzącego'),
                  Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: syncService.isConnected ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      syncService.isConnected ? 'ONLINE' : 'OFFLINE',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              leading: BackButton(
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ),
            body: HostScreen(),
          );
        },
      ),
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
