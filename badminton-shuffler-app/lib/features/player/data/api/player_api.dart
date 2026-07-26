import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';

class PlayerApi {
  final Dio dio = ApiClient.dio;

  Future<List<dynamic>> getPlayers() async {
    final response = await dio.get('/players');
    return response.data['data']['items'];
  }

  Future<dynamic> createPlayer(
      Map<String, dynamic> body) async {
    final response = await dio.post(
      '/players',
      data: body,
    );

    return response.data['data'];
  }

  Future<dynamic> updatePlayer(
      String id,
      Map<String, dynamic> body) async {
    final response = await dio.patch(
      '/players/$id',
      data: body,
    );

    return response.data['data'];
  }

  Future<void> deletePlayer(
      String id,
  ) async {
    await dio.delete('/players/$id');
  }

  /// Career stats aggregated across every session the player has played.
  Future<Map<String, dynamic>> getCareer(String id) async {
    final response = await dio.get('/players/$id/career');
    return Map<String, dynamic>.from(response.data['data'] as Map);
  }

  /// Per-shot averages, weakest shot, and a coaching tip.
  Future<Map<String, dynamic>> getShotProfile(
    String id, {
    String? sessionId,
  }) async {
    final response = await dio.get(
      '/players/$id/shot-profile',
      queryParameters: sessionId == null ? null : {'sessionId': sessionId},
    );
    return Map<String, dynamic>.from(response.data['data'] as Map);
  }

  /// Save 1–5 ratings for a set of shots.
  Future<Map<String, dynamic>> saveShotRatings(
    String id, {
    String? sessionId,
    required List<Map<String, dynamic>> ratings,
  }) async {
    final response = await dio.post(
      '/players/$id/shot-ratings',
      data: {
        if (sessionId != null) 'sessionId': sessionId,
        'ratings': ratings,
      },
    );
    return Map<String, dynamic>.from(response.data['data'] as Map);
  }
}