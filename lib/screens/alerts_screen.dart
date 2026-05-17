import 'package:flutter/material.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
      ),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.warning, color: Colors.orange),
            title: Text('High Heart Rate Detected'),
            subtitle: Text('Your heart rate was unusually high at 2:00 PM.'),
          ),
          ListTile(
            leading: Icon(Icons.info, color: Colors.blue),
            title: Text('Daily Step Goal Reached'),
            subtitle: Text('Congratulations! You reached 10,000 steps.'),
          ),
        ],
      ),
    );
  }
}
