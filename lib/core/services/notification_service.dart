import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _fcm = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // Request permission
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Local notifications setup
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(
          android: androidSettings, iOS: iosSettings),
    );

    // Listen to foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
  }

  Future<String?> getToken() => _fcm.getToken();

  Future<void> saveTokenToFirestore(String userId) async {
    final token = await getToken();
    if (token == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({'fcmToken': token});
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;
    _showLocalNotification(
      title: notification.title ?? '',
      body: notification.body ?? '',
      payload: message.data['route'],
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'aaveg_channel',
      'AAVEG Notifications',
      channelDescription: 'Wellness reminders and coach nudges',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details =
        NotificationDetails(android: androidDetails);
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Send push to a specific member via FCM topic
  Future<void> nudgeMember({
    required String memberId,
    required String title,
    required String message,
  }) async {
    // In production: call your backend / Cloud Function to send FCM
    // Here we record it in Firestore for the member's app to pick up
    await FirebaseFirestore.instance.collection('nudges').add({
      'memberId': memberId,
      'title': title,
      'message': message,
      'sentAt': FieldValue.serverTimestamp(),
      'read': false,
    });
  }

  /// Schedule daily weight log reminder at a given hour (local time)
  Future<void> scheduleDailyWeightReminder({int hour = 8}) async {
    const androidDetails = AndroidNotificationDetails(
      'daily_weight',
      'Daily Weight Reminder',
      channelDescription: 'Reminds you to log your weight every day',
      importance: Importance.defaultImportance,
    );
    // For full scheduling, integrate flutter_local_notifications scheduled API
    // This is a placeholder showing the intent
  }
}
