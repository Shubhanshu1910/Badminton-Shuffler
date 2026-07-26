class SessionModel {
  final String id;
  final String title;
  final String? description;
  final String status;
  final int totalCourts;
  final int maxPlayers;
  final int currentRound;
  final String rotationType;
  final String gameMode;
  final String scoringMode;
  final String skillMode;

  SessionModel({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.totalCourts,
    required this.maxPlayers,
    required this.currentRound,
    this.rotationType = 'ROUND_ROBIN',
    this.gameMode = 'DOUBLES',
    this.scoringMode = 'SIMPLE',
    this.skillMode = 'NONE',
  });

  bool get isFcfs => rotationType.toUpperCase() == 'FCFS';

  bool get isSingles => gameMode.toUpperCase() == 'SINGLES';

  bool get isDetailedScoring => scoringMode.toUpperCase() == 'DETAILED';

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json["id"],
      title: json["title"] ?? "",
      description: json["description"],
      status: json["status"] ?? "DRAFT",
      totalCourts: json["totalCourts"] ?? 0,
      maxPlayers: json["maxPlayers"] ?? 0,
      currentRound: json["currentRound"] ?? 0,
      rotationType: json["rotationType"] ?? "ROUND_ROBIN",
      gameMode: json["gameMode"] ?? "DOUBLES",
      scoringMode: json["scoringMode"] ?? "SIMPLE",
      skillMode: json["skillMode"] ?? "NONE",
    );
  }
}
