import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/host_screen.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

GameModel _model() {
  final q = [
    QuestionModel([
      AnswerModel('Pies', 40, false, null),
      AnswerModel('Kot', 30, false, null),
      AnswerModel('Chomik', 10, false, null),
    ], 'Ulubione zwierzę?', false),
    QuestionModel([AnswerModel('Tak', 50, false, null)], 'Pytanie 2', false),
  ];
  return GameModel(q, q);
}

Widget _wrap(GameModel model, Widget child) => ChangeNotifierProvider.value(
      value: model,
      child: MaterialApp(home: child),
    );

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1280, 800);
    view.devicePixelRatio = 1.0;
  });

  testWidgets('prowadzący: klik w odpowiedź odkrywa ją, błąd i punkty działają',
      (tester) async {
    final model = _model();
    await tester.pumpWidget(_wrap(model, HostScreen()));

    // Pojedynek: błąd daje duży X.
    await tester.tap(find.widgetWithText(FilledButton, 'Błąd').first);
    await tester.pump();
    expect(model.teams[0].errorForBattle, isTrue);

    await tester.tap(find.text('Kot'));
    await tester.pump();
    expect(model.currentAnswers[1].isShown, isTrue);

    await tester.tap(find.text('+30 pkt z pytania').first);
    await tester.pump();
    expect(model.teams[0].points, 30);

    // Po odkryciu odpowiedzi: zwykłe błędy, maksymalnie 3.
    for (var i = 0; i < 4; i++) {
      model.markError(model.teams[1]);
    }
    expect(model.teams[1].errorsForQuestion, 3);
  });

  testWidgets('plansza tylko do odczytu nie ma przycisków', (tester) async {
    final model = _model();
    await tester.pumpWidget(_wrap(model, ParticipantScreen(readOnly: true)));

    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);

    await tester.tap(
        find.text('Ulubione zwierzę?'.replaceAll(RegExp('.'), '.') * 2),
        warnIfMissed: false);
    await tester.pump();
    expect(model.currentQuestion.isShownQuestion, isFalse);

    model.showCurrentQuestion();
    await tester.pump();
    expect(find.text('Ulubione zwierzę?'), findsOneWidget);
  });
}
