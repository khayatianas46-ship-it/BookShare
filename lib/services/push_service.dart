import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Notifications push (Firebase Cloud Messaging) sur mobile.
/// L'envoi automatique est fait par functions/index.js. Sans lui, un message
/// peut être envoyé au sujet « bookshare » depuis la console Firebase.
class PushService {
  Future<void> register(String uid) async {
    if (kIsWeb) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      await messaging.subscribeToTopic('bookshare');
      final token = await messaging.getToken();
      if (token == null) return;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'fcmToken': token});
    } catch (error) {
      debugPrint('Push indisponible : $error');
    }
  }
}
