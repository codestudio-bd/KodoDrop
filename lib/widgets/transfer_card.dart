import 'package:flutter/material.dart';

class TransferCard extends StatelessWidget {
  final String name;
  final double progress;
  final String status;

  const TransferCard({
    super.key,
    required this.name,
    required this.progress,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress.clamp(0, 1)),
            const SizedBox(height: 8),
            Text(status),
          ],
        ),
      ),
    );
  }
}
