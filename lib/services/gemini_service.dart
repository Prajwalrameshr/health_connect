import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';
import '../models/health_alert.dart';

class GeminiService {
  /// Generates AI health suggestions based on current metrics and anomalies
  Future<String> generateHealthSuggestion({
    required int? heartRate,
    required double? spo2,
    required int steps,
    required String? sleepDuration,
    required List<HealthAlert> activeAlerts,
  }) {
    // If running on web or testing, you might need a different key handling approach
    final apiKey = dotenv.env['GEMINI_API_KEY']?.trim();
    
    if (apiKey == null || apiKey.isEmpty) {
      return Future.value('**Error:** Gemini API key is missing. Please add it to your .env file.');
    }

    final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=$apiKey');

    // Construct the prompt
    final String metricsStr = '''
Current Health Metrics:
- Heart Rate: ${heartRate ?? 'Unknown'} BPM
- SpO2: ${spo2 != null ? '${spo2.toStringAsFixed(1)}%' : 'Unknown'}
- Steps today: $steps
- Sleep last night: ${sleepDuration ?? 'Unknown'}
''';

    final String alertsStr = activeAlerts.isEmpty 
      ? 'Active Alerts: None (Healthy)' 
      : 'Active Alerts:\n${activeAlerts.map((a) => '- [${a.severity.name.toUpperCase()}] ${a.title}: ${a.message}').join('\n')}';

    final prompt = '''
You are a highly intelligent and empathetic virtual health assistant.
Analyze the user's current biometric data and active health alerts provided below.

CRITICAL INSTRUCTION: You MUST provide EXACTLY 3 bullet points of highly actionable, practical health suggestions or habits the user can do right now to improve their well-being.
Do NOT just state their current data. You MUST focus entirely on what they should do next to improve.
If some data is 'Unknown', provide general wellness or healthy habits tips instead.
Do NOT use markdown like asterisks (**) or hashes (#), use plain text formatting only (use dashes for bullet points).
Do not act as a doctor, but provide general wellness guidance.

$metricsStr
$alertsStr
''';

    final body = jsonEncode({
      "contents": [
        {
          "parts": [
            {"text": prompt}
          ]
        }
      ],
      "generationConfig": {
        "temperature": 0.7
      }
    });

    return http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: body,
    ).then((response) {
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          final text = data['candidates'][0]['content']['parts'][0]['text'];
          return text as String;
        }
        return 'The AI returned an empty response. Please try again.';
      } else {
        debugPrint('Gemini API Error: ${response.statusCode} - ${response.body}');
        // Try to parse the Google Cloud error message for the user
        try {
          final errData = jsonDecode(response.body);
          final errMsg = errData['error']['message'];
          return 'API Error (${response.statusCode}): $errMsg';
        } catch (_) {
          return 'API Error (${response.statusCode}): ${response.body}';
        }
      }
    }).catchError((e) {
      debugPrint('Gemini API Exception: $e');
      return 'An error occurred while connecting to the AI service.';
    });
  }
}
