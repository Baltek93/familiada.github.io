import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/sync/game_sync.dart';
import 'package:familiada/src/sync/sync_channel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Symulacja BroadcastChannel: wiadomość trafia do wszystkich innych
/// uczestników (nie do nadawcy), synchronicznie.
class _FakeBus {
  final List<_FakeChannel> channels = [];
  int sent = 0;
}

class _FakeChannel implements SyncChannel {
  _FakeChannel(this.bus) {
    bus.channels.add(this);
  }

  final _FakeBus bus;
  void Function(String)? _onMessage;

  @override
  void send(String message) {
    bus.sent++;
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

List<QuestionModel> _questions() => [
      QuestionModel([
        AnswerModel('A', 30, false, null),
        AnswerModel('B', 20, false, null),
      ], 'Pytanie 1', false),
      QuestionModel([
        AnswerModel('C', 40, false, null),
      ], 'Pytanie 2', false),
    ];

GameModel _model() {
  final q = _questions();
  return GameModel(q, q);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('zmiany w jednym oknie trafiają do drugiego', () {
    final bus = _FakeBus();
    final host = _model();
    final board = _model();
    GameSync(host, channel: _FakeChannel(bus));
    GameSync(board, channel: _FakeChannel(bus));

    host.showCurrentQuestion();
    host.updateMultipler(1);
    host.debugPoints = 90;
    host.addManualPoints(host.teams[0]);

    expect(board.currentQuestion.isShownQuestion, isTrue);
    expect(board.multiplier, 2);
    expect(board.teams[0].points, 90);
  });

  test('filmik startuje i kończy się w obu oknach', () {
    final bus = _FakeBus();
    final host = _model();
    final board = _model();
    GameSync(host, channel: _FakeChannel(bus));
    GameSync(board, channel: _FakeChannel(bus));

    host.startIntroVideo();
    expect(board.introVideoPlaying, isTrue);

    // Plansza kończy filmik (dobiegł do końca) — prowadzący to widzi.
    board.stopIntroVideo();
    expect(host.introVideoPlaying, isFalse);
  });

  test('nowe okno dostaje aktualny stan po otwarciu', () {
    final bus = _FakeBus();
    final host = _model();
    GameSync(host, channel: _FakeChannel(bus));
    host.showCurrentQuestion();
    host.updateMultipler(2);

    final board = _model();
    GameSync(board, channel: _FakeChannel(bus));

    expect(board.currentQuestion.isShownQuestion, isTrue);
    expect(board.multiplier, 3);
  });

  test('odebrany stan nie jest odsyłany z powrotem (brak pętli)', () {
    final bus = _FakeBus();
    final host = _model();
    final board = _model();
    GameSync(host, channel: _FakeChannel(bus));
    GameSync(board, channel: _FakeChannel(bus));
    bus.sent = 0;

    host.updateMultipler(1);

    expect(bus.sent, 1);
  });

  test('starszy stan nie nadpisuje nowszego', () {
    final bus = _FakeBus();
    final host = _model();
    GameSync(host, channel: _FakeChannel(bus));
    host.updateMultipler(1);
    host.updateMultipler(1);
    host.updateMultipler(1); // rewizja 3, mnożnik 4

    // Odświeżone okno startuje od zera i robi własną zmianę (rewizja 1)
    // — nie może skasować stanu prowadzącego.
    final board = _model();
    GameSync(board, channel: _FakeChannel(bus));
    expect(board.multiplier, 4);

    expect(host.multiplier, 4);
  });
}
