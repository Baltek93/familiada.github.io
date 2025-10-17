import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';

import 'game_model.dart';

class WebSyncService extends ChangeNotifier {
  static const String _storageKey = 'familiada_game_state_global';
  Timer? _syncTimer;
  GameModel? _gameModel;
  bool _isLoading = false;
  int _lastTimestamp = 0;
  StreamSubscription? _storageSubscription;

  void initialize(GameModel gameModel) {
    _gameModel = gameModel;
    if (kDebugMode) {
      print('WebSyncService initialized at ${DateTime.now()}');
    }

    // Wyczyść stary stan i rozpocznij z nowym timestampem
    html.window.localStorage.remove(_storageKey);

    _loadGameState();
    _startSyncTimer();
    _setupStorageListener();
  }

  void dispose() {
    _syncTimer?.cancel();
    _storageSubscription?.cancel();
    super.dispose();
  }

  void _setupStorageListener() {
    // Nasłuchiwanie zmian w localStorage z innych kart/okien
    _storageSubscription =
        html.window.onStorage.listen((html.StorageEvent event) {
      if (event.key == _storageKey && event.newValue != null) {
        if (kDebugMode) {
          print('Web: Storage event detected from another window/tab');
        }
        _handleStorageChange(event.newValue!);
      }
    });

    // Dodatkowy mechanizm przez BroadcastChannel jeśli dostępny
    try {
      if (html.window.navigator.userAgent.contains('Chrome') ||
          html.window.navigator.userAgent.contains('Firefox')) {
        _setupBroadcastChannel();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Web: BroadcastChannel not supported: $e');
      }
    }
  }

  void _setupBroadcastChannel() {
    try {
      // Wykorzystanie window.postMessage dla komunikacji między oknami
      html.window.addEventListener('message', (html.Event event) {
        final messageEvent = event as html.MessageEvent;
        if (messageEvent.data is String) {
          final data = messageEvent.data as String;
          if (data.startsWith('familiada_sync:')) {
            final syncData = data.substring('familiada_sync:'.length);
            _handleStorageChange(syncData);
          }
        }
      });

      if (kDebugMode) {
        print('Web: Message listener setup complete');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Web: Message listener setup failed: $e');
      }
    }
  }

  void _handleStorageChange(String jsonData) {
    if (_gameModel == null || _isLoading) return;

    try {
      final stateData = json.decode(jsonData);
      final timestamp = stateData['timestamp'] ?? 0;

      if (kDebugMode) {
        print(
            'Web: Received external update with timestamp: $timestamp, Local: $_lastTimestamp');
      }

      // Sprawdź czy stan jest nowszy niż nasz
      if (timestamp > _lastTimestamp) {
        _isLoading = true;
        _loadGameStateFromJson(jsonData);
        _lastTimestamp = timestamp;
        _isLoading = false;
        if (kDebugMode) {
          print(
              'Web: Game state updated from external source: ${DateTime.now()}');
        }
      }
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Web: External update parse error: $e');
      }
    }
  }

  void _startSyncTimer() {
    if (kDebugMode) {
      print('Starting web sync timer at ${DateTime.now()}');
    }
    // Sprawdzaj co 1000ms (1 sekunda) dla synchronizacji między kartami
    _syncTimer = Timer.periodic(Duration(milliseconds: 1000), (timer) {
      _checkForUpdates();
    });
  }

  Future<void> _checkForUpdates() async {
    if (_gameModel == null || _isLoading) return;

    try {
      final savedState = html.window.localStorage[_storageKey];

      if (savedState != null) {
        final stateData = json.decode(savedState);
        final timestamp = stateData['timestamp'] ?? 0;

        if (kDebugMode) {
          print(
              'Web: Remote timestamp: $timestamp, Local timestamp: $_lastTimestamp');
        }

        // Sprawdź czy stan jest nowszy niż nasz
        if (timestamp > _lastTimestamp) {
          if (kDebugMode) {
            print('Web: Found newer state! Updating...');
          }
          _isLoading = true;
          _loadGameStateFromJson(savedState);
          _lastTimestamp = timestamp;
          _isLoading = false;
          if (kDebugMode) {
            print(
                'Web: Game state loaded: ${DateTime.now()} (timestamp: $timestamp)');
          }
        } else if (kDebugMode) {
          print('Web: No new updates found');
        }
      } else if (kDebugMode) {
        print('Web: No saved state found in localStorage');
      }
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Web: Check error: $e');
      }
    }
  }

  Future<void> saveGameState() async {
    if (_gameModel == null || _isLoading) return;

    try {
      final gameState = _serializeGameState(_gameModel!);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      gameState['timestamp'] = timestamp;

      final newStateJson = json.encode(gameState);
      html.window.localStorage[_storageKey] = newStateJson;
      _lastTimestamp = timestamp;

      // Roześlij wiadomość do innych okien/kart
      _broadcastToOtherWindows(newStateJson);

      if (kDebugMode) {
        print(
            'Web: Game state manually saved: ${DateTime.now()} (timestamp: $timestamp)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Web: Save error: $e');
      }
    }
  }

  void _broadcastToOtherWindows(String stateJson) {
    try {
      // Próba wysłania przez window.postMessage do wszystkich okien
      // To działa tylko między oknamj tej samej domeny
      final message = 'familiada_sync:$stateJson';

      // Wysyłanie do parent window (jeśli istnieje)
      if (html.window.parent != html.window) {
        html.window.parent!.postMessage(message, '*');
      }

      // Wysyłanie do opener window (jeśli istnieje)
      if (html.window.opener != null) {
        html.window.opener!.postMessage(message, '*');
      }

      if (kDebugMode) {
        print('Web: Broadcast message sent to other windows');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Web: Broadcast error: $e');
      }
    }
  }

  Future<void> _loadGameState() async {
    if (_isLoading) return;

    try {
      _isLoading = true;
      final savedState = html.window.localStorage[_storageKey];
      if (savedState != null) {
        final stateData = json.decode(savedState);
        _lastTimestamp = stateData['timestamp'] ?? 0;
        _loadGameStateFromJson(savedState);
      }
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Web: Load error: $e');
      }
    }
  }

  void _loadGameStateFromJson(String jsonString) {
    if (_gameModel == null || _isLoading) return;

    try {
      final state = json.decode(jsonString);

      // Aktualizuj stan GameModel
      _gameModel!.currentQuestionIndex = state['currentQuestionIndex'] ?? 0;
      _gameModel!.isFinishedFirstStage = state['isFinishedFirstStage'] ?? false;
      _gameModel!.multiplier = state['multiplier'] ?? 1;
      _gameModel!.debugPoints = state['debugPoints'] ?? 0;
      _gameModel!.finalPoints = state['finalPoints'] ?? 0;

      // Aktualizuj drużyny
      if (state['teams'] != null) {
        final teams = state['teams'] as List;
        for (int i = 0; i < teams.length && i < _gameModel!.teams.length; i++) {
          _gameModel!.teams[i].points = teams[i]['points'] ?? 0;
          _gameModel!.teams[i].errorsForQuestion =
              teams[i]['errorsForQuestion'] ?? 0;
          _gameModel!.teams[i].errorForBattle =
              teams[i]['errorForBattle'] ?? false;
        }
      }

      // Aktualizuj pytania i odpowiedzi
      if (state['questions'] != null) {
        final questions = state['questions'] as List;
        for (int i = 0;
            i < questions.length && i < _gameModel!.questions.length;
            i++) {
          _gameModel!.questions[i].isShownQuestion =
              questions[i]['isShownQuestion'] ?? false;

          final answers = questions[i]['answers'] as List?;
          if (answers != null) {
            for (int j = 0;
                j < answers.length &&
                    j < _gameModel!.questions[i].answers.length;
                j++) {
              _gameModel!.questions[i].answers[j].isShown =
                  answers[j]['isShown'] ?? false;
            }
          }
        }
      }

      // Powiadom o zmianach bez wywoływania metody sync
      if (_gameModel!.hasListeners) {
        // Tymczasowo wyłącz syncService aby uniknąć pętli
        final tempSyncService = _gameModel!.syncService;
        _gameModel!.syncService = null;
        _gameModel!.notifyListeners();
        _gameModel!.syncService = tempSyncService;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Web: Parse error: $e');
      }
    }
  }

  Map<String, dynamic> _serializeGameState(GameModel gameModel) {
    return {
      'currentQuestionIndex': gameModel.currentQuestionIndex,
      'isFinishedFirstStage': gameModel.isFinishedFirstStage,
      'multiplier': gameModel.multiplier,
      'debugPoints': gameModel.debugPoints,
      'finalPoints': gameModel.finalPoints,
      'teams': gameModel.teams
          .map((team) => {
                'name': team.name,
                'points': team.points,
                'errorsForQuestion': team.errorsForQuestion,
                'errorForBattle': team.errorForBattle,
              })
          .toList(),
      'questions': gameModel.questions
          .map((question) => {
                'isShownQuestion': question.isShownQuestion,
                'answers': question.answers
                    .map((answer) => {
                          'isShown': answer.isShown,
                        })
                    .toList(),
              })
          .toList(),
    };
  }

  Future<void> clearGameState() async {
    try {
      html.window.localStorage.remove(_storageKey);
      _lastTimestamp = 0;
    } catch (e) {
      if (kDebugMode) {
        print('Web: Clear error: $e');
      }
    }
  }
}
