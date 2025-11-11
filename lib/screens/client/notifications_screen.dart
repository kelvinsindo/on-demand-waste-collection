import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool read;
  final String? requestId;
  final String? type;

  AppNotification.fromFirestore(DocumentSnapshot doc)
      : id = doc.id,
        title = doc['title'] ?? 'New Notification',
        body = doc['body'] ?? 'No content.',
        timestamp = (doc['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        read = doc['read'] ?? false,
        requestId = doc['requestId'],
        type = doc['type'];
}

class NotificationsScreen extends StatefulWidget {
  final List<AppNotification> notifications;
  final Future<void> Function() markAllAsRead;
  final Future<void> Function() clearAllNotifications;

  const NotificationsScreen({
    super.key,
    required this.notifications,
    required this.markAllAsRead,
    required this.clearAllNotifications,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.markAllAsRead();
    });
  }

  Future<void> _clearAllNotifications() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear All Notifications'),
          content: const Text('Are you sure you want to clear all notifications? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear All', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldClear == true) {
      await widget.clearAllNotifications();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications cleared')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const greenAccent = Color(0xFF17CF17);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: greenAccent,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          if (widget.notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _clearAllNotifications,
              tooltip: 'Clear all notifications',
            ),
        ],
      ),
      body: widget.notifications.isEmpty
          ? const Center(
        child: Text(
          'You are all caught up! No new notifications.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      )
          : ListView.builder(
        itemCount: widget.notifications.length,
        itemBuilder: (context, index) {
          final notification = widget.notifications[index];
          return Container(
            decoration: BoxDecoration(
              color: notification.read ? Colors.white : Colors.green.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
                left: BorderSide(
                  color: notification.read ? Colors.transparent : greenAccent,
                  width: 4,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: notification.read ? Colors.black : Colors.green.shade900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(notification.body, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '${notification.timestamp.day}/${notification.timestamp.month} ${notification.timestamp.hour}:${notification.timestamp.minute}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}