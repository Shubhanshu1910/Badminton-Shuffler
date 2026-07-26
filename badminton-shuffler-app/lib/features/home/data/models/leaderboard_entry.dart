class LeaderboardEntry {
  final int rank;
  final String playerId;
  final String name;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesLost;
  final int gamesWon;
  final int gamesLost;
  final int pointsFor;
  final int pointsAgainst;
  final int pointsDiff;
  final int roundsRested;
  final int currentStreak;
  final int longestStreak;
  final double winPct;

  LeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.name,
    required this.matchesPlayed,
    required this.matchesWon,
    required this.matchesLost,
    required this.gamesWon,
    required this.gamesLost,
    required this.pointsFor,
    required this.pointsAgainst,
    required this.pointsDiff,
    required this.roundsRested,
    required this.currentStreak,
    required this.longestStreak,
    required this.winPct,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: json['rank'] ?? 0,
      playerId: json['playerId'] ?? '',
      name: json['name'] ?? '',
      matchesPlayed: json['matchesPlayed'] ?? 0,
      matchesWon: json['matchesWon'] ?? 0,
      matchesLost: json['matchesLost'] ?? 0,
      gamesWon: json['gamesWon'] ?? 0,
      gamesLost: json['gamesLost'] ?? 0,
      pointsFor: json['pointsFor'] ?? 0,
      pointsAgainst: json['pointsAgainst'] ?? 0,
      pointsDiff: json['pointsDiff'] ?? 0,
      roundsRested: json['roundsRested'] ?? 0,
      currentStreak: json['currentStreak'] ?? 0,
      longestStreak: json['longestStreak'] ?? 0,
      winPct: (json['winPct'] ?? 0).toDouble(),
    );
  }
}
