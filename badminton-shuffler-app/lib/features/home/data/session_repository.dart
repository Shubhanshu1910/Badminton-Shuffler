

import 'package:badminton_shuffler_app/features/home/data/models/leaderboard_entry.dart';
import 'package:badminton_shuffler_app/features/home/data/models/round_response.dart';
import 'package:badminton_shuffler_app/features/home/data/models/session_model.dart';
import 'package:badminton_shuffler_app/features/home/data/session_api.dart';

class SessionRepository {
  final SessionApi api = SessionApi();

  Future<List<SessionModel>> getSessions() async {
    final data = await api.getSessions();

    return (data as List)
        .map(
          (e) => SessionModel.fromJson(e),
        )
        .toList();
  }

  Future<SessionModel> getSession(String id) async {
    final data = await api.getSession(id);
    return SessionModel.fromJson(data);
  }

  /// Sets of player ids and court ids already in an ACTIVE session.
  Future<({Set<String> playerIds, Set<String> courtIds})>
      getBusyResources() async {
    final data = await api.getBusyResources();
    final players = (data['playerIds'] as List? ?? []).cast<String>().toSet();
    final courts = (data['courtIds'] as List? ?? []).cast<String>().toSet();
    return (playerIds: players, courtIds: courts);
  }

  Future<void> createSession({
    required String title,
    required String description,
    required int totalCourts,
    required int maxPlayers,
    String rotationType = 'ROUND_ROBIN',
    String gameMode = 'DOUBLES',
    String scoringMode = 'SIMPLE',
    String skillMode = 'NONE',
  }) {
    return api.createSession({
      "title": title,
      "description": description,
      "totalCourts": totalCourts,
      "maxPlayers": maxPlayers,
      "rotationType": rotationType,
      "gameMode": gameMode,
      "scoringMode": scoringMode,
      "skillMode": skillMode,
    });
  }

  Future<void> updateSession(
    String id,
    String title,
    String description,
    int totalCourts,
    int maxPlayers, {
    String? rotationType,
    String? gameMode,
    String? scoringMode,
    String? skillMode,
  }) {
    return api.updateSession(id, {
      "title": title,
      "description": description,
      "totalCourts": totalCourts,
      "maxPlayers": maxPlayers,
      if (rotationType != null) "rotationType": rotationType,
      if (gameMode != null) "gameMode": gameMode,
      if (scoringMode != null) "scoringMode": scoringMode,
      if (skillMode != null) "skillMode": skillMode,
    });
  }

  Future<void> deleteSession(
    String id,
  ) {
    return api.deleteSession(id);
  }

  Future<void> addPlayers(
    String id,
    List<String> playerIds, {
    List<List<String>> pairs = const [],
  }) {
    return api.addPlayers(
      id,
      playerIds,
      pairs: pairs,
    );
  }

  Future<void> addCourts(
    String id,
    List<String> courtIds,
  ) {
    return api.addCourts(
      id,
      courtIds,
    );
  }

  Future<void> startSession(
    String id,
  ) {
    return api.startSession(id);
  }

  Future<void> endSession(String id) {
    return api.endSession(id);
  }

  Future<RoundResponse> generateRound(
    String sessionId) {
  return api.generateRound(sessionId);
}

Future<RoundResponse> getCurrentRound(
  String sessionId,
) {
  return api.getCurrentRound(
    sessionId,
  );
}

Future<RoundResponse> reshuffleRound(String sessionId) {
  return api.reshuffleRound(sessionId);
}

Future<RoundResponse> setManualTeams(
  String sessionId,
  List<Map<String, List<String>>> matches,
) {
  return api.setManualTeams(sessionId, matches);
}

Future<void> setPlayerAvailability(
  String sessionId,
  String playerId,
  String availability,
) {
  return api.setPlayerAvailability(
    sessionId,
    playerId,
    availability,
  );
}

Future<List<LeaderboardEntry>> getLeaderboard(
  String sessionId, {
  String sortBy = 'wins',
  String order = 'desc',
}) async {
  final data = await api.getLeaderboard(
    sessionId,
    sortBy: sortBy,
    order: order,
  );
  return data
      .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<Map<String, dynamic>> getPlayerStatistics(
  String sessionId,
  String playerId,
) async {
  final data = await api.getPlayerStatistics(sessionId, playerId);
  return Map<String, dynamic>.from(data as Map);
}

Future<Map<String, dynamic>> getSummary(String sessionId) async {
  final data = await api.getSummary(sessionId);
  return Map<String, dynamic>.from(data as Map);
}
}