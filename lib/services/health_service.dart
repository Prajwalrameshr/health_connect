import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

/// A clean service to handle Android Health Connect interactions.
class HealthService {
  final Health _health = Health();

  // Define the data types required for our app
  final List<HealthDataType> _dataTypes = [
    HealthDataType.HEART_RATE,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.STEPS,
    HealthDataType.SLEEP_SESSION,
  ];

  /// Request permissions for Health Connect
  Future<bool> requestPermissions() async {
    try {
      Health().configure();

      if (Platform.isAndroid) {
        await Permission.activityRecognition.request();
        
        try {
          final status = await _health.getHealthConnectSdkStatus();
          debugPrint('Health Connect SDK Status: $status');
          if (status != null && status != HealthConnectSdkStatus.sdkAvailable) {
            debugPrint('Installing Health Connect...');
            await _health.installHealthConnect();
            return false;
          }
        } catch (e) {
          debugPrint('Could not check SDK status: $e');
        }
      }

      bool hasPermissions = await _health.hasPermissions(_dataTypes) ?? false;
      
      if (!hasPermissions) {
        debugPrint('HealthService: Requesting authorization for all types...');
        hasPermissions = await _health.requestAuthorization(_dataTypes);
        
        // Debug exactly which permission is failing
        if (!hasPermissions) {
           for (var type in _dataTypes) {
              bool hasPerm = await _health.hasPermissions([type]) ?? false;
              if (!hasPerm) {
                 debugPrint('HealthService: FAILED or missing permission for $type');
                 // Try requesting it individually
                 await _health.requestAuthorization([type]);
              }
           }
        }
      }
      return hasPermissions;
    } catch (e) {
      debugPrint('HealthService: Error requesting permissions: $e');
      return false;
    }
  }

  /// Fetch the latest Heart Rate for today
  Future<int?> fetchHeartRate() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        startTime: startOfDay,
        endTime: now,
        types: [HealthDataType.HEART_RATE],
      );

      if (data.isEmpty) return null;
      
      // Sort by date descending to get the latest
      data.sort((a, b) => b.dateTo.compareTo(a.dateTo));
      return (data.first.value as NumericHealthValue).numericValue.toInt();
    } catch (e) {
      debugPrint('HealthService: Error fetching Heart Rate: $e');
      return null;
    }
  }

  /// Fetch the latest Blood Oxygen (SpO2) for today
  Future<double?> fetchSpO2() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        startTime: startOfDay,
        endTime: now,
        types: [HealthDataType.BLOOD_OXYGEN],
      );

      if (data.isEmpty) return null;
      
      data.sort((a, b) => b.dateTo.compareTo(a.dateTo));
      // Usually stored as a fraction (e.g. 0.98), multiply by 100 for percentage
      return (data.first.value as NumericHealthValue).numericValue.toDouble() * 100;
    } catch (e) {
      debugPrint('HealthService: Error fetching SpO2: $e');
      return null;
    }
  }

  /// Fetch the total Steps for today
  Future<int?> fetchSteps() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      int? totalSteps = await _health.getTotalStepsInInterval(startOfDay, now);
      if (totalSteps != null) {
        return totalSteps;
      }

      // Fallback manual sum
      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        startTime: startOfDay,
        endTime: now,
        types: [HealthDataType.STEPS],
      );
      data = Health().removeDuplicates(data);
      
      int steps = 0;
      for (var point in data) {
        steps += (point.value as NumericHealthValue).numericValue.toInt();
      }
      return steps;
    } catch (e) {
      debugPrint('HealthService: Error fetching Steps: $e');
      return null;
    }
  }

  /// Fetch Sleep Data from yesterday evening to now
  Future<Map<String, dynamic>?> fetchSleepData() async {
    try {
      final now = DateTime.now();
      final sleepStartQuery = DateTime(now.year, now.month, now.day - 1, 18);

      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        startTime: sleepStartQuery,
        endTime: now,
        types: [HealthDataType.SLEEP_SESSION],
      );
      
      data = Health().removeDuplicates(data);

      if (data.isEmpty) return null;

      int totalSleepMinutes = 0;
      List<Map<String, dynamic>> sleepSessions = [];

      for (var point in data) {
        final sleepMinutes = (point.value as NumericHealthValue).numericValue.toInt();
        totalSleepMinutes += sleepMinutes;
        sleepSessions.add({
          'start': point.dateFrom,
          'end': point.dateTo,
          'durationMinutes': sleepMinutes,
        });
      }

      String sleepDurationStr = "--h --m";
      if (totalSleepMinutes > 0) {
        final hours = totalSleepMinutes ~/ 60;
        final minutes = totalSleepMinutes % 60;
        sleepDurationStr = "${hours}h ${minutes}m";
      }

      return {
        'totalMinutes': totalSleepMinutes,
        'sleepDuration': totalSleepMinutes > 0 ? sleepDurationStr : null,
        'sessions': sleepSessions,
      };
    } catch (e) {
      debugPrint('HealthService: Error fetching Sleep Data: $e');
      return null;
    }
  }
}
