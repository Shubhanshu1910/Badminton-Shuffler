import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/socket_service.dart';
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

final currentRoundProvider =
    AsyncNotifierProvider.family<CurrentRoundNotifier, RoundResponse?, String>(
  CurrentRoundNotifier.new,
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

  bool get hasGeneratedRound => _roundGenerated;
}
