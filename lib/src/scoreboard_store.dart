import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'game_model.dart';

/// Zapis tabeli wyników i nazw drużyn — żeby przetrwały cały wieczór
/// i każde kolejne uruchomienie gry.
///
/// Dwie kopie:
/// - **plik** `wyniki/wyniki.json` (+ `wyniki.csv`) przez serwer gry
///   (`tools/familiada_server.py`, uruchamiany przez `Familiada.command`) —
///   niezależny od przeglądarki i jej profilu,
/// - **przeglądarka** (localStorage) — gdy gra działa bez tego serwera.
///
/// Przy starcie wygrywa nowsza kopia (pole `savedAt`).
class ScoreboardStore {
  ScoreboardStore._(this._model, this._prefs, this._client, this._api);

  static const _key = 'familiada_scoreboard';
  static const _saveDelay = Duration(milliseconds: 400);
  static const _timeout = Duration(seconds: 2);

  /// Ostatnio podpięty zapis (do pokazania statusu w edytorze tabeli).
  static ScoreboardStore? current;

  final GameModel _model;
  final SharedPreferences _prefs;
  final http.Client _client;
  final Uri? _api;

  /// Czy serwer gry obsługuje zapis do pliku.
  bool _fileBackend = false;
  String _last = '';
  Timer? _pendingSave;

  /// Wczytuje zapisaną tabelę do [model] i zapisuje każdą jej zmianę.
  /// Wywołać przed podpięciem synchronizacji okien.
  static Future<ScoreboardStore> attach(
    GameModel model, {
    http.Client? client,
    Uri? api,
  }) async {
    final store = ScoreboardStore._(
      model,
      await SharedPreferences.getInstance(),
      client ?? http.Client(),
      api ?? _defaultApi(),
    );
    await store._load();
    store._last = store._snapshot();
    model.addListener(store._onChange);
    return current = store;
  }

  /// `api/wyniki` względem adresu gry (tylko gdy gra działa z serwera HTTP).
  static Uri? _defaultApi() {
    final base = Uri.base;
    if (base.scheme != 'http' && base.scheme != 'https') return null;
    return base.removeFragment().resolve('api/wyniki');
  }

  /// Czy wyniki zapisują się do pliku na dysku.
  bool get savesToFile => _fileBackend;

  Future<void> _load() async {
    final local = _decode(_prefs.getString(_key));
    final remote = await _loadFromFile();
    final newest = _newer(local, remote);
    if (newest == null) return;
    try {
      _model.applyScoreboardJson(newest);
    } catch (e) {
      debugPrint('ScoreboardStore: nie udało się wczytać tabeli: $e');
    }
  }

  Future<Map<String, dynamic>?> _loadFromFile() async {
    final api = _api;
    if (api == null) return null;
    try {
      final response = await _client.get(api).timeout(_timeout);
      // Tylko nasz serwer odpowiada JSON-em — serwer deweloperski Fluttera
      // zwróciłby stronę gry albo 404 bez JSON-a.
      final isOurServer =
          response.headers['content-type']?.contains('application/json') ??
              false;
      if (!isOurServer) return null;
      _fileBackend = true;
      if (response.statusCode != 200) return null; // jeszcze nic nie zapisano
      return _decode(utf8.decode(response.bodyBytes));
    } catch (e) {
      debugPrint('ScoreboardStore: brak zapisu do pliku ($e)');
      return null;
    }
  }

  void _onChange() {
    final now = _snapshot();
    if (now == _last) return;
    _last = now;
    _pendingSave?.cancel();
    _pendingSave = Timer(_saveDelay, _save);
  }

  Future<void> _save() async {
    final data = jsonEncode({
      ..._model.scoreboardToJson(),
      'savedAt': DateTime.now().millisecondsSinceEpoch,
    });
    await _prefs.setString(_key, data);
    final api = _api;
    if (!_fileBackend || api == null) return;
    try {
      final response = await _client
          .put(api,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
              body: data)
          .timeout(_timeout);
      if (response.statusCode >= 300) {
        debugPrint('ScoreboardStore: zapis do pliku: HTTP '
            '${response.statusCode}');
      }
    } catch (e) {
      debugPrint('ScoreboardStore: zapis do pliku nieudany: $e');
    }
  }

  /// Zapisuje od razu, bez czekania (np. w testach).
  @visibleForTesting
  Future<void> flush() async {
    _pendingSave?.cancel();
    await _save();
  }

  String _snapshot() => jsonEncode(_model.scoreboardToJson());

  static Map<String, dynamic>? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      return json is Map<String, dynamic> ? json : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _newer(
      Map<String, dynamic>? a, Map<String, dynamic>? b) {
    if (a == null) return b;
    if (b == null) return a;
    final aTime = a['savedAt'] as int? ?? 0;
    final bTime = b['savedAt'] as int? ?? 0;
    return bTime > aTime ? b : a;
  }
}
