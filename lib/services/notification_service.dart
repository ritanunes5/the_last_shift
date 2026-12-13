import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/game_notification.dart';

class NotificationService {
  final SupabaseClient _client = Supabase.instance.client;

  Stream<List<GameNotification>> watchNotifications() {
    final user = _client.auth.currentUser;

    if (user == null) {
      return Stream.value(<GameNotification>[]);
    }

    return _client
        .from('game_notifications')
        .stream(primaryKey: ['id'])
        .eq('player_id', user.id)
        .order('created_at', ascending: false)
        .map((data) => data.map(GameNotification.fromMap).toList());
  }

  Stream<int> watchUnreadCount() {
    return watchNotifications().map(
      (notifications) =>
          notifications.where((notification) => !notification.isRead).length,
    );
  }

  Future<void> markAsRead(int notificationId) async {
    await _client.rpc(
      'mark_game_notification_read',
      params: {'p_notification_id': notificationId},
    );
  }

  Future<int> sendAnnouncement({
    required String title,
    required String message,
  }) async {
    final result = await _client.rpc(
      'admin_send_game_notification',
      params: {'p_title': title.trim(), 'p_message': message.trim()},
    );

    return (result as num).toInt();
  }
}
