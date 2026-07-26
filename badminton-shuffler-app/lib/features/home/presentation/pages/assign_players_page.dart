import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/selection_banner.dart';
import '../../../player/data/models/player_model.dart';
import '../../../player/presentation/providers/player_provider.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';

/// Distinct colours used to badge locked doubles pairs so each pair reads as
/// one unit at a glance.
const _pairPalette = <Color>[
  Color(0xFF7B1FA2),
  Color(0xFF00695C),
  Color(0xFFD84315),
  Color(0xFF1565C0),
  Color(0xFF558B2F),
  Color(0xFFAD1457),
  Color(0xFF4527A0),
  Color(0xFF00838F),
];

/// Two-step, friendly player setup:
///   Step 1 — pick who is playing.
///   Step 2 — (optional) lock doubles partners: tap two players to pair them,
///            or let the app auto-suggest balanced pairs.
class AssignPlayersPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const AssignPlayersPage({super.key, required this.session});

  @override
  ConsumerState<AssignPlayersPage> createState() => _AssignPlayersPageState();
}

class _AssignPlayersPageState extends ConsumerState<AssignPlayersPage> {
  final searchController = TextEditingController();
  final selectedPlayers = <String>{};

  /// Symmetric map of locked doubles partners (a -> b and b -> a).
  final Map<String, String> partnerOf = {};

  /// The first player tapped while forming a pair, waiting for their partner.
  String? pendingPairFirst;

  String search = '';
  bool saving = false;

  /// 0 = choose players, 1 = pair partners.
  int step = 0;

  int get maxPlayers => widget.session.maxPlayers;
  int get minPlayers => 4;
  bool get isDoubles => !widget.session.isSingles;
  bool get canSave =>
      selectedPlayers.length >= minPlayers &&
      selectedPlayers.length <= maxPlayers &&
      !saving;
  bool get exceedsMax => selectedPlayers.length > maxPlayers;

  @override
  void initState() {
    super.initState();
    // Refresh who's busy elsewhere each time this screen opens.
    Future.microtask(() => ref.invalidate(busyResourcesProvider));
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ---- Step 1: player selection -------------------------------------------

  void _togglePlayer(String id, bool? value) {
    setState(() {
      if (value == true) {
        if (selectedPlayers.length < maxPlayers) {
          selectedPlayers.add(id);
        }
      } else {
        selectedPlayers.remove(id);
        _unpair(id); // dropping a player also breaks their pair
      }
    });
  }

  // ---- Step 2: partner pairing --------------------------------------------

  void _unpair(String id) {
    final partner = partnerOf.remove(id);
    if (partner != null) partnerOf.remove(partner);
    if (pendingPairFirst == id) pendingPairFirst = null;
  }

  void _onPairTap(String id) {
    setState(() {
      // Tapping an already-paired player unlinks them.
      if (partnerOf.containsKey(id)) {
        _unpair(id);
        return;
      }

      if (pendingPairFirst == null) {
        pendingPairFirst = id; // first half of a new pair
      } else if (pendingPairFirst == id) {
        pendingPairFirst = null; // tapped the same one again -> cancel
      } else {
        // Second half — lock the pair symmetrically.
        partnerOf[pendingPairFirst!] = id;
        partnerOf[id] = pendingPairFirst!;
        pendingPairFirst = null;
      }
    });
  }

  void _clearPairs() => setState(() {
        partnerOf.clear();
        pendingPairFirst = null;
      });

  /// Auto-suggest balanced pairs: sort unpaired selected players by skill, then
  /// pair the strongest with the weakest so every locked pair is well balanced.
  void _autoPairBalanced(List<PlayerModel> allPlayers) {
    final byId = {for (final p in allPlayers) p.id: p};
    final unpaired = selectedPlayers
        .where((id) => !partnerOf.containsKey(id))
        .map((id) => byId[id])
        .whereType<PlayerModel>()
        .toList()
      ..sort((a, b) => b.skillLevel.compareTo(a.skillLevel));

    setState(() {
      pendingPairFirst = null;
      var lo = 0;
      var hi = unpaired.length - 1;
      while (lo < hi) {
        final a = unpaired[lo].id;
        final b = unpaired[hi].id;
        partnerOf[a] = b;
        partnerOf[b] = a;
        lo++;
        hi--;
      }
    });
  }

  /// Stable, de-duplicated list of locked pairs for saving/display.
  List<List<String>> _pairsList() {
    final seen = <String>{};
    final pairs = <List<String>>[];
    final ordered = selectedPlayers.toList()..sort();
    for (final id in ordered) {
      final partner = partnerOf[id];
      if (partner == null || seen.contains(id) || seen.contains(partner)) {
        continue;
      }
      seen.add(id);
      seen.add(partner);
      pairs.add([id, partner]);
    }
    return pairs;
  }

  /// Pair index for colour/label ("Pair 1", "Pair 2"…); null if unpaired.
  int? _pairIndex(String id) {
    final pairs = _pairsList();
    for (var i = 0; i < pairs.length; i++) {
      if (pairs[i].contains(id)) return i;
    }
    return null;
  }

  // ---- Save ----------------------------------------------------------------

  Future<void> _save() async {
    if (!canSave || exceedsMax) return;

    setState(() => saving = true);

    try {
      final pairs = isDoubles ? _pairsList() : const <List<String>>[];

      await ref.read(sessionRepositoryProvider).addPlayers(
            widget.session.id,
            selectedPlayers.toList(),
            pairs: pairs,
          );

      ref.invalidate(sessionProvider);
      ref.invalidate(sessionDetailProvider(widget.session.id));

      if (mounted) {
        final pairMsg = pairs.isEmpty ? '' : ' · ${pairs.length} pair(s) locked';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${selectedPlayers.length} players assigned$pairMsg',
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

  // ---- Build ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playerProvider);
    final canPair = isDoubles && selectedPlayers.length >= 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Set up players')),
      body: Column(
        children: [
          SelectionBanner(
            selected: selectedPlayers.length,
            max: maxPlayers,
            min: minPlayers,
            label: 'players',
          ),
          if (isDoubles) _StepTabs(
            step: step,
            pairsEnabled: canPair,
            pairCount: _pairsList().length,
            onChanged: (s) => setState(() {
              step = s;
              pendingPairFirst = null;
            }),
          ),
          Expanded(
            child: players.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetryWidget(
                message: friendlyErrorMessage(e),
                onRetry: () => ref.invalidate(playerProvider),
              ),
              data: (data) => (step == 0 || !isDoubles)
                  ? _buildSelectStep(data)
                  : _buildPairStep(data),
            ),
          ),
          _buildBottomBar(players.valueOrNull ?? const []),
        ],
      ),
    );
  }

  // Step 1 — choose players.
  Widget _buildSelectStep(List<PlayerModel> data) {
    // Players already committed to another ACTIVE session — can't be picked.
    final busy = ref.watch(busyResourcesProvider).valueOrNull?.playerIds ??
        const <String>{};
    final filtered = data
        .where((p) => p.name.toLowerCase().contains(search))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: AppSearchBar(
            controller: searchController,
            hint: 'Search players…',
            onChanged: (v) => setState(() => search = v.toLowerCase()),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const EmptyState(
                  icon: Icons.people_outline,
                  title: 'No players found',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, index) {
                    final player = filtered[index];
                    final selected = selectedPlayers.contains(player.id);
                    final atMax = selectedPlayers.length >= maxPlayers;
                    final inUse = busy.contains(player.id);
                    final disabled = inUse || (!selected && atMax);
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
                          secondary: _Avatar(
                            name: player.name,
                            color: color,
                          ),
                          title: Text(
                            player.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: inUse
                              ? const Text(
                                  'Playing in another live session',
                                  style: TextStyle(color: AppColors.warning),
                                )
                              : Text(
                                  '${skillLabel(player.skillLevel)} · ${player.gamesPlayed} games played',
                                ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Step 2 — lock doubles partners.
  Widget _buildPairStep(List<PlayerModel> data) {
    final byId = {for (final p in data) p.id: p};
    final chosen = selectedPlayers
        .map((id) => byId[id])
        .whereType<PlayerModel>()
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      children: [
        InfoBanner(
          message: pendingPairFirst == null
              ? 'Tap two players to lock them as doubles partners. They\'ll always play on the same team. Pairing is optional.'
              : 'Now tap this player\'s partner. Tap the highlighted player again to cancel.',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _autoPairBalanced(data),
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Auto-pair (balanced)'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: partnerOf.isEmpty ? null : _clearPairs,
              icon: const Icon(Icons.link_off, size: 18),
              label: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...chosen.map((p) {
          final pairIdx = _pairIndex(p.id);
          final isPending = pendingPairFirst == p.id;
          final partner = partnerOf[p.id];
          final partnerName = partner == null ? null : byId[partner]?.name;
          return _PairablePlayerTile(
            player: p,
            pairIndex: pairIdx,
            partnerName: partnerName,
            pending: isPending,
            onTap: () => _onPairTap(p.id),
          );
        }),
      ],
    );
  }

  Widget _buildBottomBar(List<PlayerModel> data) {
    final canPair = isDoubles && selectedPlayers.length >= 2;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: SafeArea(
        top: false,
        child: (step == 0 && canPair)
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: canSave ? _save : null,
                      child: const Text('Skip pairing & save'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Next: pair partners',
                      icon: Icons.arrow_forward,
                      onPressed: canSave
                          ? () => setState(() => step = 1)
                          : null,
                    ),
                  ),
                ],
              )
            : PrimaryButton(
                label: step == 1 ? 'Save players & pairs' : 'Save players',
                loading: saving,
                onPressed: canSave ? _save : null,
              ),
      ),
    );
  }
}

/// Segmented header switching between the two setup steps.
class _StepTabs extends StatelessWidget {
  final int step;
  final bool pairsEnabled;
  final int pairCount;
  final ValueChanged<int> onChanged;

  const _StepTabs({
    required this.step,
    required this.pairsEnabled,
    required this.pairCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          _tab(label: '1  Players', index: 0, enabled: true),
          const SizedBox(width: 8),
          _tab(
            label: pairCount > 0 ? '2  Partners ($pairCount)' : '2  Partners',
            index: 1,
            enabled: pairsEnabled,
          ),
        ],
      ),
    );
  }

  Widget _tab({
    required String label,
    required int index,
    required bool enabled,
  }) {
    final active = step == index;
    return Expanded(
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Material(
          color: active ? AppColors.primary : AppColors.gray100,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: InkWell(
            onTap: enabled ? () => onChanged(index) : null,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: active ? Colors.white : AppColors.gray600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A selected player shown in the pairing step, tappable to link/unlink.
class _PairablePlayerTile extends StatelessWidget {
  final PlayerModel player;
  final int? pairIndex;
  final String? partnerName;
  final bool pending;
  final VoidCallback onTap;

  const _PairablePlayerTile({
    required this.player,
    required this.pairIndex,
    required this.partnerName,
    required this.pending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final paired = pairIndex != null;
    final pairColor =
        paired ? _pairPalette[pairIndex! % _pairPalette.length] : null;

    final borderColor = pending
        ? AppColors.primary
        : paired
            ? pairColor!
            : AppColors.gray200;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: borderColor,
          width: pending || paired ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _Avatar(
                  name: player.name,
                  color: pairColor ?? playerColor(player.id),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        paired
                            ? '🔗 Partner: $partnerName'
                            : skillLabel(player.skillLevel),
                        style: TextStyle(
                          fontSize: 12,
                          color: paired ? pairColor : AppColors.gray400,
                          fontWeight:
                              paired ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                _trailing(pairColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _trailing(Color? pairColor) {
    if (pending) {
      return Text(
        'Pick partner…',
        style: TextStyle(
          fontSize: 12,
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      );
    }
    if (pairIndex != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: pairColor!.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pair ${pairIndex! + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: pairColor,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.close, size: 14, color: pairColor),
          ],
        ),
      );
    }
    return const Icon(Icons.add_link, color: AppColors.gray300);
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final Color color;

  const _Avatar({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: color,
      child: Text(
        playerInitials(name),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}
