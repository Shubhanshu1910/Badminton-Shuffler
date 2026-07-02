import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';
import '../../data/models/session_model.dart';
import '../providers/game_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/court_match_card.dart';
import 'score_page.dart';

class LiveMatchPage extends ConsumerStatefulWidget {
  final SessionModel session;
  final Duration matchDuration;

  const LiveMatchPage({
    super.key,
    required this.session,
    required this.matchDuration,
  });

  @override
  ConsumerState<LiveMatchPage> createState() => _LiveMatchPageState();
}

class _LiveMatchPageState extends ConsumerState<LiveMatchPage> {
  late Duration _remaining;
  Timer? _timer;

  String get _sessionId => widget.session.id;

  @override
  void initState() {
    super.initState();
    _remaining = widget.matchDuration;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining.inSeconds > 0) {
        setState(() {
          _remaining = _remaining - const Duration(seconds: 1);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerText {
    final m = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _openScore(MatchModel match, {required bool ending}) async {
    if (ending) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('End Court ${match.courtNumber}?'),
          content: const Text(
            'This will end the match on this court and take you to score entry.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('End & Score'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScorePage(match: match)),
    );

    if (result == true && mounted) {
      await ref
          .read(currentRoundProvider(_sessionId).notifier)
          .refreshRound();

      ref.read(endedMatchIdsProvider(_sessionId).notifier).state = {};

      final message = widget.session.isFcfs && ending
          ? 'Court ${match.courtNumber} ended — next group incoming'
          : ending
              ? 'Court ${match.courtNumber} match ended'
              : 'Score saved for Court ${match.courtNumber}';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final roundAsync = ref.watch(currentRoundProvider(_sessionId));
    final endedIds = ref.watch(endedMatchIdsProvider(_sessionId));

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Live match'),
            Text(
              '${widget.matchDuration.inMinutes} min per match',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.liveGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: roundAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () => ref
              .read(currentRoundProvider(_sessionId).notifier)
              .refreshRound(),
        ),
        data: (round) {
          if (round == null) {
            return const Center(
              child: Text(
                'No active round',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return Column(
            children: [
              const SizedBox(height: 8),
              Text(
                _timerText,
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w200,
                  color: Colors.white,
                  letterSpacing: -2,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const Text(
                'TIME REMAINING',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white54,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    ...round.matches.map(
                      (match) => _LiveCourtCard(
                        match: match,
                        isEnded: endedIds.contains(match.matchId) ||
                            match.isCompleted,
                        onEnterScore: () =>
                            _openScore(match, ending: false),
                        onEndMatch: () => _openScore(match, ending: true),
                      ),
                    ),
                    const SizedBox(height: 8),
                    QueueSection(
                      players: round.waitingPlayers,
                      waitingCount: round.waitingCount,
                      darkTheme: true,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveCourtCard extends StatelessWidget {
  final MatchModel match;
  final bool isEnded;
  final VoidCallback onEnterScore;
  final VoidCallback onEndMatch;

  const _LiveCourtCard({
    required this.match,
    required this.isEnded,
    required this.onEnterScore,
    required this.onEndMatch,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnded ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isEnded
                ? AppColors.liveGreen.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '🏸 COURT ${match.courtNumber}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.5),
                    letterSpacing: 0.8,
                  ),
                ),
                if (isEnded) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.liveGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'ENDED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.liveGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _LiveTeam(players: match.teamA)),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                Expanded(child: _LiveTeam(players: match.teamB)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _CourtActionButton(
                  label: 'Enter score',
                  icon: Icons.edit_outlined,
                  onPressed: isEnded ? null : onEnterScore,
                ),
                const SizedBox(width: 10),
                _CourtActionButton(
                  label: 'End match',
                  icon: Icons.stop_circle_outlined,
                  highlighted: true,
                  onPressed: isEnded ? null : onEndMatch,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourtActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool highlighted;

  const _CourtActionButton({
    required this.label,
    required this.icon,
    this.onPressed,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: highlighted
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: highlighted
                    ? Colors.white.withValues(alpha: 0.35)
                    : Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: onPressed == null
                      ? Colors.white38
                      : Colors.white.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: onPressed == null
                          ? Colors.white38
                          : Colors.white.withValues(alpha: 0.85),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveTeam extends StatelessWidget {
  final List<PlayerMatchModel> players;

  const _LiveTeam({required this.players});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: players
            .map(
              (p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: playerColor(p.id),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
