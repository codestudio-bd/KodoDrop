import 'package:flutter/material.dart';

class SpeedIndicator extends StatelessWidget {
  final double progress;

  const SpeedIndicator({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '${(progress * 100).clamp(0, 100).toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        LinearProgressIndicator(value: progress.clamp(0, 1)),
      ],
    );
  }
}
