import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'sync_channel.dart';

class _BroadcastSyncChannel implements SyncChannel {
  _BroadcastSyncChannel(String name) : _channel = web.BroadcastChannel(name);

  final web.BroadcastChannel _channel;

  @override
  void send(String message) => _channel.postMessage(message.toJS);

  @override
  void listen(void Function(String message) onMessage) {
    _channel.onmessage = ((web.MessageEvent event) {
      final data = event.data.dartify();
      if (data is String) onMessage(data);
    }).toJS;
  }

  @override
  void close() => _channel.close();
}

SyncChannel createSyncChannel(String name) => _BroadcastSyncChannel(name);

/// Otwiera okno planszy albo wysuwa już otwarte. Zwraca false, gdy
/// przeglądarka zablokowała okno (popup blocker).
///
/// Już otwartego okna nie nawigujemy ponownie: Flutter potraktowałby
/// nawigację na ten sam adres jak przycisk „wstecz” i zamknął planszę
/// (w oknie na projektorze zostałoby menu).
bool openBoardWindow() {
  // Pusty adres: istniejące okno o tej nazwie zostaje bez zmian,
  // nowe otwiera się jako about:blank.
  final board = web.window.open('', 'familiada_board', 'popup');
  if (board == null) return false;

  var isNew = true;
  try {
    isNew = board.location.href == 'about:blank';
  } catch (_) {
    // Brak dostępu do adresu — traktujemy jak nowe okno.
  }
  if (isNew) {
    final here = web.window.location;
    board.location.href = '${here.origin}${here.pathname}#/board';
  }
  board.focus();
  return true;
}
