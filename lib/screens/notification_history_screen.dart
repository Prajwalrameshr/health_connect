import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../models/health_alert.dart';

class NotificationHistoryScreen extends StatelessWidget {
  const NotificationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification History'),
      ),
      body: Consumer<HealthProvider>(
        builder: (context, provider, child) {
          if (provider.notificationHistory.isEmpty) {
            return const Center(
              child: Text(
                'No alerts recorded yet.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: provider.notificationHistory.length,
            itemBuilder: (context, index) {
              final alert = provider.notificationHistory[index];
              Color cardColor;
              Color iconColor;

              switch (alert.severity) {
                case AlertSeverity.high:
                  cardColor = Colors.red.withOpacity(0.15);
                  iconColor = Colors.red;
                  break;
                case AlertSeverity.medium:
                  cardColor = Colors.orange.withOpacity(0.15);
                  iconColor = Colors.orange;
                  break;
                case AlertSeverity.low:
                default:
                  cardColor = Colors.blue.withOpacity(0.15);
                  iconColor = Colors.blue;
                  break;
              }

              return Card(
                color: cardColor,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(alert.icon, color: iconColor, size: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert.title,
                              style: TextStyle(fontWeight: FontWeight.bold, color: iconColor, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(alert.message, style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 6),
                            Text(
                              alert.suggestion,
                              style: TextStyle(fontSize: 12, color: iconColor.withOpacity(0.8), fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
