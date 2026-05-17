import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/health_provider.dart';
import '../services/analytics_service.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Health Analytics'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '7 Days'),
              Tab(text: '30 Days'),
              Tab(text: 'Summary'),
            ],
          ),
        ),
        body: Consumer<HealthProvider>(
          builder: (context, provider, child) {
            if (provider.history.isEmpty) {
              return const Center(child: Text('No historical data to analyze.'));
            }

            final last7Days = AnalyticsService.generateDailyTrends(provider.history, days: 7);
            final last30Days = AnalyticsService.generateDailyTrends(provider.history, days: 30);
            final summary = AnalyticsService.generateSummary(provider.history);

            return TabBarView(
              children: [
                _buildTrendTab(last7Days, 'Last 7 Days Trends'),
                _buildTrendTab(last30Days, 'Last 30 Days Trends'),
                _buildSummaryTab(summary),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTrendTab(List<AnalyticsData> data, String title) {
    if (data.isEmpty) {
      return const Center(child: Text('Not enough data for this period.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          _buildLineChartCard('Heart Rate (BPM)', data, Colors.red, (d) => d.avgHeartRate),
          const SizedBox(height: 24),
          _buildLineChartCard('SpO2 (%)', data, Colors.blueAccent, (d) => d.avgSpo2),
          const SizedBox(height: 24),
          _buildBarChartCard('Steps', data, Colors.green),
          const SizedBox(height: 24),
          _buildLineChartCard('Sleep Duration (Hours)', data, Colors.deepPurple, (d) => d.totalSleepMinutes / 60.0),
        ],
      ),
    );
  }

  Widget _buildLineChartCard(String title, List<AnalyticsData> data, Color color, double Function(AnalyticsData) extractor) {
    List<FlSpot> spots = [];
    double minY = 999;
    double maxY = 0;

    for (int i = 0; i < data.length; i++) {
      final val = extractor(data[i]);
      if (val > 0) {
        spots.add(FlSpot(i.toDouble(), val));
        if (val < minY) minY = val;
        if (val > maxY) maxY = val;
      }
    }

    if (spots.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('No ' + title + ' data available.'),
        ),
      );
    }

    // Add some padding to Y axis
    minY = (minY - 5).clamp(0, double.infinity);
    maxY = maxY + 5;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  minX: 0,
                  maxX: data.length > 1 ? (data.length - 1).toDouble() : 1.0,
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(show: true, color: color.withOpacity(0.2)),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: data.length > 10 ? (data.length / 5).floorToDouble() : 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 && value.toInt() < data.length) {
                            final d = data[value.toInt()].date;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(d.day.toString() + '/' + d.month.toString(), style: const TextStyle(fontSize: 10)),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 10,
                  ),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartCard(String title, List<AnalyticsData> data, Color color) {
    List<BarChartGroupData> barGroups = [];
    double maxY = 0;

    for (int i = 0; i < data.length; i++) {
      final val = data[i].totalSteps.toDouble();
      if (val > maxY) maxY = val;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: val, color: color, width: 16, borderRadius: BorderRadius.circular(4)),
          ],
        ),
      );
    }

    if (maxY == 0) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  maxY: maxY + 1000,
                  barGroups: barGroups,
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: data.length > 10 ? (data.length / 5).floorToDouble() : 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 && value.toInt() < data.length) {
                            final d = data[value.toInt()].date;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(d.day.toString() + '/' + d.month.toString(), style: const TextStyle(fontSize: 10)),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryTab(AnalyticsSummary summary) {
    final int sleepHours = (summary.overallAvgSleepMinutes / 60).floor();
    final int sleepMins = (summary.overallAvgSleepMinutes % 60).round();
    final String sleepStr = sleepHours > 0 || sleepMins > 0 ? '${sleepHours}h ${sleepMins}m' : '--';

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text('Overall Statistics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildStatTile('Average Heart Rate', summary.overallAvgHeartRate.toStringAsFixed(0) + ' BPM', Icons.favorite, Colors.red),
        _buildStatTile('Max Heart Rate', summary.maxHeartRate.toStringAsFixed(0) + ' BPM', Icons.trending_up, Colors.orange),
        _buildStatTile('Min Heart Rate', summary.minHeartRate.toStringAsFixed(0) + ' BPM', Icons.trending_down, Colors.blue),
        const Divider(height: 32),
        _buildStatTile('Average SpO2', summary.overallAvgSpo2.toStringAsFixed(1) + '%', Icons.water_drop, Colors.blueAccent),
        _buildStatTile('Min SpO2', summary.minSpo2.toStringAsFixed(1) + '%', Icons.warning_amber, Colors.deepOrange),
        const Divider(height: 32),
        _buildStatTile('Average Daily Steps', summary.overallAvgSteps.toString(), Icons.directions_walk, Colors.green),
        _buildStatTile('Average Sleep', sleepStr, Icons.bedtime, Colors.deepPurple),
      ],
    );
  }

  Widget _buildStatTile(String title, String value, IconData icon, Color color) {
    return ListTile(
      leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
      title: Text(title),
      trailing: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }
}
