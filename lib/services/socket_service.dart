import 'dart:io';

class SocketService {
  static Future<bool> testConnection(
    String host, {
    int port = 4040,
  }) async {
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 5),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }
}
