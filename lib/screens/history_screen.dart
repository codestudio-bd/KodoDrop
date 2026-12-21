import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Map<String, dynamic>>> _history;

  @override
  void initState() {
    super.initState();
    _history = StorageService.history();
  }

  void _clearHistory() async {
    await StorageService.clear();
    setState(() => _history = StorageService.history());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _clearHistory,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear'),
          ),
        ),
        Expanded(
          child: _buildHistory(),
        ),
      ],
    );
  }

  String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Widget _buildHistory() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _history,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data!;

        if (items.isEmpty) {
          return const Center(child: Text('No transfer history yet.'));
        }

        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final received = item['received'] == true;

            return ListTile(
              leading: Icon(
                received ? Icons.download : Icons.upload,
                color: const Color(0xFF00E5FF),
              ),
              title: Text(item['name']?.toString() ?? 'File'),
              subtitle: Text(
                '${received ? 'Received' : 'Sent'} • '
                '${formatSize((item['size'] as num?)?.toInt() ?? 0)}',
              ),
              trailing: const Icon(Icons.check_circle_outline),
            );
          },
        );
      },
    );
  }
}
