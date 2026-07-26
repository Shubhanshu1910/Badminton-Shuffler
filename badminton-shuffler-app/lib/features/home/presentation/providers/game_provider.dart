import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/game_repository.dart';

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => GameRepository(),
);

final matchStartedProvider =
    StateProvider.family<bool, String>((ref, sessionId) => false);

final scoreSubmittingProvider =
    StateProvider.family<bool, String>((ref, matchId) => false);

/// Selected match timer duration per session (client-side; not persisted to API).
final sessionMatchDurationProvider = StateProvider.family<Duration, String>(
  (ref, sessionId) => const Duration(minutes: 15),
);

/// Match IDs that have been scored/ended in the current live round.
final endedMatchIdsProvider = StateProvider.family<Set<String>, String>(
  (ref, sessionId) => {},
);

/// Wall-clock time the current live match's timer should reach zero, per
/// session. Persisting the END time (not a remaining-seconds countdown) lets
/// the timer keep running correctly across navigation — leaving and re-opening
/// the live screen no longer resets it. Null = no timer running.
final matchDeadlineProvider = StateProvider.family<DateTime?, String>(
  (ref, sessionId) => null,
);
