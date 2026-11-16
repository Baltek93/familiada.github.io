import 'dart:convert';

import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/host_screen.dart';
import 'package:familiada/src/participant_screen.dart';
import 'package:familiada/src/scoreboard.dart';
import 'package:familiada/src/scoreboard_store.dart';
import 'package:familiada/src/sync/game_sync.dart';
import 'package:familiada/src/sync/sync_channel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Bus {
  final channels = <_Channel>[];
}

class _Channel implements SyncChannel {
  _Channel(this.bus) {
    bus.channels.add(this);
  }
  final _Bus bus;
  void Function(String)? _onMessage;

  @override
  void send(String message) {
    for (final c in List.of(bus.channels)) {
      if (c != this) c._onMessage?.call(message);
    }
  }

  @override
  void listen(void Function(String message) onMessage) =>
      _onMessage = onMessage;

  @override
  void close() => bus.channels.remove(this);
}

GameModel _model() {
  final q = [
    QuestionModel([
      AnswerModel('Pies', 40, false, null),
      AnswerModel('Kot', 30, false, null),
    ], 'Ulubione zwierzę?', false),
  ];
  return GameModel(q, q);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tabela: suma punktów i szyfr, Familiada liczy się na żywo', () {
    final game = _model();
    game.debugPoints = 30;
    game.addManualPoints(game.teams[0]); // punkty z gry → wiersz Familiady
    final c = game.addCompetition();
    game.setCompetitionPoints(c.id, 0, 5);
    game.setCompetitionPoints(c.id, 1, 7);
    game.setCompetitionLetter('familiada', 0, 'd');
    game.setCompetitionLetter(c.id, 0, 'u');
    game.setCompetitionLetter(c.id, 1, 'x');

    expect(game.scoreTotal(0), 35);
    expect(game.scoreTotal(1), 7);
    expect(game.cipher(0), 'DU');
    expect(game.cipher(1), 'X');

    game.debugPoints = 70; // kolejne punkty w grze
    game.addManualPoints(game.teams[0]);
    expect(game.scoreTotal(0), 105);
  });

  test('po ostatnim pytaniu plansza sama pokazuje tabelę wyników', () async {
    // nextQuestion gra dźwięk — w testach nie ma wtyczki audio.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.ryanheise.just_audio.methods'),
            (call) async => <String, dynamic>{});
    final game = _model(); // jedno pytanie = od razu ostatnie
    expect(game.boardMode, BoardMode.game);
    await game.nextQuestion(game.teams[0]);
    expect(game.isFinishedFirstStage, isTrue);
    expect(game.boardMode, BoardMode.scoreboard);
  });

  test('tabela i tryb planszy synchronizują się między oknami', () {
    final bus = _Bus();
    final host = _model();
    final board = _model();
    GameSync(host, channel: _Channel(bus));
    GameSync(board, channel: _Channel(bus));

    host.renameTeam(0, 'Kosmiczne Kangury');
    final c = host.addCompetition();
    host.renameCompetition(c.id, 'Kalambury');
    host.setCompetitionPoints(c.id, 1, 3);
    host.setCompetitionLetter(c.id, 1, 'p');
    host.showOnBoard(BoardMode.scoreboard);

    expect(board.teams[0].name, 'Kosmiczne Kangury');
    expect(board.boardMode, BoardMode.scoreboard);
    expect(board.competitions.map((c) => c.name), ['Familiada', 'Kalambury']);
    expect(board.competitions[1].points[1], 3);
    expect(board.competitions[1].letters[1], 'P');
  });

  test('tabela przetrwa restart gry (zapis w przeglądarce)', () async {
    SharedPreferences.setMockInitialValues({});
    final first = _model();
    final store = await ScoreboardStore.attach(first);
    first.renameTeam(1, 'Galaktyczne Gady');
    final c = first.addCompetition();
    first.setCompetitionLetter(c.id, 1, 'a');
    first.debugPoints = 42;
    first.addManualPoints(first.teams[0]); // punkty z Familiady
    await store.flush();

    final afterRestart = _model();
    await ScoreboardStore.attach(afterRestart);
    expect(afterRestart.teams[1].name, 'Galaktyczne Gady');
    expect(afterRestart.competitions, hasLength(2));
    expect(afterRestart.cipher(1), 'A');
    // Punkty Familiady zostają, choć gra po restarcie startuje od zera.
    expect(afterRestart.teams[0].points, 0);
    expect(afterRestart.competitionPoints(afterRestart.competitions[0], 0), 42);
  });

  test('wyniki zapisują się do pliku przez serwer gry', () async {
    SharedPreferences.setMockInitialValues({});
    String? fileContent;
    final server = MockClient((request) async {
      const json = {'content-type': 'application/json'};
      if (request.method == 'PUT') {
        fileContent = request.body;
        return http.Response('', 204, headers: json);
      }
      return fileContent == null
          ? http.Response('{"error":"brak"}', 404, headers: json)
          : http.Response.bytes(utf8.encode(fileContent!), 200, headers: json);
    });
    final api = Uri.parse('http://localhost:8080/api/wyniki');

    final game = _model();
    final store = await ScoreboardStore.attach(game, client: server, api: api);
    expect(store.savesToFile, isTrue);
    game.renameTeam(0, 'Kosmiczne Kangury');
    await store.flush();
    expect(fileContent, contains('Kosmiczne Kangury'));

    // Inna przeglądarka / nowy profil (pusty localStorage) — dane z pliku.
    SharedPreferences.setMockInitialValues({});
    final fresh = _model();
    await ScoreboardStore.attach(fresh, client: server, api: api);
    expect(fresh.teams[0].name, 'Kosmiczne Kangury');
  });

  test('bez serwera gry zostaje zapis w przeglądarce', () async {
    SharedPreferences.setMockInitialValues({});
    // Serwer deweloperski Fluttera: na api/wyniki odpowiada stroną gry.
    final devServer = MockClient((_) async => http.Response(
        '<html></html>', 200,
        headers: {'content-type': 'text/html'}));
    final store = await ScoreboardStore.attach(_model(),
        client: devServer, api: Uri.parse('http://localhost:8080/api/wyniki'));
    expect(store.savesToFile, isFalse);
  });

  test('eksport CSV dla Excela', () {
    final game = _model();
    game.renameTeam(0, 'A; B');
    final c = game.addCompetition();
    game.renameCompetition(c.id, 'Kalambury');
    game.setCompetitionPoints(c.id, 0, 5);
    game.setCompetitionLetter(c.id, 1, 'x');

    final csv = game.scoreboardCsv();
    expect(csv.startsWith('\uFEFF'), isTrue); // polskie znaki w Excelu
    final lines = csv.substring(1).trim().split('\r\n');
    expect(lines.first, startsWith('Konkurencja;"A; B – punkty"'));
    expect(lines, contains('Kalambury;5;;;X'));
    expect(lines.last, 'Suma;5;;0;X');
  });

  testWidgets('w trybie tabeli klawisz 2 nie odkrywa odpowiedzi',
      (tester) async {
    final view = tester.view;
    view.physicalSize = const Size(1400, 900);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);

    final game = _model()..showOnBoard(BoardMode.scoreboard);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: game,
      child: MaterialApp(home: HostScreen()),
    ));

    expect(find.text('Dodaj konkurencję'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    expect(game.currentAnswers[1].isShown, isFalse);

    await tester.tap(find.text('Dodaj konkurencję'));
    await tester.pump();
    expect(game.competitions, hasLength(2));
  });

  testWidgets('plansza pokazuje tabelę wyników', (tester) async {
    final view = tester.view;
    view.physicalSize = const Size(1280, 800);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);

    final game = _model();
    final c = game.addCompetition();
    game.renameCompetition(c.id, 'Kalambury');
    game.showOnBoard(BoardMode.scoreboard);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: game,
      child: MaterialApp(home: ParticipantScreen(readOnly: true)),
    ));

    expect(find.text('TABELA WYNIKÓW'), findsOneWidget);
    expect(find.text('Kalambury'), findsOneWidget);
  });
}
