import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/selection_banner.dart';
import '../../../player/presentation/providers/player_provider.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';

class AssignPlayersPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const AssignPlayersPage({super.key, required this.session});

  @override
  ConsumerState<AssignPlayersPage> createState() =>
      _AssignPlayersPageState();
}

class _AssignPlayersPageState extends ConsumerState<AssignPlayersPage> {
  final searchController = TextEditingController();
  final selectedPlayers = <String>{};
  String search = '';
  bool saving = false;

  int get maxPlayers => widget.session.maxPlayers;
  int get minPlayers => 4;
  bool get canSave =>
      selectedPlayers.length >= minPlayers &&
      selectedPlayers.length <= maxPlayers &&
      !saving;
  bool get exceedsMax => selectedPlayers.length > maxPlayers;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _togglePlayer(String id, bool? value) {
    setState(() {
      if (value == true) {
        if (selectedPlayers.length < maxPlayers) {
          selectedPlayers.add(id);
        }
      } else {
        selectedPlayers.remove(id);
      }
    });
  }

  Future<void> _save() async {
    if (!canSave || exceedsMax) return;

    setState(() => saving = true);

    try {
      await ref.read(sessionRepositoryProvider).addPlayers(
            widget.session.id,
            selectedPlayers.toList(),
          );

      ref.invalidate(sessionProvider);
      ref.invalidate(sessionDetailProvider(widget.session.id));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${selectedPlayers.length} players assigned successfully',
            ),
          ),
        );
        Navigator.pop(context, true);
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

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playerProvider);
    final max = maxPlayers;

    return Scaffold(
      appBar: AppBar(title: const Text('Assign Players')),
      body: Column(
        children: [
          SelectionBanner(
            selected: selectedPlayers.length,
            max: max,
            min: minPlayers,
            label: 'players',
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppSearchBar(
              controller: searchController,
              hint: 'Search players…',
              onChanged: (v) => setState(() => search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: players.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetryWidget(
                message: friendlyErrorMessage(e),
                onRetry: () => ref.invalidate(playerProvider),
              ),
              data: (data) {
                final filtered = data
                    .where((p) => p.name.toLowerCase().contains(search))
                    .toList()
                  ..sort((a, b) => a.name.compareTo(b.name));

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No players found',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, index) {
                    final player = filtered[index];
                    final selected = selectedPlayers.contains(player.id);
                    final atMax = selectedPlayers.length >= max;
                    final disabled = !selected && atMax;
                    final color = playerColor(player.id);

                    return Opacity(
                      opacity: disabled ? 0.45 : 1,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: CheckboxListTile(
                          value: selected,
                          onChanged: disabled
                              ? null
                              : (v) => _togglePlayer(player.id, v),
                          secondary: CircleAvatar(
                            backgroundColor: color,
                            child: Text(
                              playerInitials(player.name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          title: Text(
                            player.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${skillLabel(player.skillLevel)} · ${player.gamesPlayed} games played',
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              label: 'Save Assignment',
              loading: saving,
              onPressed: canSave ? _save : null,
            ),
          ),
        ],
      ),
    );
  }
}
