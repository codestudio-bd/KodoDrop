import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'utils/constants.dart';
import 'services/transfer_service.dart';
import 'services/discovery_service.dart';
import 'services/qr_service.dart';
import 'screens/devices_screen.dart';
import 'screens/history_screen.dart';
import 'screens/transfer_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KodoDrop());
}

class KodoDrop extends StatelessWidget {
  const KodoDrop({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cyanColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const DropHome(),
    );
  }
}

class DropHome extends StatefulWidget {
  const DropHome({super.key});

  @override
  State<DropHome> createState() => _DropHomeState();
}

class _DropHomeState extends State<DropHome> {
  final transfer = TransferService.instance;
  final discovery = DiscoveryService();

  int tab = 0;
  int port = 4040;
  String address = 'Checking...';
  String status = 'Ready to connect';
  double progress = 0;
  bool receiving = false;
  bool discovering = false;

  StreamSubscription? eventSubscription;
  StreamSubscription? progressSubscription;
  StreamSubscription? deviceSubscription;

  final List<Map<String, dynamic>> devices = [];

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    address = await transfer.getLocalAddress();

    eventSubscription = transfer.events.listen((event) {
      if (!mounted) return;
      setState(() => status = event);
      _message(event);
    });

    progressSubscription = transfer.progress.listen((value) {
      if (!mounted) return;
      setState(() => progress = value);
    });

    deviceSubscription = discovery.devices.listen((device) {
      if (!mounted) return;

      final index = devices.indexWhere(
        (d) => d['address'] == device['address'],
      );

      setState(() {
        if (device['active'] == false) {
          if (index >= 0) devices.removeAt(index);
          return;
        }
        if (index >= 0) {
          devices[index] = device;
        } else {
          devices.add(device);
        }
      });
    });

    _startDiscovery();
  }

  Future<void> _startDiscovery() async {
    try {
      await discovery.start();
      if (mounted) setState(() => discovering = true);
    } catch (e) {
      if (mounted) _message('Discovery unavailable: $e');
    }
  }

  Future<void> _toggleReceiver() async {
    try {
      if (receiving) {
        await transfer.stopReceiver();
        setState(() => receiving = false);
      } else {
        port = await transfer.startReceiver();
        setState(() => receiving = true);
      }
    } catch (e) {
      _message('Receiver error: $e');
    }
  }

  Future<void> _send(String host, {int targetPort = 4040}) async {
    try {
      setState(() {
        tab = 2;
        progress = 0;
        status = 'Connecting to $host...';
      });

      await transfer.sendFile(host, targetPort);

      if (mounted) {
        setState(() {
          progress = 1;
          status = 'Transfer completed';
        });
      }
    } catch (e) {
      _message('Transfer failed: $e');
    }
  }

  Future<void> _scanQR() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QRScannerPage(
          onScanned: (value) {
            try {
              final data = QRService.parse(value);
              Navigator.pop(context);
              _send(
                data['address'] as String,
                targetPort: (data['port'] as num).toInt(),
              );
            } catch (e) {
              _message('Invalid QR: $e');
            }
          },
        ),
      ),
    );
  }

  void _showMyQR() {
    final data = QRService.createConnection(
      address: address,
      port: port,
      deviceName: 'Kodo Drop Device',
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('My Connection QR'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (address == 'Checking...' || address == 'Unavailable')
              const Text('Network address unavailable')
            else
              QrImageView(
                data: data,
                size: 220,
                backgroundColor: Colors.white,
              ),
            const SizedBox(height: 12),
            SelectableText('$address:$port'),
          ],
        ),
      ),
    );
  }

  Future<void> _manualConnect() async {
    final controller = TextEditingController();

    final host = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Connect to device'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          decoration: const InputDecoration(
            hintText: '192.168.1.100',
            labelText: 'Device IP address (optional port: 192.168.1.100:4040)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Connect'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (host != null && host.isNotEmpty) {
      var targetHost = host;
      var targetPort = 4040;
      if (host.contains(':')) {
        final parts = host.split(':');
        if (parts.length == 2) {
          targetHost = parts.first;
          final parsedPort = int.tryParse(parts.last);
          if (parsedPort == null || parsedPort < 1 || parsedPort > 65535) {
            _message('Invalid port');
            return;
          }
          targetPort = parsedPort;
        }
      }
      if (!QRService.isValidAddress(targetHost)) {
        _message('Invalid IP address');
        return;
      }
      await _send(targetHost, targetPort: targetPort);
    }
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _home() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Icon(
                receiving ? Icons.wifi : Icons.wifi_off,
                color: receiving ? cyanColor : Colors.orange,
                size: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receiving ? 'Receiving is ON' : 'Receiver is OFF',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$address:$port',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: receiving,
                onChanged: (_) => _toggleReceiver(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Share Anything.',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
        const Text(
          'Across your devices. Over your local network.',
          style: TextStyle(color: Colors.white54),
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            Expanded(
              child: _action(
                'Send Files',
                Icons.upload_rounded,
                cyanColor,
                _manualConnect,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _action(
                'Receive',
                Icons.download_rounded,
                violetColor,
                _toggleReceiver,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Text(
          'QUICK CONNECTION',
          style: TextStyle(
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _action(
                'Scan QR',
                Icons.qr_code_scanner,
                cyanColor,
                _scanQR,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _action(
                'My QR',
                Icons.qr_code,
                violetColor,
                _showMyQR,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'NEARBY DEVICES',
              style: TextStyle(
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            Text(
              discovering ? 'Discovery ON' : 'Discovery OFF',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (devices.isEmpty)
          const Card(
            color: panelColor,
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                child: Text(
                  'No devices discovered.\nUse manual IP or QR connection.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ),
          )
        else
          ...devices.map(
            (device) => Card(
              color: panelColor,
              child: ListTile(
                leading: const Icon(Icons.devices, color: cyanColor),
                title: Text(device['name'].toString()),
                subtitle: Text(device['address'].toString()),
                trailing: const Icon(Icons.send),
                onTap: () => _send(device['address'].toString()),
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'ANDROID • iOS • WINDOWS • LINUX',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }

  Widget _action(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: panelColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(.25)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 34),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _home(),
      DevicesScreen(
        devices: devices,
        onDeviceTap: (device) => _send(device['address'].toString()),
      ),
      TransferScreen(progress: progress, status: status),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.bolt, color: cyanColor, size: 30),
            SizedBox(width: 9),
            Text(
              'KODO DROP',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        actions: [
          IconButton(
            onPressed: _startDiscovery,
            icon: const Icon(Icons.radar),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: tab,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panelColor,
        selectedIndex: tab,
        indicatorColor: cyanColor.withOpacity(.15),
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices),
            label: 'Devices',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Transfer',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    eventSubscription?.cancel();
    progressSubscription?.cancel();
    deviceSubscription?.cancel();
    discovery.dispose();
    transfer.dispose();
    super.dispose();
  }
}

class QRScannerPage extends StatelessWidget {
  final ValueChanged<String> onScanned;

  const QRScannerPage({super.key, required this.onScanned});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Kodo Drop QR')),
      body: MobileScanner(
        onDetect: (capture) {
          final value = capture.barcodes.firstOrNull?.rawValue;
          if (value != null) onScanned(value);
        },
      ),
    );
  }
}
