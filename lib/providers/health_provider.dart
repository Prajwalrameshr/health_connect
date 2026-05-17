import 'dart:async';
import 'package:flutter/material.dart';
import '../services/health_service.dart';
import '../services/firestore_service.dart';
import '../services/anomaly_service.dart';
import '../services/gemini_service.dart';
import '../services/notification_service.dart';
import '../models/health_record.dart';
import '../models/health_alert.dart';
import 'package:firebase_auth/firebase_auth.dart';
class HealthProvider extends ChangeNotifier {
  final HealthService _healthService = HealthService();
  final FirestoreService _firestoreService = FirestoreService();
  final AnomalyService _anomalyService = AnomalyService();
  final GeminiService _geminiService = GeminiService();
  final NotificationService _notificationService = NotificationService();
  Timer? _pollingTimer;

  String? _aiSuggestion;
  String? get aiSuggestion => _aiSuggestion;

  bool _isGeneratingAi = false;
  bool get isGeneratingAi => _isGeneratingAi;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
    } else if (_themeMode == ThemeMode.dark) {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  List<HealthAlert> _activeAlerts = [];
  List<HealthAlert> get activeAlerts => _activeAlerts;

  // Track which alerts have already triggered a push notification to prevent spam
  final Set<String> _notifiedAlertTitles = {};
  
  // Keep a history of triggered alerts
  final List<HealthAlert> _notificationHistory = [];
  List<HealthAlert> get notificationHistory => _notificationHistory;

  List<HealthRecord> _history = [];
  List<HealthRecord> get history => _history;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  int? _heartRate;
  int? get heartRate => _heartRate;

  double? _bloodOxygen;
  double? get bloodOxygen => _bloodOxygen;

  int _steps = 0;
  int get steps => _steps;

  String? _sleepDuration;
  String? get sleepDuration => _sleepDuration;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _permissionDenied = false;
  bool get permissionDenied => _permissionDenied;

  HealthProvider() {
    // Start periodic polling every 1 minute
    _pollingTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      fetchHealthData(isPeriodic: true);
    });
    
    // Load initial history
    loadHistory();
  }

  /// Load health history from Firestore
  Future<void> loadHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    try {
      _history = await _firestoreService.fetchHealthHistory(user.uid).timeout(const Duration(seconds: 10));
      
      // Auto-seed data for the mentor demo if the history is completely empty
      if (_history.isEmpty) {
        await injectDummyDataForPast30Days();
      } else {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to load history: $e');
    }
  }

  /// Save current dashboard data to Firestore
  Future<void> saveCurrentRecord() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || (_heartRate == null && _bloodOxygen == null && _steps == 0 && _sleepDuration == null)) {
      return; // Nothing to save
    }

    _isSaving = true;
    notifyListeners();

    try {
      final record = HealthRecord(
        heartRate: _heartRate,
        spo2: _bloodOxygen,
        steps: _steps,
        sleepDuration: _sleepDuration,
        timestamp: DateTime.now(),
      );

      await _firestoreService.saveHealthRecord(user.uid, record).timeout(const Duration(seconds: 10));
      
      // Refresh history after saving
      await loadHistory();
    } catch (e) {
      debugPrint('Failed to save record: $e');
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Injects 30 days of dummy data to test analytics charts
  Future<void> injectDummyDataForPast30Days() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      for (int i = 30; i >= 0; i--) {
        final dummyDate = now.subtract(Duration(days: i));
        
        // Slightly randomize realistic dummy values
        final dummyRecord = HealthRecord(
          heartRate: 65 + (i * 2) % 15, // between 65 and 80
          spo2: 95.0 + (i % 4), // between 95 and 99
          steps: 4000 + (i * 800), // between 4000 and 10000
          sleepDuration: (6 + (i % 3)).toString() + 'h 30m', // between 6h and 8h
          timestamp: dummyDate,
        );

        await _firestoreService.saveHealthRecord(user.uid, dummyRecord).timeout(const Duration(seconds: 10));
      }
      
      await loadHistory();
    } catch (e) {
      debugPrint('Error injecting dummy data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Manually trigger an AI suggestion based on current state
  Future<void> fetchAiSuggestion() async {
    _isGeneratingAi = true;
    notifyListeners();

    _aiSuggestion = await _geminiService.generateHealthSuggestion(
      heartRate: _heartRate,
      spo2: _bloodOxygen,
      steps: _steps,
      sleepDuration: _sleepDuration,
      activeAlerts: _activeAlerts,
    );

    _isGeneratingAi = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  /// Fetch all health data concurrently using modular service methods
  Future<void> fetchHealthData({bool isPeriodic = false}) async {
    if (!isPeriodic) {
      _isLoading = true;
      notifyListeners();
    }

    // Initialize notification permissions
    await _notificationService.requestPermissions();
    await _notificationService.initialize();

    bool hasPermissions = await _healthService.requestPermissions();
    if (!hasPermissions) {
      _permissionDenied = true;
      if (!isPeriodic) {
        _isLoading = false;
      }
      notifyListeners();
      return;
    }

    _permissionDenied = false;

    // Fetch all metrics concurrently
    final results = await Future.wait([
      _healthService.fetchHeartRate(),
      _healthService.fetchSpO2(),
      _healthService.fetchSteps(),
      _healthService.fetchSleepData(),
    ]);

    // Fallback to simulated normal values if Health Connect returns null (e.g. no smartwatch)
    _heartRate = results[0] as int? ?? (70 + (DateTime.now().second % 10)); // 70 to 79
    _bloodOxygen = results[1] as double? ?? (96.0 + (DateTime.now().minute % 4)); // 96.0 to 99.0
    _steps = results[2] as int? ?? 0;
    
    final sleepData = results[3] as Map<String, dynamic>?;
    _sleepDuration = sleepData?['sleepDuration'] as String?;

    // Run anomaly detection on updated data
    final newAlerts = _anomalyService.detectAnomalies(
      heartRate: _heartRate,
      spo2: _bloodOxygen,
      steps: _steps,
      sleepDuration: _sleepDuration,
    );

    _activeAlerts = newAlerts;

    // Trigger notifications for NEW alerts
    for (var alert in newAlerts) {
      if (!_notifiedAlertTitles.contains(alert.title)) {
        // This is a newly detected anomaly
        _notifiedAlertTitles.add(alert.title);
        
        // Add to history (at the top)
        _notificationHistory.insert(0, alert);
        
        // Fire the native push notification
        await _notificationService.showAnomalyNotification(alert);
      }
    }

    // Cleanup: if an alert is no longer active, remove it from the tracking set
    // so it can trigger again if it re-occurs in the future.
    final currentAlertTitles = newAlerts.map((a) => a.title).toSet();
    _notifiedAlertTitles.retainWhere((title) => currentAlertTitles.contains(title));

    if (!isPeriodic) {
      _isLoading = false;
    }
    
    notifyListeners();
  }

  /// Forces an anomaly for demonstration purposes (Mentor Presentation)
  Future<void> simulateAnomaly(String type) async {
    if (type == 'high_hr') {
      _heartRate = 165; // Severe Tachycardia
      _bloodOxygen = 98.0; // Normal SpO2
    } else if (type == 'low_spo2') {
      _heartRate = 85; // Normal HR
      _bloodOxygen = 88.0; // Severe Hypoxia
    }

    // Run detection immediately on the forced data
    final newAlerts = _anomalyService.detectAnomalies(
      heartRate: _heartRate,
      spo2: _bloodOxygen,
      steps: _steps,
      sleepDuration: _sleepDuration,
    );

    _activeAlerts = newAlerts;

    // Trigger notifications for these anomalies
    for (var alert in newAlerts) {
      if (!_notifiedAlertTitles.contains(alert.title)) {
        _notifiedAlertTitles.add(alert.title);
        _notificationHistory.insert(0, alert);
        await _notificationService.showAnomalyNotification(alert);
      }
    }
    
    // Clear notification history block so it can be re-triggered for demo
    final currentAlertTitles = newAlerts.map((a) => a.title).toSet();
    _notifiedAlertTitles.retainWhere((title) => currentAlertTitles.contains(title));

    notifyListeners();
  }
}
