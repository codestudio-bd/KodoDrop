import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart' show getSaveLocation;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'storage_service.dart';

class _DigestCollector implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest value) {
    _value = value;
  }

  @override
  void close() {}
}

class BufferedSocketReader {
  final StreamIterator<List<int>> iterator;
  List<int> buffer = [];

  BufferedSocketReader(Socket socket)
      : iterator = StreamIterator<List<int>>(socket);

  Future<int> _nextByte() async {
    while (buffer.isEmpty) {
      if (!await iterator.moveNext()) return -1;
      buffer = iterator.current;
    }
    final value = buffer.first;
    buffer = buffer.sublist(1);
    return value;
  }

  Future<String> readLine() async {
    final bytes = <int>[];

    while (bytes.length < 16384) {
      final byte = await _nextByte();
      if (byte < 0) throw Exception('Connection closed');
      if (byte == 10) return utf8.decode(bytes);
      if (byte != 13) bytes.add(byte);
    }

    throw Exception('Header too large');
  }

  Future<void> copyExactly(
    IOSink sink,
    int size,
    void Function(int) onProgress,
    void Function(List<int> chunk)? onChunk,
  ) async {
    var total = 0;

    while (total < size) {
      while (buffer.isEmpty) {
        if (!await iterator.moveNext()) {
          throw Exception('Connection interrupted');
        }
        buffer = iterator.current;
      }

      final count = (size - total).clamp(0, buffer.length);
      final chunk = buffer.take(count).toList();
      sink.add(chunk);
      onChunk?.call(chunk);
      buffer = buffer.skip(count).toList();
      total += count;
      onProgress(total);
    }
  }
}

class TransferService {
  static final TransferService instance = TransferService._();
  TransferService._();

  ServerSocket? _server;

  final _events = StreamController<String>.broadcast();
  final _progress = StreamController<double>.broadcast();

  Stream<String> get events => _events.stream;
  Stream<double> get progress => _progress.stream;
  bool get isReceiving => _server != null;

  Future<int> startReceiver() async {
    if (_server != null) return _server!.port;

    _server = await ServerSocket.bind(
      InternetAddress.anyIPv4,
      4040,
      shared: true,
    );

    _server!.listen(_handleIncoming);
    _events.add('Receiver ready on port 4040');

    return _server!.port;
  }

  Future<void> stopReceiver() async {
    await _server?.close();
    _server = null;
    _events.add('Receiver stopped');
  }

  Future<void> _handleIncoming(Socket socket) async {
    File? output;
    IOSink? sink;

    try {
      final reader = BufferedSocketReader(socket);
      final metadata =
          jsonDecode(await reader.readLine()) as Map<String, dynamic>;

      final name = (metadata['name'] as String? ?? 'received_file')
          .split(RegExp(r'[/\\]'))
          .last;

      final size = (metadata['size'] as num).toInt();
      final expectedHash = metadata['sha256'] as String?;
      final expectedHashValid = expectedHash == null ||
          RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(expectedHash);

      if (!expectedHashValid) {
        throw Exception('Invalid file checksum');
      }

      if (size < 0 || size > 50 * 1024 * 1024 * 1024) {
        throw Exception('Invalid file size');
      }

      final sanitizedName = name.replaceAll(
        RegExp(r'[<>:"/\\|?*\x00-\x1F]'),
        '_',
      );
      final safeName =
          sanitizedName.isEmpty || sanitizedName == '.' || sanitizedName == '..'
              ? 'received_file'
              : sanitizedName;

      final temporaryDirectory = await getTemporaryDirectory();
      output = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}'
        'kodo_drop_${DateTime.now().microsecondsSinceEpoch}.part',
      );

      sink = output.openWrite();
      final outputDigest = _DigestCollector();
      final digestSink = sha256.startChunkedConversion(outputDigest);

      await reader.copyExactly(
        sink,
        size,
        (received) {
          _progress.add(size == 0 ? 1 : received / size);
        },
        (chunk) => digestSink.add(chunk),
      );

      digestSink.close();
      final receivedHash = outputDigest.value.toString();

      if (expectedHash != null &&
          receivedHash.toLowerCase() != expectedHash.toLowerCase()) {
        throw Exception('Checksum verification failed');
      }

      await sink.flush();
      await sink.close();
      sink = null;

      final saveResult = await _saveReceivedFile(output, safeName);
      final finalName = saveResult.fileName;
      await output.delete();
      output = null;

      await StorageService.add(
        name: finalName,
        size: size,
        received: true,
      );

      _events.add('Received and saved: ${saveResult.location}');
      socket.write('KODO_OK\n');
      await socket.flush();
    } catch (e) {
      await sink?.close();
      Object? cleanupError;
      if (output != null) {
        try {
          if (await output.exists()) await output.delete();
        } catch (error) {
          cleanupError = error;
        }
      }
      _events.add(
        cleanupError == null
            ? 'Receive error: $e'
            : 'Receive error: $e; temporary-file cleanup also failed: $cleanupError',
      );
    } finally {
      socket.destroy();
    }
  }

  Future<({String fileName, String location})> _saveReceivedFile(
    File temporaryFile,
    String fileName,
  ) async {
    if (Platform.isAndroid && FilePicker.supportsSaveFileFromStream) {
      final savedUri = await FilePicker.saveFileFromStream(
        fileName: fileName,
        dialogTitle: 'Save received file',
        data: _readAsUint8List(temporaryFile),
      );
      if (savedUri != null) {
        return (fileName: fileName, location: savedUri.toString());
      }
      throw const FileSystemException('Saving received file was canceled');
    } else if (Platform.isLinux || Platform.isWindows) {
      final downloadsDirectory = await getDownloadsDirectory();
      final initialDirectory =
          downloadsDirectory != null && await downloadsDirectory.exists()
              ? downloadsDirectory.path
              : null;
      final saveLocation = await getSaveLocation(
        suggestedName: fileName,
        initialDirectory: initialDirectory,
      );
      if (saveLocation != null) {
        await temporaryFile.copy(saveLocation.path);
        return (
          fileName: _basename(saveLocation.path),
          location: saveLocation.path,
        );
      }
      throw const FileSystemException('Saving received file was canceled');
    }

    final documentsDirectory = await getApplicationDocumentsDirectory();
    final savedFile = await _copyWithoutOverwriting(
      temporaryFile,
      documentsDirectory,
      fileName,
    );
    final location = Platform.isIOS
        ? '${savedFile.path} (Files app > On My iPhone > Kodo Drop)'
        : savedFile.path;
    return (fileName: savedFile.uri.pathSegments.last, location: location);
  }

  Stream<Uint8List> _readAsUint8List(File file) async* {
    await for (final chunk in file.openRead()) {
      yield Uint8List.fromList(chunk);
    }
  }

  Future<File> _copyWithoutOverwriting(
    File source,
    Directory directory,
    String fileName,
  ) async {
    var candidate = fileName;
    var counter = 1;
    while (await File(
      '${directory.path}${Platform.pathSeparator}$candidate',
    ).exists()) {
      final dot = fileName.lastIndexOf('.');
      final base = dot > 0 ? fileName.substring(0, dot) : fileName;
      final extension = dot > 0 ? fileName.substring(dot) : '';
      candidate = '${base}_$counter$extension';
      counter++;
    }
    return source.copy(
      '${directory.path}${Platform.pathSeparator}$candidate',
    );
  }

  String _basename(String path) => path.split(Platform.pathSeparator).last;

  Future<void> sendFile(String host, int port) async {
    final result = await FilePicker.pickFiles();

    if (result.isEmpty) return;

    final picked = result.single;
    if (picked.path == null) throw Exception('File path unavailable');

    final file = File(picked.path!);
    final size = await file.length();
    final digest = await sha256.bind(file.openRead()).first;

    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 15),
    );

    try {
      socket.add(utf8.encode(
        '${jsonEncode({
              'name': picked.name,
              'size': size,
              'sha256': digest.toString(),
            })}\n',
      ));

      var sent = 0;

      await for (final chunk in file.openRead()) {
        socket.add(chunk);
        sent += chunk.length;
        _progress.add(size == 0 ? 1 : sent / size);
      }

      await socket.flush();

      var acknowledged = false;
      await for (final chunk in socket) {
        if (utf8.decode(chunk).contains('KODO_OK')) {
          acknowledged = true;
          break;
        }
      }
      if (!acknowledged) {
        throw Exception('Receiver did not confirm the transfer');
      }

      await StorageService.add(
        name: picked.name,
        size: size,
        received: false,
      );

      _events.add('Sent: ${picked.name}');
    } finally {
      await socket.close();
    }
  }

  Future<String> getLocalAddress() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );

    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (!address.isLoopback) return address.address;
      }
    }

    return 'Unavailable';
  }

  Future<void> dispose() async {
    await stopReceiver();
    await _events.close();
    await _progress.close();
  }
}
