import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';

/// The hero of the Live console: one badminton court, rendered like a
/// scoreboard panel on the dark "arena" canvas.
///
/// Interaction model (the whole point of the redesign):
///   • Swipe LEFT  → Team A (orange) won.
///   • Swipe RIGHT → Team B (sky) won.
///   • Long-press  → protected options (end without result / edit / rematch).
///
/// Swiping shows a live coloured trail + WON badge in the winner's direction so
/// the gesture is unmistakable before the coordinator commits.
class CourtBlock extends StatefulWidget {
  final MatchModel match;

  /// Wall-clock time this court's current match started (for the count-up
  /// timer). Null → timer hidden (e.g. pending / not started).
  final DateTime? startedAt;

  /// True once this court has been scored this round (locks gestures, dims).
  final bool ended;

  /// team is 1 (A) or 2 (B).
  final void Function(int team) onWinner;
  final VoidCallback? onLongPressOptions;

  /// Tap the court (not swipe) — opens the radial result ring / keypad.
  final VoidCallback? onTap;

  const CourtBlock({
    super.key,
    required this.match,
    required this.onWinner,
    this.startedAt,
    this.ended = false,
    this.onLongPressOptions,
    this.onTap,
  });

  @override
  State<CourtBlock> createState() => _CourtBlockState();
}

class _CourtBlockState extends State<CourtBlock> {
  // Horizontal drag offset while swiping; negative = toward A, positive = B.
  double _drag = 0;

  // Distance (px) to commit a winner.
  static const double _threshold = 90;

  bool get _interactive => !widget.ended;

  int? get _pendingWinner {
    if (_drag <= -_threshold) return 1; // swiped left → A
    if (_drag >= _threshold) return 2; // swiped right → B
    return null;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!_interactive) return;
    setState(() {
      _drag = (_drag + d.delta.dx).clamp(-160.0, 160.0);
    });
    // Light tick as the coordinator crosses the commit threshold.
    if (_pendingWinner != null) HapticFeedback.selectionClick();
  }

  void _onDragEnd(DragEndDetails _) {
    final winner = _pendingWinner;
    if (winner != null) {
      HapticFeedback.mediumImpact();
      widget.onWinner(winner);
    }
    setState(() => _drag = 0);
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final pending = _pendingWinner;

    // The block slides slightly toward the intended winner while dragging.
    final slide = reduce ? 0.0 : _drag * 0.35;

    return GestureDetector(
      onTap: _interactive ? widget.onTap : null,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onLongPress: _interactive ? widget.onLongPressOptions : null,
      child: Stack(
        children: [
          // Coloured trail that grows behind the card in the swipe direction.
          Positioned.fill(child: _SwipeTrail(drag: _drag, pending: pending)),
          Transform.translate(
            offset: Offset(slide, 0),
            child: Opacity(
              opacity: widget.ended ? 0.5 : 1,
              child: _card(match, pending),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(MatchModel match, int? pending) {
    final ringColor = widget.ended
        ? AppColors.statusPlaying
        : AppColors.statusPlaying;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: pending != null
              ? AppColors.teamColor(pending)
              : AppColors.arenaBorder,
          width: pending != null ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(match, ringColor),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _TeamPanel(
                    team: 1,
                    players: match.teamA,
                    highlighted: pending == 1,
                  ),
                ),
                const _VsPill(),
                Expanded(
                  child: _TeamPanel(
                    team: 2,
                    players: match.teamB,
                    highlighted: pending == 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _hint(),
          ],
        ),
      ),
    );
  }

  Widget _header(MatchModel match, Color ringColor) {
    return Row(
      children: [
        // Status ring dot.
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: widget.ended ? AppColors.statusPlaying : ringColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: ringColor.withValues(alpha: 0.6), blurRadius: 8),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'COURT ${match.courtNumber}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: AppColors.arenaText,
          ),
        ),
        const Spacer(),
        if (widget.ended)
          _tag('SCORED ✓', AppColors.statusPlaying)
        else if (widget.startedAt != null)
          _CountUpTimer(since: widget.startedAt!),
      ],
    );
  }

  Widget _hint() {
    if (widget.ended) {
      return const Text(
        'Scored — next rotation coming up',
        style: TextStyle(fontSize: 11, color: AppColors.arenaTextDim),
      );
    }
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.chevron_left, size: 14, color: AppColors.teamA),
        Text(
          'swipe · A won',
          style: TextStyle(fontSize: 11, color: AppColors.teamA),
        ),
        Text(
          '  ·  tap to pick  ·  ',
          style: TextStyle(fontSize: 11, color: AppColors.arenaTextDim),
        ),
        Text(
          'B won · swipe',
          style: TextStyle(fontSize: 11, color: AppColors.teamB),
        ),
        Icon(Icons.chevron_right, size: 14, color: AppColors.teamB),
      ],
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

/// The coloured "who won" trail that appears under the card while swiping.
class _SwipeTrail extends StatelessWidget {
  final double drag;
  final int? pending;

  const _SwipeTrail({required this.drag, required this.pending});

  @override
  Widget build(BuildContext context) {
    if (drag == 0) return const SizedBox.shrink();
    final toA = drag < 0;
    final color = AppColors.teamColor(toA ? 1 : 2);
    final intensity = (drag.abs() / 160).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      alignment: toA ? Alignment.centerLeft : Alignment.centerRight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        gradient: LinearGradient(
          begin: toA ? Alignment.centerLeft : Alignment.centerRight,
          end: toA ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            color.withValues(alpha: 0.35 * intensity),
            color.withValues(alpha: 0),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Opacity(
          opacity: pending != null ? 1 : intensity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                '${toA ? 'A' : 'B'} WON',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One team's panel (orange for A, sky for B).
class _TeamPanel extends StatelessWidget {
  final int team;
  final List<PlayerMatchModel> players;
  final bool highlighted;

  const _TeamPanel({
    required this.team,
    required this.players,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.teamColor(team);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlighted
            ? color.withValues(alpha: 0.18)
            : AppColors.arenaSurfaceHi,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: highlighted ? color : AppColors.arenaBorder,
          width: highlighted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(
                color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(
                team == 1 ? 'TEAM A' : 'TEAM B',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...players.map((p) => _playerRow(p)),
        ],
      ),
    );
  }

  Widget _playerRow(PlayerMatchModel p) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: playerColor(p.id),
            child: Text(
              playerInitials(p.name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.arenaText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VsPill extends StatelessWidget {
  const _VsPill();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.arenaSurfaceHi,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.arenaBorder),
        ),
        child: const Text(
          'VS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.arenaTextDim,
          ),
        ),
      ),
    );
  }
}

/// A count-up timer showing how long this court has been playing.
class _CountUpTimer extends StatefulWidget {
  final DateTime since;
  const _CountUpTimer({required this.since});

  @override
  State<_CountUpTimer> createState() => _CountUpTimerState();
}

class _CountUpTimerState extends State<_CountUpTimer> {
  late final Stream<int> _tick = Stream.periodic(
    const Duration(seconds: 1),
    (i) => i,
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _tick,
      builder: (context, _) {
        final elapsed = DateTime.now().difference(widget.since);
        final m = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
        final s = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
        return Row(
          children: [
            const Icon(Icons.timer_outlined,
                size: 13, color: AppColors.arenaTextDim),
            const SizedBox(width: 4),
            Text(
              '$m:$s',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.arenaTextDim,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        );
      },
    );
  }
}
