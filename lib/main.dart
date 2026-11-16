import 'dart:convert';

import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/home_screen.dart';
import 'package:familiada/src/host_screen.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:familiada/src/scoreboard_store.dart';
import 'package:familiada/src/sync/game_sync.dart';
import 'package:familiada/src/theme/app_theme.dart';
import 'package:familiada/src/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final questions = await readJson();
  final gameModel = GameModel(questions.first, questions.last);
  // Tabela wyników przetrwa cały wieczór (zapis w przeglądarce).
  await ScoreboardStore.attach(gameModel);
  // Synchronizacja stanu gry między oknami przeglądarki (BroadcastChannel).
  GameSync(gameModel);
  final themeController = await ThemeController.load();
  runApp(MyApp(gameModel: gameModel, themeController: themeController));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.gameModel,
    required this.themeController,
  });

  final GameModel gameModel;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: gameModel),
        ChangeNotifierProvider.value(value: themeController),
      ],
      child: Consumer<ThemeController>(
        builder: (context, themes, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SalsoFamiliada',
          theme: buildAppTheme(themes.theme),
          // Na webie trasę wybiera adres: /#/host (prowadzący), /#/board (plansza).
          routes: {
            '/': (context) => HomeScreen(),
            '/host': (context) => HostScreen(),
            '/board': (context) => ParticipantScreen(readOnly: true),
          },
        ),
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
