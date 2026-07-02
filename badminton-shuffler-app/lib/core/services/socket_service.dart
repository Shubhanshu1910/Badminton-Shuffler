import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../app/constants/api_constants.dart';

class SocketService {
  SocketService._();

  static final SocketService instance = SocketService._();

  late io.Socket socket;
  bool _connected = false;

  void connect() {
    if (_connected) return;

    socket = io.io(
      ApiConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    socket.connect();
    _connected = true;
  }

  void disconnect() {
    if (_connected) {
      socket.disconnect();
      _connected = false;
    }
  }

  void joinSession(String sessionId, String userName) {
    socket.emit('join-session', {
      'sessionId': sessionId,
      'userName': userName,
    });
  }

  void leaveSession(String sessionId) {
    socket.emit('leave-session', {'sessionId': sessionId});
  }

  void on(String event, void Function(dynamic) callback) {
    socket.on(event, callback);
  }

  void off(String event, [void Function(dynamic)? callback]) {
    if (callback != null) {
      socket.off(event, callback);
    } else {
      socket.off(event);
    }
  }

  void onRoundGenerated(void Function(dynamic) callback) =>
      on('round-generated', callback);

  void onScoreUpdated(void Function(dynamic) callback) =>
      on('score-updated', callback);

  void onNextRound(void Function(dynamic) callback) =>
      on('next-round', callback);

  void onSessionStarted(void Function(dynamic) callback) =>
      on('session-started', callback);

  void onSessionEnded(void Function(dynamic) callback) =>
      on('session-ended', callback);

  void onMatchFinished(void Function(dynamic) callback) =>
      on('match-finished', callback);

  void onCourtRematch(void Function(dynamic) callback) =>
      on('court-rematch', callback);
}
