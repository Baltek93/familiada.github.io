import 'dart:async';
import 'dart:convert';
import 'dart:io';

class FamiliadaWebSocketServer {
  HttpServer? _server;
  final List<WebSocket> _clients = [];
  Map<String, dynamic>? _currentGameState;
  int _lastTimestamp = 0;

  Future<void> start({int port = 8091}) async {
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
      print('WebSocket Server started on ws://localhost:$port');
      print('Waiting for connections...');

      await for (HttpRequest request in _server!) {
        if (WebSocketTransformer.isUpgradeRequest(request)) {
          _handleWebSocketUpgrade(request);
        } else {
          request.response
            ..statusCode = HttpStatus.badRequest
            ..write('WebSocket connections only')
            ..close();
        }
      }
    } catch (e) {
      print('Server error: $e');
    }
  }

  Future<void> _handleWebSocketUpgrade(HttpRequest request) async {
    try {
      final webSocket = await WebSocketTransformer.upgrade(request);
      _clients.add(webSocket);
      print('Client connected. Total clients: ${_clients.length}');

      webSocket.listen(
        (message) => _handleMessage(webSocket, message),
        onDone: () => _handleClientDisconnect(webSocket),
        onError: (error) => _handleClientError(webSocket, error),
      );
    } catch (e) {
      print('WebSocket upgrade error: $e');
    }
  }

  void _handleMessage(WebSocket sender, dynamic message) {
    try {
      final data = json.decode(message.toString());
      final type = data['type'];

      print('Received message type: $type from client');

      switch (type) {
        case 'game_state':
          _handleGameStateUpdate(sender, data);
          break;
        case 'request_state':
          _handleStateRequest(sender);
          break;
        default:
          print('Unknown message type: $type');
      }
    } catch (e) {
      print('Message handling error: $e');
    }
  }

  void _handleGameStateUpdate(WebSocket sender, Map<String, dynamic> data) {
    final timestamp = data['timestamp'] ?? 0;

    // Sprawdź czy to nowszy stan
    if (timestamp > _lastTimestamp) {
      _currentGameState = data['gameState'];
      _lastTimestamp = timestamp;

      print('Updated game state (timestamp: $timestamp)');

      // Roześlij aktualizację do wszystkich innych klientów
      _broadcastToOthers(sender, {
        'type': 'game_state',
        'timestamp': timestamp,
        'gameState': _currentGameState,
      });
    } else {
      print(
          'Ignoring old game state (timestamp: $timestamp, current: $_lastTimestamp)');
    }
  }

  void _handleStateRequest(WebSocket sender) {
    if (_currentGameState != null) {
      print('Sending current state to client (timestamp: $_lastTimestamp)');
      _sendToClient(sender, {
        'type': 'state_response',
        'timestamp': _lastTimestamp,
        'gameState': _currentGameState,
      });
    } else {
      print('No current state available');
      _sendToClient(sender, {
        'type': 'state_response',
        'gameState': null,
      });
    }
  }

  void _broadcastToOthers(WebSocket sender, Map<String, dynamic> message) {
    final messageStr = json.encode(message);
    for (final client in _clients) {
      if (client != sender && client.readyState == WebSocket.open) {
        try {
          client.add(messageStr);
        } catch (e) {
          print('Error sending to client: $e');
        }
      }
    }
  }

  void _sendToClient(WebSocket client, Map<String, dynamic> message) {
    if (client.readyState == WebSocket.open) {
      try {
        client.add(json.encode(message));
      } catch (e) {
        print('Error sending to specific client: $e');
      }
    }
  }

  void _handleClientDisconnect(WebSocket client) {
    _clients.remove(client);
    print('Client disconnected. Total clients: ${_clients.length}');
  }

  void _handleClientError(WebSocket client, dynamic error) {
    print('Client error: $error');
    _clients.remove(client);
    print('Client removed due to error. Total clients: ${_clients.length}');
  }

  Future<void> stop() async {
    // Zamknij wszystkie połączenia klientów
    for (final client in _clients) {
      await client.close();
    }
    _clients.clear();

    // Zamknij serwer
    await _server?.close();
    print('WebSocket Server stopped');
  }
}

// Punkt wejścia dla serwera
Future<void> main() async {
  final server = FamiliadaWebSocketServer();

  // Obsługa Ctrl+C
  ProcessSignal.sigint.watch().listen((signal) async {
    print('\nShutting down server...');
    await server.stop();
    exit(0);
  });

  await server.start();
}
