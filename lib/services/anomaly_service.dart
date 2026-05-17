import 'package:flutter/material.dart';
import '../models/health_alert.dart';

class AnomalyService {
  /// Analyzes the health metrics and returns a list of active alerts
  List<HealthAlert> detectAnomalies({
    required int? heartRate,
    required double? spo2,
    required int steps,
    required String? sleepDuration,
  }) {
    List<HealthAlert> alerts = [];

    // 1. Heart Rate Anomaly Detection
    if (heartRate != null) {
      if (heartRate < 50) {
        alerts.add(HealthAlert(
          title: 'Low Heart Rate',
          message: 'Your heart rate is below 50 BPM ($heartRate BPM).',
          suggestion: 'If you are not an athlete or are feeling dizzy/weak, please consult a doctor.',
          severity: AlertSeverity.high,
          icon: Icons.monitor_heart,
        ));
      } else if (heartRate > 110) {
        alerts.add(HealthAlert(
          title: 'High Heart Rate',
          message: 'Your resting heart rate is above 110 BPM ($heartRate BPM).',
          suggestion: 'Take a moment to sit down and rest. If it persists, seek medical attention.',
          severity: AlertSeverity.high,
          icon: Icons.monitor_heart,
        ));
      }
    }

    // 2. SpO2 (Blood Oxygen) Anomaly Detection
    if (spo2 != null) {
      if (spo2 < 92.0) {
        alerts.add(HealthAlert(
          title: 'Low Blood Oxygen',
          message: 'Your SpO2 level has dropped to ${spo2.toStringAsFixed(1)}%.',
          suggestion: 'This is below the healthy threshold of 92%. Please monitor closely or consult a physician.',
          severity: AlertSeverity.high,
          icon: Icons.air,
        ));
      }
    }

    // 3. Sleep Anomaly Detection
    if (sleepDuration != null) {
      // Parse sleep duration format "Xh Ym"
      final regex = RegExp(r'(\d+)h (\d+)m');
      final match = regex.firstMatch(sleepDuration);
      
      if (match != null && match.groupCount == 2) {
        final hours = int.tryParse(match.group(1)!) ?? 0;
        final minutes = int.tryParse(match.group(2)!) ?? 0;
        final totalMinutes = (hours * 60) + minutes;

        if (totalMinutes < 300) { // Less than 5 hours
          alerts.add(HealthAlert(
            title: 'Poor Sleep Detected',
            message: 'You slept for less than 5 hours ($sleepDuration).',
            suggestion: 'Lack of sleep affects recovery. Try to aim for 7-8 hours tonight.',
            severity: AlertSeverity.medium,
            icon: Icons.bedtime_off,
          ));
        }
      }
    }

    // 4. Steps Anomaly Detection
    if (steps < 1000) {
      alerts.add(HealthAlert(
        title: 'Low Activity',
        message: 'You have only taken $steps steps so far.',
        suggestion: 'Try to take a short 10-minute walk to keep your circulation healthy.',
        severity: AlertSeverity.low,
        icon: Icons.directions_walk,
      ));
    }

    return alerts;
  }
}
