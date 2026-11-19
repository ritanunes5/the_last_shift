class LeaderboardEntry {
  final int rank;
  final String playerId;
  final String username;
  final int bestScore;

  LeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.username,
    required this.bestScore,
  });

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) {
    return LeaderboardEntry(
      rank: (map['rank'] as num).toInt(),
      playerId: map['player_id'] as String,
      username: map['username'] as String,
      bestScore: (map['best_score'] as num).toInt(),
    );
  }
}