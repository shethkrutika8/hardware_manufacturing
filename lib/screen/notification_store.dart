import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.userId,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final String userId;
  final bool isRead;
}

class NotificationStore {
  static final List<AppNotificationItem> _items = [];
  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);
  static StreamSubscription<User?>? _authSubscription;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _notificationSubscription;
  static Object? lastError;

  static void _notify() => changeNotifier.value++;

  static void bindToAuthChanges() {
    _authSubscription ??= FirebaseService.instance.authStateChanges.listen(
      (user) {
        _notificationSubscription?.cancel();
        _items.clear();
        lastError = null;
        _notify();
        if (user == null) return;
        _notificationSubscription =
            FirebaseService.instance.streamNotifications().listen(
          (snapshot) {
            _items
              ..clear()
              ..addAll(snapshot.docs.map((doc) {
                final data = doc.data();
                return AppNotificationItem(
                  id: doc.id,
                  title: (data['title'] ?? 'Notification').toString(),
                  message: (data['message'] ?? '').toString(),
                  userId: (data['userId'] ?? '').toString(),
                  isRead: data['isRead'] == true,
                );
              }));
            lastError = null;
            _notify();
          },
          onError: (Object error) {
            lastError = error;
            _notify();
          },
        );
      },
      onError: (Object error) {
        lastError = error;
        _notify();
      },
    );
  }

  static List<AppNotificationItem> get items => List.unmodifiable(_items);
  static int get unreadCount => _items.where((item) => !item.isRead).length;

  static Future<void> markAllRead() =>
      FirebaseService.instance.markAllNotificationsRead();
}
