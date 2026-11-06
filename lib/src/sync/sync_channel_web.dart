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

/// Zwraca false, gdy przeglądarka zablokowała okno (popup blocker).
bool openBoardWindow() =>
    web.window.open('#/board', 'familiada_board', 'popup') != null;
