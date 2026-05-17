import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/health_record.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Saves a HealthRecord to the user's specific collection
  Future<void> saveHealthRecord(String userId, HealthRecord record) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('health_records')
          .add(record.toJson());
      debugPrint('Health record saved successfully for user $userId');
    } catch (e) {
      debugPrint('Error saving health record: $e');
      throw Exception('Failed to save health record');
    }
  }

  /// Fetches the user's health history ordered by timestamp descending
  Future<List<HealthRecord>> fetchHealthHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('health_records')
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => HealthRecord.fromJson(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('Error fetching health history: $e');
      throw Exception('Failed to fetch health history');
    }
  }
}
