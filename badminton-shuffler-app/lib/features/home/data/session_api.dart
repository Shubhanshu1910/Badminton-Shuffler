import 'package:badminton_shuffler_app/features/home/data/models/round_response.dart';
import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';

class SessionApi {
  final Dio dio = ApiClient.dio;

  Future<List<dynamic>> getSessions() async {
    final response = await dio.get("/sessions");

    return response.data["data"];
  }

  /// Player + court ids currently tied to ACTIVE sessions.
  Future<Map<String, dynamic>> getBusyResources() async {
    final response = await dio.get("/sessions/busy-resources");
    return Map<String, dynamic>.from(response.data["data"] as Map);
  }

  Future<dynamic> getSession(
    String id,
  ) async {
    final response =
        await dio.get("/sessions/$id");

    return response.data["data"];
  }

  Future<dynamic> createSession(
    Map<String, dynamic> body,
  ) async {
    final response = await dio.post(
      "/sessions",
      data: body,
    );

    return response.data["data"];
  }

  Future<dynamic> updateSession(
    String id,
    Map<String, dynamic> body,
  ) async {
    final response = await dio.patch(
      "/sessions/$id",
      data: body,
    );

    return response.data["data"];
  }

  Future<void> deleteSession(
    String id,
  ) async {
    await dio.delete("/sessions/$id");
  }

  Future<void> addPlayers(
    String id,
    List<String> players, {
    List<List<String>> pairs = const [],
  }) async {
    await dio.post(
      "/sessions/$id/players",
      data: {
        "playerIds": players,
        if (pairs.isNotEmpty) "pairs": pairs,
      },
    );
  }

  Future<void> addCourts(
    String id,
    List<String> courts,
  ) async {
    await dio.post(
      "/sessions/$id/courts",
      data: {
        "courtIds": courts,
      },
    );
  }

  Future<dynamic> startSession(
    String id,
  ) async {
    final response =
        await dio.post("/sessions/$id/start");

    return response.data["data"];
  }

  Future<dynamic> endSession(String id) async {
    final response = await dio.post("/sessions/$id/end");
    return response.data["data"];
  }

  Future<RoundResponse> generateRound(
    String sessionId) async {
  final response = await dio.post(
    "/rounds/$sessionId/generate",
  );

  return RoundResponse.fromJson(
    response.data["data"],
  );
}

Future<RoundResponse> getCurrentRound(
  String sessionId,
) async {
  final response = await dio.get(
    "/rounds/$sessionId/current",
  );

  return RoundResponse.fromJson(
    response.data["data"],
  );
}

Future<RoundResponse> reshuffleRound(
  String sessionId,
) async {
  final response = await dio.post(
    "/rounds/$sessionId/reshuffle",
  );

  return RoundResponse.fromJson(
    response.data["data"],
  );
}

Future<RoundResponse> setManualTeams(
  String sessionId,
  List<Map<String, List<String>>> matches,
) async {
  final response = await dio.post(
    "/rounds/$sessionId/manual",
    data: {"matches": matches},
  );

  return RoundResponse.fromJson(
    response.data["data"],
  );
}

Future<void> setPlayerAvailability(
  String sessionId,
  String playerId,
  String availability,
) async {
  await dio.patch(
    "/sessions/$sessionId/players/$playerId/availability",
    data: {"availability": availability},
  );
}

Future<List<dynamic>> getLeaderboard(
  String sessionId, {
  String sortBy = 'wins',
  String order = 'desc',
}) async {
  final response = await dio.get(
    "/sessions/$sessionId/leaderboard",
    queryParameters: {"sortBy": sortBy, "order": order},
  );

  return response.data["data"] as List;
}

Future<dynamic> getPlayerStatistics(
  String sessionId,
  String playerId,
) async {
  final response = await dio.get(
    "/sessions/$sessionId/players/$playerId/statistics",
  );

  return response.data["data"];
}

Future<dynamic> getSummary(String sessionId) async {
  final response = await dio.get("/sessions/$sessionId/summary");
  return response.data["data"];
}
}