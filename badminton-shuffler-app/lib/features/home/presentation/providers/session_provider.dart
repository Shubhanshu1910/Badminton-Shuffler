import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/socket_service.dart';
import '../../data/models/leaderboard_entry.dart';
import '../../data/models/round_response.dart';
import '../../data/models/session_model.dart';
import '../../data/session_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(),
);

final sessionProvider = FutureProvider<List<SessionModel>>(
  (ref) async {
    return ref.read(sessionRepositoryProvider).getSessions();
  },
);

final sessionDetailProvider = FutureProvider.family<SessionModel, String>(
  (ref, sessionId) async {
    return ref.read(sessionRepositoryProvider).getSession(sessionId);
  },
);

/// Player + court ids already committed to an ACTIVE session — used to stop the
/// coordinator picking someone/somewhere already in play elsewhere.
final busyResourcesProvider =
    FutureProvider<({Set<String> playerIds, Set<String> courtIds})>(
  (ref) async {
    return ref.read(sessionRepositoryProvider).getBusyResources();
  },
);

final currentRoundProvider =
    AsyncNotifierProvider.family<CurrentRoundNotifier, RoundResponse?, String>(
  CurrentRoundNotifier.new,
);

/// Leaderboard sort key per session (client-side UI state).
final leaderboardSortProvider =
    StateProvider.family<String, String>((ref, sessionId) => 'wins');

final leaderboardProvider =
    FutureProvider.family<List<LeaderboardEntry>, String>(
  (ref, sessionId) async {
    final sortBy = ref.watch(leaderboardSortProvider(sessionId));
    return ref
        .read(sessionRepositoryProvider)
        .getLeaderboard(sessionId, sortBy: sortBy);
  },
);

/// Detailed statistics for one player in a session, keyed by "sessionId:playerId".
final playerStatisticsProvider =
    FutureProvider.family<Map<String, dynamic>, ({String sessionId, String playerId})>(
  (ref, args) async {
    return ref
        .read(sessionRepositoryProvider)
        .getPlayerStatistics(args.sessionId, args.playerId);
  },
);

class CurrentRoundNotifier
    extends FamilyAsyncNotifier<RoundResponse?, String> {
  final Map<String, void Function(dynamic)> _handlers = {};
  bool _roundGenerated = false;

  @override
  Future<RoundResponse?> build(String sessionId) async {
    _setupSocketListeners(sessionId);

    ref.onDispose(() {
      for (final entry in _handlers.entries) {
        SocketService.instance.off(entry.key, entry.value);
      }
      _handlers.clear();
      SocketService.instance.leaveSession(sessionId);
    });

    SocketService.instance.joinSession(sessionId, 'Player');

    try {
      return await ref.read(sessionRepositoryProvider).getCurrentRound(
            sessionId,
          );
    } catch (_) {
      return null;
    }
  }

  void _setupSocketListeners(String sessionId) {
    void refresh(_) => refreshRound();

    void onSessionEnded(_) {
      ref.invalidate(sessionDetailProvider(sessionId));
      ref.invalidate(sessionProvider);
    }

    for (final event in [
      'round-generated',
      'score-updated',
      'next-round',
      'session-started',
      'match-finished',
      'court-rematch',
      'player-availability-changed',
    ]) {
      _handlers[event] = refresh;
      SocketService.instance.on(event, refresh);
    }

    _handlers['session-ended'] = onSessionEnded;
    SocketService.instance.on('session-ended', onSessionEnded);
  }

  Future<void> refreshRound() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(sessionRepositoryProvider).getCurrentRound(arg);
    });
  }

  Future<RoundResponse?> generateRoundOnce() async {
    if (_roundGenerated) {
      return state.valueOrNull;
    }

    _roundGenerated = true;
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      return ref.read(sessionRepositoryProvider).generateRound(arg);
    });

    return state.valueOrNull;
  }

  /// Regenerate the current round (before any match has started).
  Future<RoundResponse?> reshuffle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(sessionRepositoryProvider).reshuffleRound(arg);
    });
    return state.valueOrNull;
  }

  /// Apply organiser-picked teams to the current round.
  Future<RoundResponse?> setManualTeams(
    List<Map<String, List<String>>> matches,
  ) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(sessionRepositoryProvider).setManualTeams(arg, matches);
    });
    return state.valueOrNull;
  }

  bool get hasGeneratedRound => _roundGenerated;
}
