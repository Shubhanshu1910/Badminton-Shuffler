import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/player_match_model.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';

/// Pick-your-teammate screen. The organiser assigns available players to courts
/// (2 players per court for singles, 4 for doubles) and to Team A / Team B.
/// Validation mirrors the backend: no player twice, exact team sizes, no
/// duplicate teams. Only usable before any match in the round has started.
class ManualTeamsPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const ManualTeamsPage({super.key, required this.session});

  @override
  ConsumerState<ManualTeamsPage> createState() => _ManualTeamsPageState();
}

class _ManualTeamsPageState extends ConsumerState<ManualTeamsPage> {
  bool saving = false;

  /// Per court: teamA ids and teamB ids.
  late List<List<String?>> _teamA;
  late List<List<String?>> _teamB;

  int get _perTeam => widget.session.isSingles ? 1 : 2;

  @override
  Widget build(BuildContext context) {
    final sessionId = widget.session.id;
    final roundAsync = ref.watch(currentRoundProvider(sessionId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Pick teams')),
      body: roundAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyErrorMessage(e))),
        data: (round) {
          if (round == null) {
            return const Center(child: Text('No round to edit.'));
          }

          // All players available this round = everyone currently placed on a
          // court plus everyone waiting.
          final available = <PlayerMatchModel>[
            for (final m in round.matches) ...m.players,
            ...round.waitingPlayers,
          ];
          // De-duplicate by id.
          final byId = <String, PlayerMatchModel>{};
          for (final p in available) {
            byId[p.id] = p;
          }
          final players = byId.values.toList();

          final courtCount = round.matches.isNotEmpty
              ? round.matches.length
              : (players.length ~/ (_perTeam * 2)).clamp(1, 99);

          // Lazily seed the selection grids from the current round.
          _teamA = List.generate(courtCount, (c) {
            final m = c < round.matches.length ? round.matches[c] : null;
            return List<String?>.generate(
              _perTeam,
              (i) => m != null && i < m.teamA.length ? m.teamA[i].id : null,
            );
          });
          _teamB = List.generate(courtCount, (c) {
            final m = c < round.matches.length ? round.matches[c] : null;
            return List<String?>.generate(
              _perTeam,
              (i) => m != null && i < m.teamB.length ? m.teamB[i].id : null,
            );
          });

          return _buildEditor(sessionId, players, courtCount);
        },
      ),
    );
  }

  Widget _buildEditor(
    String sessionId,
    List<PlayerMatchModel> players,
    int courtCount,
  ) {
    return StatefulBuilder(
      builder: (context, setLocal) {
        String nameOf(String? id) =>
            players.firstWhere((p) => p.id == id, orElse: () => players.first).name;

        // Ids already chosen anywhere.
        final chosen = <String>{
          for (final court in _teamA) ...court.whereType<String>(),
          for (final court in _teamB) ...court.whereType<String>(),
        };

        Future<void> pick(List<String?> slot, int index) async {
          final selectable = players
              .where((p) => !chosen.contains(p.id) || slot[index] == p.id)
              .toList();
          final picked = await showModalBottomSheet<String>(
            context: context,
            builder: (_) => ListView(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Select player',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                for (final p in selectable)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: playerColor(p.id),
                      child: Text(
                        playerInitials(p.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(p.name),
                    onTap: () => Navigator.pop(context, p.id),
                  ),
                if (slot[index] != null)
                  ListTile(
                    leading: const Icon(Icons.clear),
                    title: const Text('Clear slot'),
                    onTap: () => Navigator.pop(context, ''),
                  ),
              ],
            ),
          );
          if (picked != null) {
            setLocal(() => slot[index] = picked.isEmpty ? null : picked);
          }
        }

        Widget slotChip(List<String?> slot, int index) {
          final id = slot[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: OutlinedButton(
              onPressed: () => pick(slot, index),
              child: Text(id == null ? 'Add player' : nameOf(id)),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.session.isSingles
                  ? 'Singles · 1 player per side'
                  : 'Doubles · 2 players per side',
              style: const TextStyle(color: AppColors.gray500),
            ),
            const SizedBox(height: 12),
            for (int c = 0; c < courtCount; c++)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Court ${c + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text('Team A',
                          style: TextStyle(color: AppColors.primary)),
                      for (int i = 0; i < _perTeam; i++)
                        slotChip(_teamA[c], i),
                      const SizedBox(height: 8),
                      const Text('Team B',
                          style: TextStyle(color: AppColors.error)),
                      for (int i = 0; i < _perTeam; i++)
                        slotChip(_teamB[c], i),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Save Teams',
              loading: saving,
              onPressed: () => _submit(sessionId),
            ),
          ],
        );
      },
    );
  }

  String? _validate() {
    final seen = <String>{};
    for (int c = 0; c < _teamA.length; c++) {
      final a = _teamA[c].whereType<String>().toList();
      final b = _teamB[c].whereType<String>().toList();
      // A court is either fully filled or fully empty.
      final filled = a.length + b.length;
      if (filled == 0) continue;
      if (a.length != _perTeam || b.length != _perTeam) {
        return 'Court ${c + 1}: each team needs $_perTeam player(s).';
      }
      for (final id in [...a, ...b]) {
        if (!seen.add(id)) {
          return 'A player is selected more than once.';
        }
      }
    }
    if (seen.isEmpty) {
      return 'Select at least one full court.';
    }
    return null;
  }

  Future<void> _submit(String sessionId) async {
    final error = _validate();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    setState(() => saving = true);
    try {
      final matches = <Map<String, List<String>>>[];
      for (int c = 0; c < _teamA.length; c++) {
        final a = _teamA[c].whereType<String>().toList();
        final b = _teamB[c].whereType<String>().toList();
        if (a.length == _perTeam && b.length == _perTeam) {
          matches.add({'teamA': a, 'teamB': b});
        }
      }

      await ref
          .read(currentRoundProvider(sessionId).notifier)
          .setManualTeams(matches);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Teams saved')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
