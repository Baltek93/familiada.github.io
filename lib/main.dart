import 'dart:convert';

import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/home_screen.dart';
import 'package:familiada/src/host_screen.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:familiada/src/sync/game_sync.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final questions = await readJson();
  final gameModel = GameModel(questions.first, questions.last);
  // Synchronizacja stanu gry między oknami przeglądarki (BroadcastChannel).
  GameSync(gameModel);
  runApp(MyApp(gameModel: gameModel));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.gameModel});

  final GameModel gameModel;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: gameModel,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SalsoFamiliada',
        theme: ThemeData(
          primarySwatch: Colors.blue,
        ),
        // Na webie trasę wybiera adres: /#/host (prowadzący), /#/board (plansza).
        routes: {
          '/': (context) => HomeScreen(),
          '/host': (context) => HostScreen(),
          '/board': (context) => ParticipantScreen(readOnly: true),
        },
      ),
    );
  }
}

Future<List<List<QuestionModel>>> readJson() async {
  final questionData =
      await json.decode(await rootBundle.loadString('assets/questions.json'));

  // final questionFinallyData =
  //     await json.decode(await rootBundle.loadString('assets/final_questions.json'));
  final List<List<QuestionModel>> listQuestions = [];
  final questions = (questionData["questions"] as List)
      .map((e) => QuestionModel.fromJson(e))
      .toList();

  // final questionsFinally = (questionFinallyData["questions"] as List)
  //     .map((e) => QuestionModel.fromJson(e))
  //     .toList();

  listQuestions.add(questions);
  // listQuestions.add(questionsFinally);

  return listQuestions;
}
