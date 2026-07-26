import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import 'models/tournament_models.dart';

class TournamentRepository {
  final Dio dio = ApiClient.dio;

  Future<List<Tournament>> getTournaments() async {
    final res = await dio.get('/tournaments');
    final data = res.data['data'] as List;
    return data
        .map((e) => Tournament.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<TournamentDetail> getDetail(String id) async {
    final res = await dio.get('/tournaments/$id');
    return TournamentDetail.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map),
    );
  }

  Future<TournamentDetail> createTournament({
    required String name,
    required String format,
    required String gameMode,
    required int totalCourts,
    required List<Map<String, dynamic>> entrants,
  }) async {
    final res = await dio.post('/tournaments', data: {
      'name': name,
      'format': format,
      'gameMode': gameMode,
      'totalCourts': totalCourts,
      'entrants': entrants,
    });
    return TournamentDetail.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map),
    );
  }

  Future<TournamentDetail> generate(String id) async {
    final res = await dio.post('/tournaments/$id/generate');
    return TournamentDetail.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map),
    );
  }

  Future<List<StandingEntry>> getStandings(String id) async {
    final res = await dio.get('/tournaments/$id/standings');
    final data = res.data['data'] as List;
    return data
        .map((e) => StandingEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<TournamentDetail> reportResult(
    String matchId, {
    required String winnerParticipantId,
    int? teamAScore,
    int? teamBScore,
  }) async {
    final res = await dio.post(
      '/tournaments/matches/$matchId/result',
      data: {
        'winnerParticipantId': winnerParticipantId,
        if (teamAScore != null) 'teamAScore': teamAScore,
        if (teamBScore != null) 'teamBScore': teamBScore,
      },
    );
    return TournamentDetail.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map),
    );
  }

  Future<void> deleteTournament(String id) async {
    await dio.delete('/tournaments/$id');
  }

  /// Stateless Americano / King of the Court schedule preview.
  Future<Map<String, dynamic>> previewRotation({
    required String format,
    required List<String> playerIds,
    int? maxRounds,
  }) async {
    final res = await dio.post('/tournaments/rotation/preview', data: {
      'format': format,
      'playerIds': playerIds,
      if (maxRounds != null) 'maxRounds': maxRounds,
    });
    return Map<String, dynamic>.from(res.data['data'] as Map);
  }
}
