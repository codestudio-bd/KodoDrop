import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(20),
      children: [
        ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Kodo Drop'),
          subtitle: Text('Cross-platform local file sharing'),
        ),
        Divider(),
        ListTile(
          leading: Icon(Icons.wifi),
          title: Text('Network'),
          subtitle: Text('Local network transfer • TCP port 4040'),
        ),
        ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('Security'),
          subtitle: Text('Local TCP transfer with SHA-256 file verification'),
        ),
      ],
    );
  }
}
