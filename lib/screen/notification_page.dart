import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';
import 'package:hardware_manufacturing/screen/notification_store.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key, this.deliveryMode = false});

  final bool deliveryMode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: deliveryMode ? const DeliveryDrawer() : const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: kAppBarBlue,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: kPageGradient,
        child: SafeArea(
          child: ValueListenableBuilder<int>(
            valueListenable: NotificationStore.changeNotifier,
            builder: (context, _, _) {
              if (NotificationStore.lastError != null) {
                return Center(
                  child: Text(
                    'Unable to load notifications:\n${NotificationStore.lastError}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                );
              }
              final items = NotificationStore.items;
              if (items.isEmpty) {
                return const Center(
                  child: Text(
                    'No notifications yet.',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final item in items)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          item.isRead
                              ? Icons.mark_email_read_outlined
                              : Icons.notifications_active_outlined,
                          color: item.isRead ? Colors.grey : kIndigo,
                        ),
                        title: Text(item.title),
                        subtitle: Text(item.message),
                        trailing: item.isRead || item.userId == 'all'
                            ? null
                            : IconButton(
                                tooltip: 'Mark as read',
                                icon: const Icon(Icons.done),
                                onPressed: () async {
                                  try {
                                    await FirebaseService.instance
                                        .markNotificationRead(item.id, true);
                                  } catch (error) {
                                    if (context.mounted) {
                                      showFirebaseOperationError(
                                        context,
                                        error,
                                      );
                                    }
                                  }
                                },
                              ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        await NotificationStore.markAllRead();
                      } catch (error) {
                        if (context.mounted) {
                          showFirebaseOperationError(context, error);
                        }
                      }
                    },
                    child: const Text('Mark my notifications read'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
