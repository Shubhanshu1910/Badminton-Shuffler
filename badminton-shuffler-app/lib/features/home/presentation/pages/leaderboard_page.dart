import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../providers/session_provider.dart';
import 'player_statistics_page.dart';

class LeaderboardPage extends ConsumerWidget {
  final String sessionId;

  const LeaderboardPage({super.key, required this.sessionId});

  static const _sorts = [
    ('wins', 'Wins'),
    ('winPct', 'Win %'),
    ('points', 'Points'),
    ('played', 'Played'),
  ];

  Future<void> _shareSummary(BuildContext context, WidgetRef ref) async {
    try {
      final summary =
          await ref.read(sessionRepositoryProvider).getSummary(sessionId);
      final text = summary['shareText'] as String? ?? 'Badminton session';
      await Share.share(text, subject: summary['title'] as String?);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider(sessionId));
    final sort = ref.watch(leaderboardSortProvider(sessionId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share results',
            onPressed: () => _shareSummary(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: _sorts.map((s) {
                final selected = sort == s.$1;
                return ChoiceChip(
                  label: Text(s.$2),
                  selected: selected,
                  onSelected: (_) => ref
                      .read(leaderboardSortProvider(sessionId).notifier)
                      .state = s.$1,
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: board.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetryWidget(
                message: friendlyErrorMessage(e),
                onRetry: () => ref.invalidate(leaderboardProvider(sessionId)),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return const EmptyState(
                    icon: Icons.leaderboard,
                    title: 'No results yet',
                    subtitle: 'Play some matches to build the leaderboard',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(leaderboardProvider(sessionId)),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final e = entries[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.push(
                          context,
                          AppPageRoute(
                            builder: (_) => PlayerStatisticsPage(
                              sessionId: sessionId,
                              playerId: e.playerId,
                              playerName: e.name,
                            ),
                          ),
                        ),
                        child: _LeaderboardRow(
                          rank: e.rank,
                          name: e.name,
                          playerId: e.playerId,
                          played: e.matchesPlayed,
                          won: e.matchesWon,
                          lost: e.matchesLost,
                          winPct: e.winPct,
                          streak: e.currentStreak,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final String name;
  final String playerId;
  final int played;
  final int won;
  final int lost;
  final double winPct;
  final int streak;

  const _LeaderboardRow({
    required this.rank,
    required this.name,
    required this.playerId,
    required this.played,
    required this.won,
    required this.lost,
    required this.winPct,
    required this.streak,
  });

  String get _medal {
    switch (rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '$rank';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              _medal,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: playerColor(playerId),
            child: Text(
              playerInitials(name),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.gray800,
                  ),
                ),
                Text(
                  '$played played · $won W / $lost L'
                  '${streak > 1 ? ' · 🔥$streak' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.gray500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${winPct.toStringAsFixed(winPct % 1 == 0 ? 0 : 1)}%',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
