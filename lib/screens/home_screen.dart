import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onSend;
  final VoidCallback onReceive;

  const HomeScreen({
    super.key,
    required this.onSend,
    required this.onReceive,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bolt, size: 70, color: Color(0xFF00E5FF)),
          const Text('Kodo Drop', style: TextStyle(fontSize: 28)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onSend,
            icon: const Icon(Icons.upload),
            label: const Text('Send Files'),
          ),
          FilledButton.icon(
            onPressed: onReceive,
            icon: const Icon(Icons.download),
            label: const Text('Receive Files'),
          ),
        ],
      ),
    );
  }
}
