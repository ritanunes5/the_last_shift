class Profile {
  final String id;
  final String username;
  final String role;
  final bool isBlocked;

  Profile({
    required this.id,
    required this.username,
    required this.role,
    required this.isBlocked,
  });

  bool get isAdmin => role == 'admin';

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      username: map['username'] as String,
      role: map['role'] as String,
      isBlocked: map['is_blocked'] as bool,
    );
  }
}