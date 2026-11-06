import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../game_model.dart';
import 'sync_channel.dart';

/// Synchronizuje [GameModel] między oknami.
///
/// Każda lokalna zmiana (notifyListeners) wysyła pełny stan gry z numerem
/// rewizji. Okno przyjmuje stan tylko wtedy, gdy jego rewizja jest nowsza od
/// własnej. Nowe okno po starcie wysyła "hello", a pozostałe odpowiadają
/// aktualnym stanem — dzięki temu odświeżenie okna nie gubi gry.
///
/// Zastosowanie zdalnego stanu nie odtwarza dźwięków — grają tylko w oknie,
/// w którym wykonano akcję.
class GameSync {
  GameSync(this._model, {SyncChannel? channel})
      : _channel = channel ?? createSyncChannel(channelName) {
    _channel.listen(_onMessage);
    _model.addListener(_onLocalChange);
    _send({'type': 'hello'});
  }

  static const channelName = 'familiada-game';

  final GameModel _model;
  final SyncChannel _channel;
  final String _id =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';
  int _revision = 0;
  bool _applyingRemote = false;

  void _onLocalChange() {
    if (_applyingRemote) return;
    _revision++;
    _sendState();
  }

  void _sendState() => _send({
        'type': 'state',
        'rev': _revision,
        'state': _model.toSyncJson(),
      });

  void _send(Map<String, dynamic> message) =>
      _channel.send(jsonEncode({...message, 'from': _id}));

  void _onMessage(String raw) {
    try {
      final message = jsonDecode(raw) as Map<String, dynamic>;
      if (message['from'] == _id) return;

      switch (message['type']) {
        case 'hello':
          if (_revision > 0) _sendState();
        case 'state':
          final rev = message['rev'] as int;
          if (rev <= _revision) return;
          _revision = rev;
          _applyingRemote = true;
          try {
            _model.applySyncJson(message['state'] as Map<String, dynamic>);
          } finally {
            _applyingRemote = false;
          }
      }
    } catch (e) {
      debugPrint('GameSync: nie udało się przetworzyć wiadomości: $e');
    }
  }

  void dispose() {
    _model.removeListener(_onLocalChange);
    _channel.close();
  }
}
