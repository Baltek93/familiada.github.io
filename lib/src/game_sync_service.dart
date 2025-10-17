import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_model.dart';

class GameSyncService extends ChangeNotifier {
  static const String _gameStateKey = 'familiada_game_state';
  Timer? _syncTimer;
  GameModel? _gameModel;
  bool _isLoading = false;
  int _lastTimestamp = 0;

  void initialize(GameModel gameModel) {
    _gameModel = gameModel;
    if (kDebugMode) {
      print('GameSyncService initialized at ${DateTime.now()}');
    }
    _loadGameState();
    _startSyncTimer();
  }

  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void _startSyncTimer() {
    if (kDebugMode) {
      print('Starting sync timer at ${DateTime.now()}');
    }
    // Sprawdzaj rzadziej - co 2 sekundy
    _syncTimer = Timer.periodic(Duration(seconds: 2), (timer) {
      _checkForUpdates();
    });
  }

  Future<void> _checkForUpdates() async {
    if (_gameModel == null || _isLoading) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedState = prefs.getString(_gameStateKey);

      if (kDebugMode) {
        print('Checking for updates at ${DateTime.now()}');
        print('Saved state exists: ${savedState != null}');
      }

      if (savedState != null) {
        final stateData = json.decode(savedState);
        final timestamp = stateData['timestamp'] ?? 0;

        if (kDebugMode) {
          print(
              'Remote timestamp: $timestamp, Local timestamp: $_lastTimestamp');
        }

        // Sprawdź czy stan jest nowszy niż nasz
        if (timestamp > _lastTimestamp) {
          _isLoading = true;
          _loadGameStateFromJson(savedState);
          _lastTimestamp = timestamp;
          _isLoading = false;
          if (kDebugMode) {
            print(
                'Game state loaded: ${DateTime.now()} (timestamp: $timestamp)');
          }
        }
      }
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Check error: $e');
      }
    }
  }

  Future<void> saveGameState() async {
    if (_gameModel == null || _isLoading) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final gameState = _serializeGameState(_gameModel!);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      gameState['timestamp'] = timestamp;

      final newStateJson = json.encode(gameState);
      await prefs.setString(_gameStateKey, newStateJson);
      _lastTimestamp = timestamp;

      if (kDebugMode) {
        print(
            'Game state manually saved: ${DateTime.now()} (timestamp: $timestamp)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Save error: $e');
      }
    }
  }

  Future<void> _loadGameState() async {
    if (_isLoading) return;

    try {
      _isLoading = true;
      final prefs = await SharedPreferences.getInstance();
      final savedState = prefs.getString(_gameStateKey);
      if (savedState != null) {
        final stateData = json.decode(savedState);
        _lastTimestamp = stateData['timestamp'] ?? 0;
        _loadGameStateFromJson(savedState);
      }
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Load error: $e');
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
        print('Parse error: $e');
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_gameStateKey);
      _lastTimestamp = 0;
    } catch (e) {
      if (kDebugMode) {
        print('Clear error: $e');
      }
    }
  }
}
