import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/game_notification.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationService();

  static const _gold = Color(0xFFE0B34C);

  late Stream<List<GameNotification>> _stream;

  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _stream = _service.watchNotifications();
  }

  void _reload() {
    setState(() {
      _stream = _service.watchNotifications();
    });
  }

  Future<void> _openNotification(GameNotification notification) async {
    if (_opening) return;

    setState(() => _opening = true);

    try {
      if (!notification.isRead) {
        await _service.markAsRead(notification.id);
      }

      if (!mounted) return;

      if (notification.type == 'night_unlocked') {
        context.push('/select-night');
      } else {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(notification.title),
            content: SingleChildScrollView(child: Text(notification.message)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fechar'),
              ),
            ],
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir a notificação.')),
      );
    } finally {
      if (mounted) {
        setState(() => _opening = false);
      }
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} às $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF17131D),
        foregroundColor: _gold,
        title: const Text('NOTIFICAÇÕES'),
        actions: [
          IconButton(
            onPressed: _opening ? null : _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<GameNotification>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível carregar as notificações.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final notifications = snapshot.data ?? [];

            if (notifications.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_none, color: _gold, size: 48),
                    SizedBox(height: 12),
                    Text(
                      'Ainda não tens notificações.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final notification = notifications[index];

                return Card(
                  color: notification.isRead
                      ? const Color(0xFF17131D)
                      : const Color(0xFF30271B),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: Icon(
                      notification.type == 'night_unlocked'
                          ? Icons.lock_open
                          : Icons.campaign_outlined,
                      color: _gold,
                      size: 30,
                    ),
                    title: Text(
                      notification.title,
                      style: TextStyle(
                        color: _gold,
                        fontWeight: notification.isRead
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        Text(
                          notification.message,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatDate(notification.createdAt),
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    trailing: notification.isRead
                        ? const Icon(Icons.check, color: Colors.white38)
                        : const Icon(Icons.circle, color: _gold, size: 10),
                    onTap: _opening
                        ? null
                        : () => _openNotification(notification),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
