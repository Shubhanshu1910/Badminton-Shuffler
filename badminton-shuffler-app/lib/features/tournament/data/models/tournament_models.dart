class Tournament {
  final String id;
  final String name;
  final String format;
  final String gameMode;
  final String status;
  final int totalCourts;
  final int rounds;

  Tournament({
    required this.id,
    required this.name,
    required this.format,
    required this.gameMode,
    required this.status,
    required this.totalCourts,
    required this.rounds,
  });

  bool get isRoundRobin => format.toUpperCase() == 'ROUND_ROBIN';
  bool get isElimination => format.toUpperCase() == 'SINGLE_ELIMINATION';

  factory Tournament.fromJson(Map<String, dynamic> json) {
    return Tournament(
      id: json['id'],
      name: json['name'] ?? '',
      format: json['format'] ?? 'SINGLE_ELIMINATION',
      gameMode: json['gameMode'] ?? 'SINGLES',
      status: json['status'] ?? 'DRAFT',
      totalCourts: json['totalCourts'] ?? 1,
      rounds: json['rounds'] ?? 0,
    );
  }
}

class TournamentParticipant {
  final String id;
  final String label;
  final int seed;
  final int played;
  final int wins;
  final int losses;
  final bool eliminated;

  TournamentParticipant({
    required this.id,
    required this.label,
    required this.seed,
    required this.played,
    required this.wins,
    required this.losses,
    required this.eliminated,
  });

  factory TournamentParticipant.fromJson(Map<String, dynamic> json) {
    return TournamentParticipant(
      id: json['id'],
      label: json['label'] ?? '',
      seed: json['seed'] ?? 0,
      played: json['played'] ?? 0,
      wins: json['wins'] ?? 0,
      losses: json['losses'] ?? 0,
      eliminated: json['eliminated'] ?? false,
    );
  }
}

class TournamentMatch {
  final String id;
  final String matchKey;
  final int round;
  final int position;
  final String status;
  final String? participantAId;
  final String? participantBId;
  final String? winnerParticipantId;
  final int teamAScore;
  final int teamBScore;

  TournamentMatch({
    required this.id,
    required this.matchKey,
    required this.round,
    required this.position,
    required this.status,
    required this.participantAId,
    required this.participantBId,
    required this.winnerParticipantId,
    required this.teamAScore,
    required this.teamBScore,
  });

  factory TournamentMatch.fromJson(Map<String, dynamic> json) {
    return TournamentMatch(
      id: json['id'],
      matchKey: json['matchKey'] ?? '',
      round: json['round'] ?? 0,
      position: json['position'] ?? 0,
      status: json['status'] ?? 'PENDING',
      participantAId: json['participantAId'],
      participantBId: json['participantBId'],
      winnerParticipantId: json['winnerParticipantId'],
      teamAScore: json['teamAScore'] ?? 0,
      teamBScore: json['teamBScore'] ?? 0,
    );
  }
}

class TournamentDetail {
  final Tournament tournament;
  final List<TournamentParticipant> participants;
  final List<TournamentMatch> matches;

  TournamentDetail({
    required this.tournament,
    required this.participants,
    required this.matches,
  });

  factory TournamentDetail.fromJson(Map<String, dynamic> json) {
    return TournamentDetail(
      tournament: Tournament.fromJson(
        Map<String, dynamic>.from(json['tournament'] as Map),
      ),
      participants: ((json['participants'] as List?) ?? [])
          .map((e) =>
              TournamentParticipant.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      matches: ((json['matches'] as List?) ?? [])
          .map((e) =>
              TournamentMatch.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  String labelFor(String? participantId) {
    if (participantId == null) return 'TBD';
    final p = participants.where((x) => x.id == participantId);
    return p.isEmpty ? 'TBD' : p.first.label;
  }
}

class StandingEntry {
  final int rank;
  final String participantId;
  final String label;
  final int played;
  final int wins;
  final int losses;
  final int pointsDiff;

  StandingEntry({
    required this.rank,
    required this.participantId,
    required this.label,
    required this.played,
    required this.wins,
    required this.losses,
    required this.pointsDiff,
  });

  factory StandingEntry.fromJson(Map<String, dynamic> json) {
    return StandingEntry(
      rank: json['rank'] ?? 0,
      participantId: json['participantId'] ?? '',
      label: json['label'] ?? '',
      played: json['played'] ?? 0,
      wins: json['wins'] ?? 0,
      losses: json['losses'] ?? 0,
      pointsDiff: json['pointsDiff'] ?? 0,
    );
  }
}
