import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';

/// A court's new matchup plus whether either team is a repeat pairing.
class RevealMatch {
  final MatchModel match;

  /// True if teamA / teamB have already partnered earlier this session.
  final bool teamARepeat;
  final bool teamBRepeat;

  const RevealMatch({
    required this.match,
    this.teamARepeat = false,
    this.teamBRepeat = false,
  });

  bool get anyRepeat => teamARepeat || teamBRepeat;
}

/// The "Reveal" — a choreographed full-screen overlay shown when a new round is
/// generated. It narrates what changed so the coordinator can trust the shuffle
/// and shout names, flags stale (repeat) pairings, previews who's coming in,
/// and offers a short Undo window that reshuffles.
class RotationReveal extends StatefulWidget {
  final int roundNumber;
  final List<RevealMatch> matches;
  final List<PlayerMatchModel> nextUp;

  /// Called when the coordinator taps Undo (reshuffle this round).
  final VoidCallback onReshuffle;

  /// Called when the reveal is dismissed (timer elapsed or tapped Continue).
  final VoidCallback onDismiss;

  final Duration autoDismiss;

  const RotationReveal({
    super.key,
    required this.roundNumber,
    required this.matches,
    required this.nextUp,
    required this.onReshuffle,
    required this.onDismiss,
    this.autoDismiss = const Duration(milliseconds: 4000),
  });

  @override
  State<RotationReveal> createState() => _RotationRevealState();
}

class _RotationRevealState extends State<RotationReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.autoDismiss,
  );

  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    final reduce = WidgetsBinding
            .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (reduce) {
      // Skip the auto-timer entirely; coordinator dismisses manually.
      return;
    }
    _countdown.forward().whenComplete(() {
      if (mounted && !_dismissed) _dismiss();
    });
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onDismiss();
  }

  void _reshuffle() {
    if (_dismissed) return;
    _dismissed = true;
    _countdown.stop();
    widget.onReshuffle();
  }

  @override
  Widget build(BuildContext context) {
    final repeatCount = widget.matches.where((m) => m.anyRepeat).length;

    return Material(
      color: AppColors.arenaBg.withValues(alpha: 0.97),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeSlideIn(
                child: Row(
                  children: [
                    Icon(Icons.autorenew,
                        color: AppColors.primary, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'ROUND ${widget.roundNumber}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.arenaText,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'new matchups',
                        style: TextStyle(
                            color: AppColors.arenaTextDim, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              if (repeatCount > 0) ...[
                const SizedBox(height: 10),
                FadeSlideIn(
                  delay: AppMotion.stagger,
                  child: _RepeatBanner(count: repeatCount),
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    ...staggeredColumn(
                      [
                        for (final rm in widget.matches) _RevealCard(rm: rm),
                      ],
                      initialDelay: AppMotion.stagger,
                    ),
                    if (widget.nextUp.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        delay: AppMotion.stagger * 3,
                        child: _NextUp(players: widget.nextUp),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _reshuffle,
            icon: const Icon(Icons.shuffle, size: 18),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.arenaText,
              side: const BorderSide(color: AppColors.arenaBorder),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            label: const Text('Reshuffle'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: _dismiss,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Continue',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                // Shrinking-dot countdown ring.
                AnimatedBuilder(
                  animation: _countdown,
                  builder: (context, _) {
                    final remaining = _countdown.isAnimating ||
                            _countdown.value > 0
                        ? (1 - _countdown.value)
                        : 1.0;
                    return SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        value: remaining,
                        strokeWidth: 2,
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RepeatBanner extends StatelessWidget {
  final int count;
  const _RepeatBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.statusWaiting.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.statusWaiting.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.autorenew, size: 16, color: AppColors.statusWaiting),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$count repeat pairing${count == 1 ? '' : 's'} — reshuffle for fresh teams?',
              style: const TextStyle(
                color: AppColors.statusWaiting,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RevealCard extends StatelessWidget {
  final RevealMatch rm;
  const _RevealCard({required this.rm});

  @override
  Widget build(BuildContext context) {
    final m = rm.match;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.arenaBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'COURT ${m.courtNumber}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: AppColors.arenaTextDim,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TeamLine(
                  players: m.teamA,
                  team: 1,
                  repeat: rm.teamARepeat,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('vs',
                    style: TextStyle(
                        color: AppColors.arenaTextDim,
                        fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: _TeamLine(
                  players: m.teamB,
                  team: 2,
                  repeat: rm.teamBRepeat,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamLine extends StatelessWidget {
  final List<PlayerMatchModel> players;
  final int team;
  final bool repeat;

  const _TeamLine({
    required this.players,
    required this.team,
    required this.repeat,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.teamColor(team);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
                width: 7,
                height: 7,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            // Freshness flag: ✦ new pairing vs ⟳ repeat.
            Icon(
              repeat ? Icons.autorenew : Icons.auto_awesome,
              size: 12,
              color: repeat ? AppColors.statusWaiting : color,
            ),
            const SizedBox(width: 3),
            Text(
              repeat ? 'REPEAT' : 'FRESH',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: repeat ? AppColors.statusWaiting : color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...players.map(
          (p) => Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.arenaText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NextUp extends StatelessWidget {
  final List<PlayerMatchModel> players;
  const _NextUp({required this.players});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.teamB.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'COMING UP · rested, play next',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.teamB,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in players)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: playerColor(p.id),
                      child: Text(
                        playerInitials(p.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.arenaText,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
