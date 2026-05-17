import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/health_provider.dart';
import '../models/health_alert.dart';
import 'notification_history_screen.dart';
import 'analytics_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          Consumer<HealthProvider>(
            builder: (context, provider, child) {
              IconData themeIcon;
              if (provider.themeMode == ThemeMode.light) {
                themeIcon = Icons.light_mode;
              } else if (provider.themeMode == ThemeMode.dark) {
                themeIcon = Icons.dark_mode;
              } else {
                themeIcon = Icons.brightness_auto;
              }
              return IconButton(
                icon: Icon(themeIcon),
                onPressed: () => provider.toggleTheme(),
                tooltip: 'Toggle Theme',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            tooltip: 'Sign Out',
          ),
          IconButton(
            icon: const Icon(Icons.insert_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AnalyticsScreen()),
              );
            },
          ),
          Consumer<HealthProvider>(
            builder: (context, provider, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NotificationHistoryScreen()),
                      );
                    },
                  ),
                  if (provider.notificationHistory.isNotEmpty)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          provider.notificationHistory.length.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<HealthProvider>().fetchHealthData();
            },
          ),
        ],
      ),
      body: Consumer<HealthProvider>(
        builder: (context, healthProvider, child) {
          if (healthProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (healthProvider.permissionDenied) {
            return _buildPermissionDeniedState(healthProvider);
          }

          return RefreshIndicator(
            onRefresh: () => healthProvider.fetchHealthData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildAlertsSection(healthProvider),
                    _buildAiSection(healthProvider),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 16.0,
                      mainAxisSpacing: 16.0,
                      children: [
                        _buildMetricCard(
                          icon: Icons.favorite,
                          color: Colors.red,
                          title: 'Heart Rate',
                          value: healthProvider.heartRate != null ? '${healthProvider.heartRate}\nbpm' : '--\nbpm',
                        ),
                        _buildMetricCard(
                          icon: Icons.water_drop,
                          color: Colors.blueAccent,
                          title: 'SpO2',
                          value: healthProvider.bloodOxygen != null ? '${healthProvider.bloodOxygen!.toStringAsFixed(1)}%' : '--%',
                        ),
                        _buildMetricCard(
                          icon: Icons.directions_walk,
                          color: Colors.green,
                          title: 'Steps',
                          value: '${healthProvider.steps}',
                        ),
                        _buildMetricCard(
                          icon: Icons.bedtime,
                          color: Colors.deepPurple,
                          title: 'Sleep',
                          value: healthProvider.sleepDuration ?? '--h --m',
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Mentor Demo (Simulations)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => healthProvider.simulateAnomaly('high_hr'),
                            icon: const Icon(Icons.warning_amber),
                            label: const Text('Simulate High HR'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.withOpacity(0.15),
                              foregroundColor: Colors.red,
                              elevation: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => healthProvider.simulateAnomaly('low_spo2'),
                            icon: const Icon(Icons.air),
                            label: const Text('Simulate Low SpO2'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.withOpacity(0.15),
                              foregroundColor: Colors.orange,
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: healthProvider.isSaving ? null : () => healthProvider.saveCurrentRecord(),
                      icon: healthProvider.isSaving 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_upload),
                      label: Text(healthProvider.isSaving ? 'Saving...' : 'Save Current Data to Cloud'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: healthProvider.isSaving || healthProvider.isLoading ? null : () async {
                        await healthProvider.injectDummyDataForPast30Days();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('30 Days of Dummy Data Injected!')));
                        }
                      },
                      icon: const Icon(Icons.science),
                      label: const Text('Inject 30 Days Dummy Data (For Mentor)'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        backgroundColor: Colors.amber.withOpacity(0.15),
                        foregroundColor: Colors.amber,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Daily Health Tip',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _buildHealthTipCard(context),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPermissionDeniedState(HealthProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text(
              'Health Data Access Required',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Please grant access to Health Connect to view your health metrics here.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                provider.fetchHealthData();
              },
              child: const Text('Grant Access'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({required IconData icon, required Color color, required String title, required String value}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.15),
            color.withOpacity(0.05),
          ],
        ),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontSize: 14, color: color.withOpacity(0.8), fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value, 
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthTipCard(BuildContext context) {
    // Generate a tip based on the day of the year for a bit of dynamic behavior
    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    final tips = [
      'Drink at least 8 glasses of water today to keep your cells hydrated and your mind sharp!',
      'Taking a 10-minute walk after meals can significantly lower your blood sugar levels.',
      'Quality sleep is your superpower. Aim for 7-8 hours tonight to boost your immune system.',
      'Stand up and stretch for 5 minutes every hour to improve circulation and reduce back pain.',
      'Deep breathing exercises can instantly lower cortisol and reduce your stress levels.'
    ];
    final tip = tips[dayOfYear % tips.length];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.teal.withOpacity(0.15),
            Colors.tealAccent.withOpacity(0.05),
          ],
        ),
        border: Border.all(color: Colors.teal.withOpacity(0.3), width: 1.5),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lightbulb_outline, color: Colors.teal, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Did you know?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.teal),
                ),
                const SizedBox(height: 8),
                Text(
                  tip,
                  style: const TextStyle(fontSize: 14, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsSection(HealthProvider provider) {
    if (provider.activeAlerts.isEmpty) {
      return const SizedBox.shrink(); // Hide if no alerts
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Health Alerts',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent),
          ),
          const SizedBox(height: 12),
          ...provider.activeAlerts.map((alert) {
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
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(alert.icon, color: iconColor, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: TextStyle(fontWeight: FontWeight.bold, color: iconColor, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(alert.message, style: const TextStyle(fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            alert.suggestion,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAiSection(HealthProvider provider) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'AI Health Insights',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepPurple),
              ),
              ElevatedButton.icon(
                onPressed: provider.isGeneratingAi ? null : () => provider.fetchAiSuggestion(),
                icon: provider.isGeneratingAi 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Ask AI'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple.withOpacity(0.15),
                  foregroundColor: Colors.deepPurpleAccent,
                  elevation: 0,
                ),
              ),
            ],
          ),
          if (provider.aiSuggestion != null && !provider.isGeneratingAi) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.deepPurple.withOpacity(0.3), width: 1.5),
              ),
              padding: const EdgeInsets.all(16.0),
              child: Text(
                provider.aiSuggestion!,
                style: const TextStyle(fontSize: 15, height: 1.5),
              ),
            ),
          ]
        ],
      ),
    );
  }
}
