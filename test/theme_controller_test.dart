import 'package:familiada/src/sync/sync_channel.dart';
import 'package:familiada/src/theme/app_theme.dart';
import 'package:familiada/src/theme/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dwa kanały połączone ze sobą (jak dwa okna przeglądarki).
class _LinkedChannel implements SyncChannel {
  _LinkedChannel? peer;
  void Function(String)? _onMessage;

  @override
  void send(String message) => peer?._onMessage?.call(message);

  @override
  void listen(void Function(String message) onMessage) =>
      _onMessage = onMessage;

  @override
  void close() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('domyślny motyw to kosmiczny', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load(channel: _LinkedChannel());
    expect(controller.theme, AppThemeId.cosmic);
  });

  test('wybór jest zapamiętany i trafia do drugiego okna', () async {
    SharedPreferences.setMockInitialValues({});
    final a = _LinkedChannel();
    final b = _LinkedChannel();
    a.peer = b;
    b.peer = a;
    final menu = await ThemeController.load(channel: a);
    final board = await ThemeController.load(channel: b);

    menu.toggle();

    expect(menu.theme, AppThemeId.classic);
    expect(board.theme, AppThemeId.classic);
    final reloaded = await ThemeController.load(channel: _LinkedChannel());
    expect(reloaded.theme, AppThemeId.classic);
  });

  test('oba motywy mają paletę i ikony', () {
    for (final id in AppThemeId.values) {
      final theme = buildAppTheme(id);
      expect(theme.extension<FamiliadaPalette>(), isNotNull);
      expect(theme.extension<FamiliadaIcons>(), isNotNull);
    }
  });
}
