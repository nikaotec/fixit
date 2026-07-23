import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../services/firestore_notification_service.dart';
import '../theme/app_typography.dart';
import '../theme/app_colors.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/animated_list_item.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Opções',
            onSelected: (value) {
              if (value == 'read_all') {
                _markAllAsRead();
              } else if (value == 'clear_read') {
                _clearReadNotifications();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'read_all',
                child: Row(
                  children: [
                    Icon(Icons.done_all, size: 20),
                    SizedBox(width: 8),
                    Text('Marcar todas como lidas'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear_read',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep, size: 20),
                    SizedBox(width: 8),
                    Text('Limpar notificações lidas'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: FirestoreNotificationService.streamNotifications(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            debugPrint('ERRO NOTIFICACOES: ${snapshot.error}');
            return Center(
              child: Text(
                'Erro ao carregar notificações\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: AppTypography.bodyText.copyWith(
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
            );
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: isDark ? AppColors.slate600 : AppColors.slate400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma notificação',
                    style: AppTypography.bodyText.copyWith(
                      color: isDark ? AppColors.slate300 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: notifications.length,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              final isRead = notification['read'] == true;
              final timestamp = notification['createdAt'] as Timestamp?;
              final date = timestamp?.toDate() ?? DateTime.now();
              final notificationId = notification['id'];

              return AnimatedListItem(
                index: index,
                child: Dismissible(
                  key: Key(notificationId),
                  background: Container(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _deleteNotification(notificationId),
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    borderRadius: 16,
                    child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundColor: isRead
                                ? AppColors.slate800
                                : AppColors.primary.withValues(alpha: 0.2),
                            child: Icon(
                              Icons.notifications,
                              color: isRead
                                  ? AppColors.slate400
                                  : AppColors.primary,
                            ),
                          ),
                          if (!isRead)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.backgroundDarkTheme,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Text(
                        notification['title'] ?? 'Sem título',
                        style: AppTypography.bodyText.copyWith(
                          fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (notification['body'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                notification['body'],
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.slate300,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              DateFormat('dd/MM HH:mm').format(date),
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.slate500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      onTap: () => _markAsRead(notificationId),
                    ),
                  ),
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _markAsRead(String notificationId) async {
    await FirestoreNotificationService.markAsRead(notificationId);
  }

  Future<void> _markAllAsRead() async {
    await FirestoreNotificationService.markAllAsRead();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Todas as notificações marcadas como lidas'),
        ),
      );
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    // Delete from Firestore
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(notificationId)
        .delete();
  }

  Future<void> _clearReadNotifications() async {
    await FirestoreNotificationService.clearReadNotifications();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notificações lidas removidas'),
        ),
      );
    }
  }
}
