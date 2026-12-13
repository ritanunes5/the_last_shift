class GameNotification {
  final int id;
  final String playerId;
  final String title;
  final String message;
  final String type;
  final String targetRoute;
  final bool isRead;
  final DateTime createdAt;

  const GameNotification({
    required this.id,
    required this.playerId,
    required this.title,
    required this.message,
    required this.type,
    required this.targetRoute,
    required this.isRead,
    required this.createdAt,
  });

  factory GameNotification.fromMap(Map<String, dynamic> map) {
    return GameNotification(
      id: map['id'] as int,
      playerId: map['player_id'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      type: map['type'] as String,
      targetRoute: map['target_route'] as String,
      isRead: map['is_read'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}
