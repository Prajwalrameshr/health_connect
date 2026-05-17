import 'package:cloud_firestore/cloud_firestore.dart';

class HealthRecord {
  final int? heartRate;
  final double? spo2;
  final int steps;
  final String? sleepDuration;
  final DateTime timestamp;

  HealthRecord({
    this.heartRate,
    this.spo2,
    required this.steps,
    this.sleepDuration,
    required this.timestamp,
  });

  /// Creates a HealthRecord from a Firestore document snapshot
  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      heartRate: json['heartRate'] as int?,
      spo2: (json['spo2'] as num?)?.toDouble(),
      steps: json['steps'] as int? ?? 0,
      sleepDuration: json['sleepDuration'] as String?,
      timestamp: (json['timestamp'] as Timestamp).toDate(),
    );
  }

  /// Converts a HealthRecord to a Map for Firestore storage
  Map<String, dynamic> toJson() {
    return {
      'heartRate': heartRate,
      'spo2': spo2,
      'steps': steps,
      'sleepDuration': sleepDuration,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
