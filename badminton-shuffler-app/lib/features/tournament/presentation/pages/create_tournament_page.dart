import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../player/data/models/player_model.dart';
import '../../../player/presentation/providers/player_provider.dart';
import '../providers/tournament_provider.dart';
import 'americano_page.dart';
import 'tournament_detail_page.dart';

class CreateTournamentPage extends ConsumerStatefulWidget {
  const CreateTournamentPage({super.key});

  @override
  ConsumerState<CreateTournamentPage> createState() =>
      _CreateTournamentPageState();
}

class _CreateTournamentPageState extends ConsumerState<CreateTournamentPage> {
  final nameController = TextEditingController();
  final courtController = TextEditingController(text: '2');
  String format = 'SINGLE_ELIMINATION';
  String gameMode = 'SINGLES';
  bool saving = false;

  /// Ordered selection of player ids (seed order = selection order).
  final List<String> selected = [];

  @override
  void dispose() {
    nameController.dispose();
    courtController.dispose();
    super.dispose();
  }

  int get _perEntrant => gameMode == 'DOUBLES' ? 2 : 1;

  Future<void> _submit() async {
    // Americano: rotating-partner format shown via a stateless schedule.
    if (format == 'AMERICANO') {
      if (selected.length < 4) {
        _snack('Select at least 4 players for Americano');
        return;
      }
      final players = ref.read(playerProvider).valueOrNull ?? [];
      final chosen =
          selected.map((id) => players.firstWhere((p) => p.id == id)).toList();
      Navigator.pushReplacement(
        context,
        AppPageRoute(builder: (_) => AmericanoPage(players: chosen)),
      );
      return;
    }

    if (nameController.text.trim().isEmpty) {
      _snack('Enter a tournament name');
      return;
    }
    if (selected.length < _perEntrant * 2) {
      _snack('Select at least ${_perEntrant * 2} players');
      return;
    }
    if (gameMode == 'DOUBLES' && selected.length % 2 != 0) {
      _snack('Doubles needs an even number of players');
      return;
    }

    // Resolve player names so entrants carry real labels (never "Seed N").
    final players = ref.read(playerProvider).valueOrNull ?? [];
    String nameOf(String id) =>
        players.firstWhere((p) => p.id == id, orElse: () => players.first).name;

    // Build entrants: singles = one player each; doubles = consecutive pairs.
    final entrants = <Map<String, dynamic>>[];
    for (int i = 0; i < selected.length; i += _perEntrant) {
      if (gameMode == 'DOUBLES') {
        entrants.add({
          'playerAId': selected[i],
          'playerBId': selected[i + 1],
          'label': '${nameOf(selected[i])} & ${nameOf(selected[i + 1])}',
        });
      } else {
        entrants.add({
          'playerAId': selected[i],
          'label': nameOf(selected[i]),
        });
      }
    }

    setState(() => saving = true);
    try {
      final detail =
          await ref.read(tournamentRepositoryProvider).createTournament(
                name: nameController.text.trim(),
                format: format,
                gameMode: gameMode,
                totalCourts: int.tryParse(courtController.text) ?? 1,
                entrants: entrants,
              );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          AppPageRoute(
            builder: (_) =>
                TournamentDetailPage(tournamentId: detail.tournament.id),
          ),
        );
      }
    } catch (e) {
      _snack(friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('New Tournament')),
      body: players.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyErrorMessage(e))),
        data: (list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Tournament name'),
            ),
            const SizedBox(height: 16),
            _formatToggle(),
            const SizedBox(height: 16),
            _gameModeToggle(),
            const SizedBox(height: 16),
            TextField(
              controller: courtController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Courts'),
            ),
            const SizedBox(height: 16),
            Text(
              'Select players (tap in seed order) · ${selected.length} selected',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.gray600,
              ),
            ),
            const SizedBox(height: 8),
            ...list.map((p) => _playerTile(p)),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Create & Continue',
              loading: saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _playerTile(PlayerModel p) {
    final index = selected.indexOf(p.id);
    final isSelected = index >= 0;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: playerColor(p.id),
          child: Text(
            playerInitials(p.name),
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
        title: Text(p.name),
        subtitle: Text(p.skill ?? 'No skill level'),
        trailing: isSelected
            ? CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.primary,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              )
            : const Icon(Icons.circle_outlined, color: AppColors.gray300),
        onTap: () => setState(() {
          if (isSelected) {
            selected.remove(p.id);
          } else {
            selected.add(p.id);
          }
        }),
      ),
    );
  }

  Widget _formatToggle() {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(
          value: 'SINGLE_ELIMINATION',
          label: Text('Elim'),
        ),
        ButtonSegment(value: 'ROUND_ROBIN', label: Text('Round Robin')),
        ButtonSegment(value: 'AMERICANO', label: Text('Americano')),
      ],
      selected: {format},
      onSelectionChanged: (s) => setState(() {
        format = s.first;
        // Americano is always doubles rotation.
        if (format == 'AMERICANO') gameMode = 'DOUBLES';
      }),
    );
  }

  Widget _gameModeToggle() {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'SINGLES', label: Text('Singles')),
        ButtonSegment(value: 'DOUBLES', label: Text('Doubles')),
      ],
      selected: {gameMode},
      onSelectionChanged: (s) => setState(() {
        gameMode = s.first;
        selected.clear();
      }),
    );
  }
}
