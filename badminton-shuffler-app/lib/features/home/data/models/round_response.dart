import 'match_model.dart';
import 'player_match_model.dart';
import 'round_model.dart';

class RoundResponse {
  final RoundModel round;
  final List<MatchModel> matches;
  final List<PlayerMatchModel> waitingPlayers;
  final int waitingCount;

  RoundResponse({
    required this.round,
    required this.matches,
    required this.waitingPlayers,
    required this.waitingCount,
  });

  factory RoundResponse.fromJson(Map<String, dynamic> json) {
    final roundJson = json.containsKey('round') && json['round'] is Map
        ? json['round'] as Map<String, dynamic>
        : {
            'id': json['id'],
            'roundNumber': json['roundNumber'],
            'status': json['status'],
          };

    final matchesJson = json['matches'] as List? ?? [];
    final waitingJson = json['waitingPlayers'] as List? ?? [];

    final waitingPlayers = waitingJson
        .map((e) => PlayerMatchModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return RoundResponse(
      round: RoundModel.fromJson(roundJson),
      matches: matchesJson
          .map((e) => MatchModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      waitingPlayers: waitingPlayers,
      waitingCount: json['waitingCount'] as int? ?? waitingPlayers.length,
    );
  }
}
