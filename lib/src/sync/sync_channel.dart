import 'sync_channel_stub.dart'
    if (dart.library.js_interop) 'sync_channel_web.dart' as impl;

/// Kanał wiadomości tekstowych między oknami/instancjami aplikacji.
///
/// Na webie to BroadcastChannel — działa między oknami tej samej strony
/// (ten sam adres i port) bez serwera i bez internetu. Na pozostałych
/// platformach kanał nic nie robi.
abstract class SyncChannel {
  void send(String message);
  void listen(void Function(String message) onMessage);
  void close();
}

SyncChannel createSyncChannel(String name) => impl.createSyncChannel(name);

/// Otwiera ekran uczestników (planszę) w nowym oknie przeglądarki.
/// Zwraca false, jeśli okno zostało zablokowane albo platforma tego nie wspiera.
bool openBoardWindow() => impl.openBoardWindow();
