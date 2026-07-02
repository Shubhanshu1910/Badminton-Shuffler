import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/match_duration_selector.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/session_model.dart';
import '../providers/game_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/court_match_card.dart';
import 'live_match_page.dart';

class MatchPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const MatchPage({super.key, required this.session});

  @override
  ConsumerState<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends ConsumerState<MatchPage> {
  bool starting = false;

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
                ...round.matches.map(
                  (match) => CourtMatchCard(match: match),
                ),
                const SizedBox(height: 8),
                QueueSection(
                  players: round.waitingPlayers,
                  waitingCount: round.waitingCount,
                ),
                const SizedBox(height: 24),
                MatchDurationSelector(
                  selected: duration,
                  onChanged: (d) => ref
                      .read(sessionMatchDurationProvider(sessionId).notifier)
                      .state = d,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: matchStarted ? 'Resume Live Match' : '▶ Start Match',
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

  Future<void> _resumeLive(String sessionId, Duration duration) async {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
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
          MaterialPageRoute(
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
