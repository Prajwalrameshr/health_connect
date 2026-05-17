import '../models/health_record.dart';

class AnalyticsData {
  final DateTime date;
  final double avgHeartRate;
  final double avgSpo2;
  final int totalSteps;
  final double totalSleepMinutes;

  AnalyticsData({
    required this.date,
    required this.avgHeartRate,
    required this.avgSpo2,
    required this.totalSteps,
    required this.totalSleepMinutes,
  });
}

class AnalyticsSummary {
  final double overallAvgHeartRate;
  final double maxHeartRate;
  final double minHeartRate;
  final double overallAvgSpo2;
  final double minSpo2;
  final int overallTotalSteps;
  final double overallAvgSleepMinutes;
  final int overallAvgSteps;

  AnalyticsSummary({
    required this.overallAvgHeartRate,
    required this.maxHeartRate,
    required this.minHeartRate,
    required this.overallAvgSpo2,
    required this.minSpo2,
    required this.overallTotalSteps,
    required this.overallAvgSleepMinutes,
    required this.overallAvgSteps,
  });
}

class AnalyticsService {
  /// Parses "Xh Ym" into total minutes
  static double parseSleepToMinutes(String? sleepStr) {
    if (sleepStr == null) return 0.0;
    final regex = RegExp(r'(\d+)h (\d+)m');
    final match = regex.firstMatch(sleepStr);
    if (match != null && match.groupCount == 2) {
      final hours = int.tryParse(match.group(1)!) ?? 0;
      final minutes = int.tryParse(match.group(2)!) ?? 0;
      return (hours * 60.0) + minutes;
    }
    return 0.0;
  }

  /// Groups records by a specific time period (e.g., daily)
  static List<AnalyticsData> generateDailyTrends(List<HealthRecord> records, {int days = 7}) {
    if (records.isEmpty) return [];

    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));

    // Filter and group by day
    final Map<String, List<HealthRecord>> grouped = {};
    for (var record in records) {
      if (record.timestamp.isAfter(startDate)) {
        final dayKey = record.timestamp.year.toString() + '-' + record.timestamp.month.toString().padLeft(2, '0') + '-' + record.timestamp.day.toString().padLeft(2, '0');
        grouped.putIfAbsent(dayKey, () => []).add(record);
      }
    }

    // Calculate averages per day
    List<AnalyticsData> dailyData = [];
    for (var entry in grouped.entries) {
      final dateParts = entry.key.split('-');
      final date = DateTime(int.parse(dateParts[0]), int.parse(dateParts[1]), int.parse(dateParts[2]));
      
      int totalHr = 0, hrCount = 0;
      double totalSpo2 = 0, spo2Count = 0;
      int maxSteps = 0; // Steps are cumulative, take the max of the day
      double maxSleep = 0; // Sleep is also usually a single session, take max recorded

      for (var r in entry.value) {
        if (r.heartRate != null) {
          totalHr += r.heartRate!;
          hrCount++;
        }
        if (r.spo2 != null) {
          totalSpo2 += r.spo2!;
          spo2Count++;
        }
        if (r.steps > maxSteps) maxSteps = r.steps;
        
        final sleepMins = parseSleepToMinutes(r.sleepDuration);
        if (sleepMins > maxSleep) maxSleep = sleepMins;
      }

      dailyData.add(AnalyticsData(
        date: date,
        avgHeartRate: hrCount > 0 ? totalHr / hrCount : 0.0,
        avgSpo2: spo2Count > 0 ? totalSpo2 / spo2Count : 0.0,
        totalSteps: maxSteps,
        totalSleepMinutes: maxSleep,
      ));
    }

    // Sort chronologically
    dailyData.sort((a, b) => a.date.compareTo(b.date));
    return dailyData;
  }

  /// Generates a summary for the given records
  static AnalyticsSummary generateSummary(List<HealthRecord> records) {
    if (records.isEmpty) {
      return AnalyticsSummary(
        overallAvgHeartRate: 0,
        maxHeartRate: 0,
        minHeartRate: 0,
        overallAvgSpo2: 0,
        minSpo2: 0,
        overallTotalSteps: 0,
        overallAvgSleepMinutes: 0,
        overallAvgSteps: 0,
      );
    }

    int totalHr = 0, hrCount = 0;
    double totalSpo2 = 0, spo2Count = 0;
    double maxHr = 0, minHr = 999;
    double minSpo2 = 100;
    
    // We only take the absolute latest step count as "total steps" or we can sum max per day
    int currentSteps = records.first.steps; 

    // Calculate averages using daily groupings to avoid multiple records on the same day skewing the data
    final dailyTrends = generateDailyTrends(records, days: 365);
    
    double totalSleepMinutes = 0;
    int sleepCount = 0;
    int totalDailySteps = 0;

    for (var d in dailyTrends) {
      if (d.totalSleepMinutes > 0) {
        totalSleepMinutes += d.totalSleepMinutes;
        sleepCount++;
      }
      totalDailySteps += d.totalSteps;
    }

    for (var r in records) {
      if (r.heartRate != null) {
        totalHr += r.heartRate!;
        hrCount++;
        if (r.heartRate! > maxHr) maxHr = r.heartRate!.toDouble();
        if (r.heartRate! < minHr) minHr = r.heartRate!.toDouble();
      }
      if (r.spo2 != null) {
        totalSpo2 += r.spo2!;
        spo2Count++;
        if (r.spo2! < minSpo2) minSpo2 = r.spo2!;
      }
    }

    return AnalyticsSummary(
      overallAvgHeartRate: hrCount > 0 ? totalHr / hrCount : 0.0,
      maxHeartRate: hrCount > 0 ? maxHr : 0.0,
      minHeartRate: hrCount > 0 ? minHr : 0.0,
      overallAvgSpo2: spo2Count > 0 ? totalSpo2 / spo2Count : 0.0,
      minSpo2: spo2Count > 0 ? minSpo2 : 0.0,
      overallTotalSteps: currentSteps,
      overallAvgSleepMinutes: sleepCount > 0 ? totalSleepMinutes / sleepCount : 0.0,
      overallAvgSteps: dailyTrends.isNotEmpty ? (totalDailySteps / dailyTrends.length).round() : 0,
    );
  }
}
