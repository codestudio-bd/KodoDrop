import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DiscoveryService {
  static const port = 4041;

  RawDatagramSocket? _socket;
  Timer? _timer;
  Timer? _cleanupTimer;
  final Map<String, DateTime> _seen = {};

  final _devices = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get devices => _devices.stream;

  Future<void> start() async {
    await stop();

    _socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      port,
      reuseAddress: true,
    );

    _socket!.broadcastEnabled = true;

    _socket!.listen((event) {
      if (event != RawSocketEvent.read) return;

      final datagram = _socket!.receive();
      if (datagram == null) return;

      try {
        final data = jsonDecode(utf8.decode(datagram.data));
        if (data is Map<String, dynamic> && data['service'] == 'kodo-drop') {
          final address = datagram.address.address;
          final key = '${data['deviceId'] ?? address}:$address';
          _seen[key] = DateTime.now();
          _devices.add({
            ...data,
            'address': address,
            'active': true,
          });
        }
      } catch (_) {}
    });

    _timer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => announce(),
    );
    _cleanupTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _removeStaleDevices(),
    );

    announce();
  }

  void _removeStaleDevices() {
    final staleKeys = _seen.entries
        .where((entry) =>
            DateTime.now().difference(entry.value) >
            const Duration(seconds: 15))
        .map((entry) => entry.key)
        .toList();

    for (final key in staleKeys) {
      _seen.remove(key);
      final separator = key.lastIndexOf(':');
      final address = separator >= 0 ? key.substring(separator + 1) : key;
      _devices.add({
        'address': address,
        'active': false,
      });
    }
  }

  void announce() {
    final message = utf8.encode(jsonEncode({
      'service': 'kodo-drop',
      'name': Platform.localHostname,
      'platform': Platform.operatingSystem,
      'port': 4040,
      'deviceId': Platform.localHostname,
    }));

    _socket?.send(
      message,
      InternetAddress('255.255.255.255'),
      port,
    );
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    _socket?.close();
    _socket = null;
  }

  Future<void> dispose() async {
    await stop();
    await _devices.close();
  }
}
