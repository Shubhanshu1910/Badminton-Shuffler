class PlayerModel {
  final String id;
  final String name;
  final String? phone;
  final int skillLevel;
  final String? skill;
  final int gamesPlayed;
  final int gamesWon;
  final int gamesLost;
  final int gamesWaited;

  PlayerModel({
    required this.id,
    required this.name,
    this.phone,
    required this.skillLevel,
    this.skill,
    required this.gamesPlayed,
    required this.gamesWon,
    required this.gamesLost,
    required this.gamesWaited,
  });

  factory PlayerModel.fromJson(
      Map<String, dynamic> json) {
    return PlayerModel(
      id: json['id'],
      name: json['name'],
      phone: json['phone'],
      skillLevel: json['skillLevel'] ?? 3,
      skill: json['skill'],
      gamesPlayed: json['gamesPlayed'] ?? 0,
      gamesWon: json['gamesWon'] ?? 0,
      gamesLost: json['gamesLost'] ?? 0,
      gamesWaited: json['gamesWaited'] ?? 0,
    );
  }
}