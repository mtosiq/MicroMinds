import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../viewmodels/notification_view_model.dart';

class NotificationsScreen extends StatelessWidget with ThemeColors {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Clear notifications',
            onPressed: () => context.read<NotificationViewModel>().clearAll(),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Consumer<NotificationViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_off_outlined,
                      color: Colors.grey.shade600, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    'No notifications yet',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: viewModel.notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = viewModel.notifications[index];
              return Material(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  onTap: notification.isRead
                      ? null
                      : () => viewModel.markAsRead(notification.id),
                  leading: CircleAvatar(
                    backgroundColor: notification.isRead
                        ? Colors.white10
                        : orange.withOpacity(.15),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: notification.isRead ? Colors.grey : orange,
                    ),
                  ),
                  title: Text(
                    notification.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '${notification.body}\n${_formatDate(notification.createdAt)}',
                      style: const TextStyle(
                        color: Colors.white60,
                        height: 1.4,
                      ),
                    ),
                  ),
                  isThreeLine: true,
                  trailing: notification.isRead
                      ? null
                      : Icon(Icons.circle, color: orange, size: 9),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day}/${local.month}/${local.year} • $hour:$minute $period';
  }
}
