import 'package:flutter/material.dart';
import '../widgets/device_card.dart';

class DevicesScreen extends StatelessWidget {
  final List<Map<String, dynamic>> devices;
  final ValueChanged<Map<String, dynamic>> onDeviceTap;

  const DevicesScreen({
    super.key,
    required this.devices,
    required this.onDeviceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) {
      return const Center(
        child: Text('No devices discovered yet.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: devices.map((device) {
        return DeviceCard(
          name: device['name']?.toString() ?? 'Unknown',
          address: device['address']?.toString() ?? '',
          platform: device['platform']?.toString() ?? 'Unknown',
          onTap: () => onDeviceTap(device),
        );
      }).toList(),
    );
  }
}
