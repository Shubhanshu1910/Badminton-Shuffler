import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/match_duration_selector.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/session_model.dart';
import '../providers/game_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/court_match_card.dart';
import 'leaderboard_page.dart';
import 'live_match_page.dart';
import 'manual_teams_page.dart';

class MatchPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const MatchPage({super.key, required this.session});

  @override
  ConsumerState<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends ConsumerState<MatchPage> {
  bool starting = false;
  bool shuffling = false;

  @override
  Widget build(BuildContext context) {
    final sessionId = widget.session.id;
    final roundAsync = ref.watch(currentRoundProvider(sessionId));
    final matchStarted = ref.watch(matchStartedProvider(sessionId));
    final duration = ref.watch(sessionMatchDurationProvider(sessionId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Generate match'),
            Text(
              'Round ${widget.session.currentRound > 0 ? widget.session.currentRound : 1}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.gray400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.leaderboard),
            tooltip: 'Leaderboard',
            onPressed: () => Navigator.push(
              context,
              AppPageRoute(
                builder: (_) => LeaderboardPage(sessionId: widget.session.id),
              ),
            ),
          ),
        ],
      ),
      body: roundAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () =>
              ref.read(currentRoundProvider(sessionId).notifier).refreshRound(),
        ),
        data: (round) {
          if (round == null) {
            return EmptyState(
              icon: Icons.sports_tennis,
              title: 'No round available yet',
              subtitle: matchStarted
                  ? 'Waiting for next round…'
                  : 'Start the session to generate the first round',
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(currentRoundProvider(sessionId).notifier).refreshRound(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Shuffled fairly · Round ${round.round.roundNumber}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.gray400,
                  ),
                ),
                const SizedBox(height: 16),
                ...staggeredColumn([
                  for (final match in round.matches)
                    CourtMatchCard(match: match),
                ]),
                const SizedBox(height: 8),
                QueueSection(
                  players: round.waitingPlayers,
                  waitingCount: round.waitingCount,
                  onPlayerTap: matchStarted
                      ? null
                      : (p) => _changeAvailability(sessionId, p.id, p.name),
                ),
                const SizedBox(height: 24),
                MatchDurationSelector(
                  selected: duration,
                  onChanged: (d) => ref
                      .read(sessionMatchDurationProvider(sessionId).notifier)
                      .state = d,
                ),
                const SizedBox(height: 20),
                if (!matchStarted) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: shuffling
                              ? null
                              : () => _shuffleAgain(sessionId),
                          icon: shuffling
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.shuffle),
                          label: const Text('Shuffle Again'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickTeams(),
                          icon: const Icon(Icons.group_add),
                          label: const Text('Pick Teams'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                PrimaryButton(
                  label: matchStarted ? 'Resume Live Match' : 'Start Match',
                  icon: Icons.play_arrow,
                  loading: starting,
                  onPressed: matchStarted
                      ? () => _resumeLive(sessionId, duration)
                      : () => _startMatch(sessionId, duration),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _shuffleAgain(String sessionId) async {
    if (shuffling) return;
    setState(() => shuffling = true);
    try {
      await ref.read(currentRoundProvider(sessionId).notifier).reshuffle();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Round reshuffled')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => shuffling = false);
    }
  }

  Future<void> _pickTeams() async {
    await Navigator.push(
      context,
      AppPageRoute(
        builder: (_) => ManualTeamsPage(session: widget.session),
      ),
    );
  }

  Future<void> _changeAvailability(
    String sessionId,
    String playerId,
    String playerName,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                playerName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: AppColors.success),
              title: const Text('Available'),
              onTap: () => Navigator.pop(context, 'AVAILABLE'),
            ),
            ListTile(
              leading: const Icon(Icons.pause_circle, color: AppColors.warning),
              title: const Text('Resting'),
              onTap: () => Navigator.pop(context, 'RESTING'),
            ),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: AppColors.error),
              title: const Text('Left session'),
              onTap: () => Navigator.pop(context, 'LEFT'),
            ),
          ],
        ),
      ),
    );

    if (choice == null) return;

    try {
      await ref
          .read(sessionRepositoryProvider)
          .setPlayerAvailability(sessionId, playerId, choice);
      await ref.read(currentRoundProvider(sessionId).notifier).refreshRound();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _resumeLive(String sessionId, Duration duration) async {
    if (!mounted) return;
    Navigator.push(
      context,
      AppPageRoute(
        builder: (_) => LiveMatchPage(
          session: widget.session,
          matchDuration: duration,
        ),
      ),
    );
  }

  Future<void> _startMatch(String sessionId, Duration duration) async {
    if (starting) return;

    setState(() => starting = true);

    try {
      final gameRepo = ref.read(gameRepositoryProvider);
      final round = ref.read(currentRoundProvider(sessionId)).valueOrNull;

      if (round != null) {
        for (final match in round.matches) {
          try {
            await gameRepo.startGame(match.matchId);
          } catch (_) {
            // Match may already be started — continue
          }
        }
      }

      ref.read(matchStartedProvider(sessionId).notifier).state = true;
      ref.read(endedMatchIdsProvider(sessionId).notifier).state = {};
      // This session is now ACTIVE, so its players/courts are busy elsewhere.
      ref.invalidate(busyResourcesProvider);
      // Anchor the countdown to a fixed end-time so it survives navigation
      // (leaving/returning to the live screen no longer resets the timer).
      ref.read(matchDeadlineProvider(sessionId).notifier).state =
          DateTime.now().add(duration);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Match started · ${duration.inMinutes} min timer',
            ),
          ),
        );
        Navigator.push(
          context,
          AppPageRoute(
            builder: (_) => LiveMatchPage(
              session: widget.session,
              matchDuration: duration,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }
}
