import 'dart:convert';

class QRService {
  static String createConnection({
    required String address,
    int port = 4040,
    required String deviceName,
  }) {
    if (!isValidAddress(address)) {
      throw ArgumentError.value(address, 'address', 'Invalid IP address');
    }
    if (port < 1 || port > 65535) {
      throw ArgumentError.value(port, 'port', 'Invalid port');
    }
    return jsonEncode({
      'service': 'kodo-drop',
      'protocol': 1,
      'address': address,
      'port': port,
      'name': deviceName,
    });
  }

  static Map<String, dynamic> parse(String value) {
    final data = jsonDecode(value);

    if (data is! Map<String, dynamic> ||
        data['service'] != 'kodo-drop' ||
        data['address'] is! String ||
        data['port'] is! num) {
      throw const FormatException('Invalid Kodo Drop QR code');
    }

    final port = (data['port'] as num).toInt();
    if (!isValidAddress(data['address'] as String) ||
        port < 1 ||
        port > 65535) {
      throw const FormatException('Invalid Kodo Drop connection data');
    }

    return data;
  }

  static bool isValidAddress(String value) {
    final parts = value.split('.');
    if (parts.length != 4) return false;
    return parts.every((part) {
      if (part.isEmpty || !RegExp(r'^\d+$').hasMatch(part)) return false;
      final number = int.parse(part);
      return number >= 0 && number <= 255;
    });
  }
}
