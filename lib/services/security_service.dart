import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';

class SecurityService {
  static String sha256File(File file) {
    final bytes = file.readAsBytesSync();
    return sha256.convert(bytes).toString();
  }

  static String createToken() {
    final random =
        List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return base64Url.encode(random);
  }
}
