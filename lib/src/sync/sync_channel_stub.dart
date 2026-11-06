import 'sync_channel.dart';

class _NoopSyncChannel implements SyncChannel {
  @override
  void send(String message) {}

  @override
  void listen(void Function(String message) onMessage) {}

  @override
  void close() {}
}

SyncChannel createSyncChannel(String name) => _NoopSyncChannel();

bool openBoardWindow() => false;
