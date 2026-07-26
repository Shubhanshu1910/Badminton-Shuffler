import '../api/player_api.dart';
import '../models/player_model.dart';

class PlayerRepository {
  final PlayerApi api = PlayerApi();

  Future<List<PlayerModel>> getPlayers() async {
    final data = await api.getPlayers();

    return (data as List)
        .map((e) => PlayerModel.fromJson(e))
        .toList();
  }

  Future<void> createPlayer({
    required String name,
    required String phone,
    int? skill,
    String? skillLabel,
  }) {
    return api.createPlayer({
      "name": name,
      "phone": phone,
      if (skill != null) "skillLevel": skill,
      if (skillLabel != null) "skill": skillLabel,
    });
  }

  Future<void> updatePlayer(
    String id,
    String name,
    String phone, {
    int? skill,
    String? skillLabel,
  }) {
    return api.updatePlayer(id, {
      "name": name,
      "phone": phone,
      if (skill != null) "skillLevel": skill,
      if (skillLabel != null) "skill": skillLabel,
    });
  }

  Future<void> deletePlayer(String id) {
    return api.deletePlayer(id);
  }

  Future<Map<String, dynamic>> getCareer(String id) {
    return api.getCareer(id);
  }

  Future<Map<String, dynamic>> getShotProfile(String id, {String? sessionId}) {
    return api.getShotProfile(id, sessionId: sessionId);
  }

  Future<Map<String, dynamic>> saveShotRatings(
    String id, {
    String? sessionId,
    required Map<String, int> ratings,
  }) {
    final list = ratings.entries
        .map((e) => {'shot': e.key, 'rating': e.value})
        .toList();
    return api.saveShotRatings(id, sessionId: sessionId, ratings: list);
  }
}