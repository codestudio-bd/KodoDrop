import 'package:flutter/material.dart';

class DeviceCard extends StatelessWidget {
  final String name;
  final String address;
  final String platform;
  final VoidCallback onTap;

  const DeviceCard({
    super.key,
    required this.name,
    required this.address,
    required this.platform,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.devices, color: Color(0xFF00E5FF)),
        title: Text(name),
        subtitle: Text('$platform • $address'),
        trailing: const Icon(Icons.send_rounded),
        onTap: onTap,
      ),
    );
  }
}
