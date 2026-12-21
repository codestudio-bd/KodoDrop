import 'package:flutter/material.dart';
import '../widgets/speed_indicator.dart';

class TransferScreen extends StatelessWidget {
  final double progress;
  final String status;

  const TransferScreen({
    super.key,
    required this.progress,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.swap_horiz, size: 65, color: Color(0xFF00E5FF)),
            const SizedBox(height: 20),
            const Text(
              'File Transfer',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SpeedIndicator(progress: progress),
            const SizedBox(height: 20),
            Text(status),
          ],
        ),
      ),
    );
  }
}
