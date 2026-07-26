import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/player_model.dart';
import '../../data/repositories/player_repository.dart';

final playerRepositoryProvider =
    Provider<PlayerRepository>(
  (ref) => PlayerRepository(),
);

final playerProvider =
    FutureProvider<List<PlayerModel>>(
  (ref) {
    return ref
        .watch(playerRepositoryProvider)
        .getPlayers();
  },
);

/// A player's career stats aggregated across every session, keyed by playerId.
final careerProvider = FutureProvider.family<Map<String, dynamic>, String>(
  (ref, playerId) {
    return ref.read(playerRepositoryProvider).getCareer(playerId);
  },
);

/// A player's shot profile (averages + weakest shot + coaching tip), keyed by
/// "playerId" (optionally scoped later). Refetch after saving ratings.
final shotProfileProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, playerId) {
    return ref.read(playerRepositoryProvider).getShotProfile(playerId);
  },
);