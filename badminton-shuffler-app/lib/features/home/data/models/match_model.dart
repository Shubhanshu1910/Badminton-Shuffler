import 'player_match_model.dart';

class MatchModel {
  final String matchId;
  final String courtId;
  final int courtNumber;
  final String? status;

  final List<PlayerMatchModel> teamA;
  final List<PlayerMatchModel> teamB;
  final List<PlayerMatchModel> players;

  MatchModel({
    required this.matchId,
    required this.courtId,
    required this.courtNumber,
    required this.teamA,
    required this.teamB,
    required this.players,
    this.status,
  });

  bool get isCompleted => status?.toUpperCase() == 'COMPLETED';

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    List<PlayerMatchModel> parseTeam(List? list, int team) {
      return (list ?? []).map((e) {
        final map = Map<String, dynamic>.from(e as Map);
        map['team'] ??= team;
        return PlayerMatchModel.fromJson(map);
      }).toList();
    }

    final players = (json['players'] as List? ?? [])
        .map((e) => PlayerMatchModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final teamAJson = json['teamA'] as List?;
    final teamBJson = json['teamB'] as List?;

    return MatchModel(
      matchId: json['matchId'] ?? json['id'],
      courtId: json['courtId'],
      courtNumber:
          json['courtNumber'] ?? json['court']?['courtNumber'] ?? 0,
      status: json['status'],
      players: players,
      teamA: teamAJson != null
          ? parseTeam(teamAJson, 1)
          : players.where((e) => e.team == 1).toList(),
      teamB: teamBJson != null
          ? parseTeam(teamBJson, 2)
          : players.where((e) => e.team == 2).toList(),
    );
  }
}
