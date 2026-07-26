import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/tournament_models.dart';
import '../../data/tournament_repository.dart';

final tournamentRepositoryProvider = Provider<TournamentRepository>(
  (ref) => TournamentRepository(),
);

final tournamentsProvider = FutureProvider<List<Tournament>>((ref) async {
  return ref.read(tournamentRepositoryProvider).getTournaments();
});

final tournamentDetailProvider =
    FutureProvider.family<TournamentDetail, String>((ref, id) async {
  return ref.read(tournamentRepositoryProvider).getDetail(id);
});

final tournamentStandingsProvider =
    FutureProvider.family<List<StandingEntry>, String>((ref, id) async {
  return ref.read(tournamentRepositoryProvider).getStandings(id);
});
