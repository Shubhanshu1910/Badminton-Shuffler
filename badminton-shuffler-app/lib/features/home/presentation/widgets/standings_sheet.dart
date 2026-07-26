import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../data/models/leaderboard_entry.dart';
import '../pages/player_statistics_page.dart';
import '../providers/session_provider.dart';

/// Two lenses on the same data. WINS is competitive; FAIRNESS answers the
/// question only this app can — "is the rotation actually fair?".
enum _Lens { wins, fairness }

/// A dark, draggable "Standings" sheet designed to slide over the Live console
/// without leaving the court. Open it with [show].
class StandingsSheet extends ConsumerStatefulWidget {
  final String sessionId;

  const StandingsSheet({super.key, required this.sessionId});

  /// Present as a modal bottom sheet over the arena canvas.
  static Future<void> show(BuildContext context, String sessionId) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StandingsSheet(sessionId: sessionId),
    );
  }

  @override
  ConsumerState<StandingsSheet> createState() => _StandingsSheetState();
}

class _StandingsSheetState extends ConsumerState<StandingsSheet> {
  _Lens _lens = _Lens.wins;

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(leaderboardProvider(widget.sessionId));

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.arenaBg,
            border: Border(top: BorderSide(color: AppColors.arenaBorder)),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            children: [
              _grabber(),
              _headerRow(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Tap a player for stats, shot profile & coaching',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.arenaTextDim,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: board.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        friendlyErrorMessage(e),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.arenaTextDim),
                      ),
                    ),
                  ),
                  data: (entries) => _list(entries, scrollController),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _grabber() {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.arenaBorder,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _headerRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Text(
            'Standings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.arenaText,
            ),
          ),
          const Spacer(),
          _LensToggle(
            lens: _lens,
            onChanged: (l) => setState(() => _lens = l),
          ),
        ],
      ),
    );
  }

  /// Close the sheet and open the player's full stats + shot profile.
  void _openPlayer(LeaderboardEntry e) {
    Navigator.of(context).pop(); // dismiss the sheet
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => PlayerStatisticsPage(
          sessionId: widget.sessionId,
          playerId: e.playerId,
          playerName: e.name,
        ),
      ),
    );
  }

  Widget _tappable({required LeaderboardEntry entry, required Widget child}) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      onTap: () => _openPlayer(entry),
      child: child,
    );
  }

  Widget _list(List<LeaderboardEntry> entries, ScrollController controller) {
    if (entries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No results yet — play a match to build standings.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.arenaTextDim),
          ),
        ),
      );
    }

    if (_lens == _Lens.wins) {
      return ListView.separated(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) =>
            _tappable(entry: entries[i], child: _WinsRow(entry: entries[i])),
      );
    }

    // FAIRNESS lens: re-rank by games played (fewest first = needs a game),
    // draw played/waited bars, flag anyone trailing the busiest player by ≥2.
    final sorted = [...entries]
      ..sort((a, b) => a.matchesPlayed.compareTo(b.matchesPlayed));
    final maxPlayed = entries.fold<int>(
        0, (m, e) => e.matchesPlayed > m ? e.matchesPlayed : m);
    final maxWaited = entries.fold<int>(
        0, (m, e) => e.roundsRested > m ? e.roundsRested : m);

    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _tappable(
        entry: sorted[i],
        child: _FairnessRow(
          entry: sorted[i],
          maxPlayed: maxPlayed,
          maxWaited: maxWaited,
          underPlayed: maxPlayed - sorted[i].matchesPlayed >= 2,
        ),
      ),
    );
  }
}

class _LensToggle extends StatelessWidget {
  final _Lens lens;
  final ValueChanged<_Lens> onChanged;

  const _LensToggle({required this.lens, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.arenaBorder),
      ),
      child: Row(
        children: [
          _seg('Wins', _Lens.wins),
          _seg('Fairness', _Lens.fairness),
        ],
      ),
    );
  }

  Widget _seg(String label, _Lens value) {
    final active = lens == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.arenaTextDim,
          ),
        ),
      ),
    );
  }
}

class _WinsRow extends StatelessWidget {
  final LeaderboardEntry entry;
  const _WinsRow({required this.entry});

  String get _medal {
    switch (entry.rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '${entry.rank}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.arenaBorder),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              _medal,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.arenaText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 15,
            backgroundColor: playerColor(entry.playerId),
            child: Text(
              playerInitials(entry.name),
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.arenaText,
                  ),
                ),
                Text(
                  '${entry.matchesPlayed} played · ${entry.matchesWon}W / ${entry.matchesLost}L'
                  '${entry.currentStreak > 1 ? ' · 🔥${entry.currentStreak}' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.arenaTextDim,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${entry.winPct.toStringAsFixed(entry.winPct % 1 == 0 ? 0 : 1)}%',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FairnessRow extends StatelessWidget {
  final LeaderboardEntry entry;
  final int maxPlayed;
  final int maxWaited;
  final bool underPlayed;

  const _FairnessRow({
    required this.entry,
    required this.maxPlayed,
    required this.maxWaited,
    required this.underPlayed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: underPlayed
              ? AppColors.statusWaiting.withValues(alpha: 0.6)
              : AppColors.arenaBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: playerColor(entry.playerId),
                child: Text(
                  playerInitials(entry.name),
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                entry.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.arenaText,
                ),
              ),
              const Spacer(),
              if (underPlayed)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.statusWaiting.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '⚠ under-played',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.statusWaiting,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _bar(
            label: 'PLAYED',
            value: entry.matchesPlayed,
            max: maxPlayed,
            color: AppColors.statusPlaying,
          ),
          const SizedBox(height: 6),
          _bar(
            label: 'WAITED',
            value: entry.roundsRested,
            max: maxWaited,
            color: AppColors.waitHeat(entry.roundsRested),
          ),
        ],
      ),
    );
  }

  Widget _bar({
    required String label,
    required int value,
    required int max,
    required Color color,
  }) {
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.arenaTextDim,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 10, color: AppColors.arenaSurfaceHi),
                FractionallySizedBox(
                  widthFactor: fraction == 0 ? 0.02 : fraction,
                  child: Container(height: 10, color: color),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 22,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.arenaText,
            ),
          ),
        ),
      ],
    );
  }
}
