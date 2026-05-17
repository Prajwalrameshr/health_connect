import 'package:flutter/material.dart';

enum AlertSeverity {
  low,
  medium,
  high,
}

class HealthAlert {
  final String title;
  final String message;
  final String suggestion;
  final AlertSeverity severity;
  final IconData icon;

  HealthAlert({
    required this.title,
    required this.message,
    required this.suggestion,
    required this.severity,
    required this.icon,
  });
}
