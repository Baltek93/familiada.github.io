import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../game_model.dart';

/// WebSocket service dla ekranu PROWADZĄCEGO - tylko wysyła dane
class HostWebSocketSyncService extends ChangeNotifier {
  web.WebSocket? _webSocket;
  GameModel? _gameModel;
  bool _isConnected = false;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _reconnectDelay = Duration(seconds: 2);

  // WebSocket server URL
  static const String _serverUrl = 'ws://localhost:8091';

  void initialize(GameModel gameModel) {
    _gameModel = gameModel;
    if (kDebugMode) {
      print('HostWebSocketSyncService initialized at ${DateTime.now()}');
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
        print('Host WebSocket: Attempting to connect to $_serverUrl');
      }

      _webSocket = web.WebSocket(_serverUrl);

      _webSocket!.onOpen.listen((event) {
        _isConnected = true;
        _reconnectAttempts = 0;
        if (kDebugMode) {
          print('Host WebSocket: Connected successfully - SENDING MODE');
        }
      });

      _webSocket!.onMessage.listen((web.MessageEvent event) {
        // PROWADZĄCY IGNORUJE WSZYSTKIE WIADOMOŚCI - tylko wysyła
        if (kDebugMode) {
          print('Host WebSocket: Ignoring incoming message (send-only mode)');
        }
      });

      _webSocket!.onClose.listen((web.CloseEvent event) {
        _isConnected = false;
        if (kDebugMode) {
          print(
              'Host WebSocket: Connection closed (code: ${event.code}, reason: ${event.reason})');
        }
        _scheduleReconnect();
      });

      _webSocket!.onError.listen((event) {
        _isConnected = false;
        if (kDebugMode) {
          print('Host WebSocket: Connection error: $event');
        }
        _scheduleReconnect();
      });
    } catch (e) {
      if (kDebugMode) {
        print('Host WebSocket: Failed to create connection: $e');
      }
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts < _maxReconnectAttempts) {
      _reconnectAttempts++;
      if (kDebugMode) {
        print(
            'Host WebSocket: Scheduling reconnect attempt $_reconnectAttempts in ${_reconnectDelay.inSeconds} seconds');
      }
      _reconnectTimer = Timer(_reconnectDelay, () {
        _connectWebSocket();
      });
    } else {
      if (kDebugMode) {
        print('Host WebSocket: Max reconnect attempts reached. Giving up.');
      }
    }
  }

  /// TYLKO WYSYŁANIE - prowadzący wysyła stan gry
  Future<void> saveGameState() async {
    if (_gameModel == null || !_isConnected) {
      if (kDebugMode) {
        print('Host WebSocket: Cannot send - not connected or no game model');
      }
      return;
    }

    try {
      final gameState = _serializeGameState(_gameModel!);
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final message = {
        'type': 'game_state',
        'timestamp': timestamp,
        'gameState': gameState,
      };

      _sendMessage(message);

      if (kDebugMode) {
        print('Host WebSocket: Game state SENT (timestamp: $timestamp)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Host WebSocket: Send error: $e');
      }
    }
  }

  void _sendMessage(Map<String, dynamic> message) {
    if (_webSocket != null && _isConnected) {
      try {
        _webSocket!.send(json.encode(message).toJS);
      } catch (e) {
        if (kDebugMode) {
          print('Host WebSocket: Send error: $e');
        }
      }
    } else {
      if (kDebugMode) {
        print('Host WebSocket: Cannot send message - not connected');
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
