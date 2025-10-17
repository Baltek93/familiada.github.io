import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';

import 'game_model.dart';

class WebSocketSyncService extends ChangeNotifier {
  html.WebSocket? _webSocket;
  GameModel? _gameModel;
  bool _isConnected = false;
  bool _isLoading = false;
  int _lastTimestamp = 0;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _reconnectDelay = Duration(seconds: 2);

  // WebSocket server URL - w przyszłości można to przenieść do konfiguracji
  static const String _serverUrl = 'ws://localhost:8091';

  void initialize(GameModel gameModel) {
    _gameModel = gameModel;
    if (kDebugMode) {
      print('WebSocketSyncService initialized at ${DateTime.now()}');
    }
    _connectWebSocket();
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _webSocket?.close();
    super.dispose();
  }

  void _connectWebSocket() {
    try {
      if (kDebugMode) {
        print('WebSocket: Attempting to connect to $_serverUrl');
      }

      _webSocket = html.WebSocket(_serverUrl);

      _webSocket!.onOpen.listen((event) {
        _isConnected = true;
        _reconnectAttempts = 0;
        if (kDebugMode) {
          print('WebSocket: Connected successfully');
        }
        // Poproś o aktualny stan gry
        _sendMessage({'type': 'request_state'});
      });

      _webSocket!.onMessage.listen((html.MessageEvent event) {
        _handleWebSocketMessage(event.data.toString());
      });

      _webSocket!.onClose.listen((html.CloseEvent event) {
        _isConnected = false;
        if (kDebugMode) {
          print(
              'WebSocket: Connection closed (code: ${event.code}, reason: ${event.reason})');
        }
        _scheduleReconnect();
      });

      _webSocket!.onError.listen((event) {
        _isConnected = false;
        if (kDebugMode) {
          print('WebSocket: Connection error: $event');
        }
        _scheduleReconnect();
      });
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket: Failed to create connection: $e');
      }
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts < _maxReconnectAttempts) {
      _reconnectAttempts++;
      if (kDebugMode) {
        print(
            'WebSocket: Scheduling reconnect attempt $_reconnectAttempts in ${_reconnectDelay.inSeconds} seconds');
      }
      _reconnectTimer = Timer(_reconnectDelay, () {
        _connectWebSocket();
      });
    } else {
      if (kDebugMode) {
        print('WebSocket: Max reconnect attempts reached. Giving up.');
      }
    }
  }

  void _handleWebSocketMessage(String message) {
    if (_gameModel == null || _isLoading) return;

    try {
      final data = json.decode(message);
      final type = data['type'];

      switch (type) {
        case 'game_state':
          _handleGameStateUpdate(data);
          break;
        case 'state_response':
          _handleStateResponse(data);
          break;
        default:
          if (kDebugMode) {
            print('WebSocket: Unknown message type: $type');
          }
      }
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket: Message parse error: $e');
      }
    }
  }

  void _handleGameStateUpdate(Map<String, dynamic> data) {
    final timestamp = data['timestamp'] ?? 0;

    if (kDebugMode) {
      print(
          'WebSocket: Received game state update (timestamp: $timestamp, local: $_lastTimestamp)');
    }

    // Sprawdź czy stan jest nowszy niż nasz
    if (timestamp > _lastTimestamp) {
      if (kDebugMode) {
        print('WebSocket: Applying newer game state');
      }
      _isLoading = true;
      _loadGameStateFromData(data['gameState']);
      _lastTimestamp = timestamp;
      _isLoading = false;
    }
  }

  void _handleStateResponse(Map<String, dynamic> data) {
    if (data['gameState'] != null) {
      final timestamp = data['timestamp'] ?? 0;
      if (kDebugMode) {
        print('WebSocket: Received initial state (timestamp: $timestamp)');
      }
      _isLoading = true;
      _loadGameStateFromData(data['gameState']);
      _lastTimestamp = timestamp;
      _isLoading = false;
    } else {
      if (kDebugMode) {
        print('WebSocket: No initial state available on server');
      }
    }
  }

  Future<void> saveGameState() async {
    if (_gameModel == null || _isLoading || !_isConnected) return;

    try {
      final gameState = _serializeGameState(_gameModel!);
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final message = {
        'type': 'game_state',
        'timestamp': timestamp,
        'gameState': gameState,
      };

      _sendMessage(message);
      _lastTimestamp = timestamp;

      if (kDebugMode) {
        print('WebSocket: Game state sent (timestamp: $timestamp)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket: Save error: $e');
      }
    }
  }

  void _sendMessage(Map<String, dynamic> message) {
    if (_webSocket != null && _isConnected) {
      try {
        _webSocket!.send(json.encode(message));
      } catch (e) {
        if (kDebugMode) {
          print('WebSocket: Send error: $e');
        }
      }
    } else {
      if (kDebugMode) {
        print('WebSocket: Cannot send message - not connected');
      }
    }
  }

  void _loadGameStateFromData(Map<String, dynamic> state) {
    if (_gameModel == null || _isLoading) return;

    try {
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
        print('WebSocket: Parse error: $e');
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

  bool get isConnected => _isConnected;
}
