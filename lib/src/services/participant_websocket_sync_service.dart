import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../game_model.dart';

/// WebSocket service dla ekranu UCZESTNIKÓW - tylko odbiera dane
class ParticipantWebSocketSyncService extends ChangeNotifier {
  web.WebSocket? _webSocket;
  GameModel? _gameModel;
  bool _isConnected = false;
  bool _isLoading = false;
  int _lastTimestamp = 0;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _reconnectDelay = Duration(seconds: 2);

  // WebSocket server URL
  static const String _serverUrl = 'ws://localhost:8091';

  void initialize(GameModel gameModel) {
    _gameModel = gameModel;
    if (kDebugMode) {
      print('ParticipantWebSocketSyncService initialized at ${DateTime.now()}');
    }
    _connectWebSocket();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _webSocket?.close();
    super.dispose();
  }

  void _connectWebSocket() {
    try {
      if (kDebugMode) {
        print('Participant WebSocket: Attempting to connect to $_serverUrl');
      }

      _webSocket = web.WebSocket(_serverUrl);

      _webSocket!.onOpen.listen((event) {
        _isConnected = true;
        _reconnectAttempts = 0;
        if (kDebugMode) {
          print(
              'Participant WebSocket: Connected successfully - RECEIVING MODE');
        }
        // Poproś o aktualny stan gry
        _sendMessage({'type': 'request_state'});
      });

      _webSocket!.onMessage.listen((web.MessageEvent event) {
        final data = event.data;
        if (data != null) {
          _handleWebSocketMessage(data.toString());
        }
      });

      _webSocket!.onClose.listen((web.CloseEvent event) {
        _isConnected = false;
        if (kDebugMode) {
          print(
              'Participant WebSocket: Connection closed (code: ${event.code}, reason: ${event.reason})');
        }
        _scheduleReconnect();
      });

      _webSocket!.onError.listen((event) {
        _isConnected = false;
        if (kDebugMode) {
          print('Participant WebSocket: Connection error: $event');
        }
        _scheduleReconnect();
      });
    } catch (e) {
      if (kDebugMode) {
        print('Participant WebSocket: Failed to create connection: $e');
      }
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts < _maxReconnectAttempts) {
      _reconnectAttempts++;
      if (kDebugMode) {
        print(
            'Participant WebSocket: Scheduling reconnect attempt $_reconnectAttempts in ${_reconnectDelay.inSeconds} seconds');
      }
      _reconnectTimer = Timer(_reconnectDelay, () {
        _connectWebSocket();
      });
    } else {
      if (kDebugMode) {
        print(
            'Participant WebSocket: Max reconnect attempts reached. Giving up.');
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
            print('Participant WebSocket: Unknown message type: $type');
          }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Participant WebSocket: Message parse error: $e');
      }
    }
  }

  void _handleGameStateUpdate(Map<String, dynamic> data) {
    final timestamp = data['timestamp'] ?? 0;

    if (kDebugMode) {
      print(
          'Participant WebSocket: Received game state update (timestamp: $timestamp, local: $_lastTimestamp)');
    }

    // Sprawdź czy stan jest nowszy niż nasz
    if (timestamp > _lastTimestamp) {
      if (kDebugMode) {
        print('Participant WebSocket: Applying newer game state');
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
        print(
            'Participant WebSocket: Received initial state (timestamp: $timestamp)');
      }
      _isLoading = true;
      _loadGameStateFromData(data['gameState']);
      _lastTimestamp = timestamp;
      _isLoading = false;
    } else {
      if (kDebugMode) {
        print('Participant WebSocket: No initial state available on server');
      }
    }
  }

  /// TYLKO ODBIERANIE - uczestnicy nie wysyłają stanu gry
  Future<void> saveGameState() async {
    // UCZESTNICY NIE WYSYŁAJĄ DANYCH
    if (kDebugMode) {
      print('Participant WebSocket: Ignoring save request (receive-only mode)');
    }
  }

  void _sendMessage(Map<String, dynamic> message) {
    if (_webSocket != null && _isConnected) {
      try {
        _webSocket!.send(json.encode(message).toJS);
      } catch (e) {
        if (kDebugMode) {
          print('Participant WebSocket: Send error: $e');
        }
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

      if (kDebugMode) {
        print('Participant WebSocket: Game state updated successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Participant WebSocket: Parse error: $e');
      }
    }
  }

  bool get isConnected => _isConnected;
}
