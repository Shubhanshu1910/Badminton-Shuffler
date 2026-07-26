import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../player/data/models/player_model.dart';
import '../providers/tournament_provider.dart';

/// Displays a generated Americano schedule (rotating partners). Scoring for
/// Americano is per-individual and social; this view shows the round-by-round
/// pairings produced by the backend generator.
class AmericanoPage extends ConsumerStatefulWidget {
  final List<PlayerModel> players;

  const AmericanoPage({super.key, required this.players});

  @override
  ConsumerState<AmericanoPage> createState() => _AmericanoPageState();
}

class _AmericanoPageState extends ConsumerState<AmericanoPage> {
  Map<String, dynamic>? schedule;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(tournamentRepositoryProvider).previewRotation(
            format: 'AMERICANO',
            playerIds: widget.players.map((p) => p.id).toList(),
          );
      setState(() {
        schedule = data;
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = friendlyErrorMessage(e);
        loading = false;
      });
    }
  }

  String _name(String id) {
    final p = widget.players.where((x) => x.id == id);
    return p.isEmpty ? '?' : p.first.name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Americano')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!))
              : _buildSchedule(),
    );
  }

  Widget _buildSchedule() {
    final matches = (schedule!['matches'] as List?) ?? [];
    final byRound = <int, List<Map<String, dynamic>>>{};
    for (final m in matches) {
      final map = Map<String, dynamic>.from(m as Map);
      final r = map['round'] as int;
      byRound.putIfAbsent(r, () => []).add(map);
    }
    final rounds = byRound.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final r in rounds) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Round $r',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          ...byRound[r]!.map((m) {
            final teamA = (m['teamA']['playerIds'] as List).cast<String>();
            final teamB = (m['teamB']['playerIds'] as List).cast<String>();
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Text('Court ${m['court']}',
                        style: const TextStyle(color: AppColors.gray500)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${teamA.map(_name).join(' & ')}'
                        '   vs   '
                        '${teamB.map(_name).join(' & ')}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
