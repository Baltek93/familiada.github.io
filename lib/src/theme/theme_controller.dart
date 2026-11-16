import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../sync/sync_channel.dart';
import 'app_theme.dart';

/// Wybrany motyw: zapamiętany w przeglądarce i zsynchronizowany między
/// oknami (zmiana w menu od razu zmienia też planszę).
class ThemeController extends ChangeNotifier {
  ThemeController._(this._prefs, this._channel, this._theme) {
    _channel.listen(_onRemote);
  }

  static const _key = 'familiada_theme';
  static const channelName = 'familiada-theme';

  final SharedPreferences _prefs;
  final SyncChannel _channel;
  AppThemeId _theme;

  static Future<ThemeController> load({SyncChannel? channel}) async {
    final prefs = await SharedPreferences.getInstance();
    return ThemeController._(
      prefs,
      channel ?? createSyncChannel(channelName),
      _parse(prefs.getString(_key)) ?? AppThemeId.values.first,
    );
  }

  AppThemeId get theme => _theme;

  void setTheme(AppThemeId theme) {
    if (theme == _theme) return;
    _theme = theme;
    _prefs.setString(_key, theme.name);
    _channel.send(theme.name);
    notifyListeners();
  }

  /// Przełącza na następny motyw z listy.
  void toggle() => setTheme(
      AppThemeId.values[(_theme.index + 1) % AppThemeId.values.length]);

  void _onRemote(String name) {
    final theme = _parse(name);
    if (theme == null || theme == _theme) return;
    _theme = theme;
    notifyListeners();
  }

  static AppThemeId? _parse(String? name) {
    for (final theme in AppThemeId.values) {
      if (theme.name == name) return theme;
    }
    return null;
  }
}
