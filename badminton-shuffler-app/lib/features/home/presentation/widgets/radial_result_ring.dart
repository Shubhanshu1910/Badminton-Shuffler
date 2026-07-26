import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';

/// The "Radial Result" — a tap-to-score alternative to swiping, anchored on the
/// court. Two big half-panels (orange = Team A won, sky = Team B won) flank the
/// court's players. One tap picks the winner. Tapping the backdrop cancels.
///
/// Present with [show]; resolves to a [RingResult] (winner + optional score),
/// or null if dismissed without a choice.
class RingResult {
  final int team;
  final int? scoreA;
  final int? scoreB;
  const RingResult(this.team, {this.scoreA, this.scoreB});
}

class RadialResultRing extends StatefulWidget {
  final MatchModel match;

  const RadialResultRing({super.key, required this.match});

  /// Present as a translucent full-screen overlay with a scale/fade entrance.
  static Future<RingResult?> show(BuildContext context, MatchModel match) {
    return Navigator.of(context).push<RingResult>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (_, __, ___) => RadialResultRing(match: match),
        transitionsBuilder: (context, anim, _, child) {
          final reduce =
              MediaQuery.maybeOf(context)?.disableAnimations ?? false;
          if (reduce) return child;
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  State<RadialResultRing> createState() => _RadialResultRingState();
}

class _RadialResultRingState extends State<RadialResultRing> {
  int? _pressed;

  // Optional exact score (off by default to keep 1-tap flow fast).
  bool _scoreOpen = false;
  int _scoreA = 0;
  int _scoreB = 0;

  void _pick(int team) {
    HapticFeedback.mediumImpact();
    // Only attach a score if the coordinator opened + entered one.
    final hasScore = _scoreOpen && (_scoreA > 0 || _scoreB > 0);
    Navigator.of(context).pop(
      RingResult(
        team,
        scoreA: hasScore ? _scoreA : null,
        scoreB: hasScore ? _scoreB : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return Scaffold(
      backgroundColor: Colors.transparent,
      // Tap outside the card cancels.
      body: GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        child: Center(
          child: GestureDetector(
            onTap: () {}, // absorb taps on the card itself
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.arenaSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.arenaBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 40,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'COURT ${m.courtNumber}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: AppColors.arenaTextDim,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Who won?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.arenaText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _WinHalf(
                            team: 1,
                            players: m.teamA,
                            pressed: _pressed == 1,
                            onDown: () => setState(() => _pressed = 1),
                            onCancel: () => setState(() => _pressed = null),
                            onTap: () => _pick(1),
                          ),
                        ),
                        const _CenterVs(),
                        Expanded(
                          child: _WinHalf(
                            team: 2,
                            players: m.teamB,
                            pressed: _pressed == 2,
                            onDown: () => setState(() => _pressed = 2),
                            onCancel: () => setState(() => _pressed = null),
                            onTap: () => _pick(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Optional exact score — collapsed by default for speed.
                  if (!_scoreOpen)
                    TextButton.icon(
                      onPressed: () => setState(() => _scoreOpen = true),
                      icon: const Icon(Icons.add, size: 16),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.arenaTextDim,
                      ),
                      label: const Text('Add exact score (optional)'),
                    )
                  else
                    _ScoreRow(
                      scoreA: _scoreA,
                      scoreB: _scoreB,
                      onA: (v) => setState(() => _scoreA = v),
                      onB: (v) => setState(() => _scoreB = v),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: AppColors.arenaTextDim),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One tappable half — the whole panel is the target (huge hit area).
class _WinHalf extends StatelessWidget {
  final int team;
  final List<PlayerMatchModel> players;
  final bool pressed;
  final VoidCallback onDown;
  final VoidCallback onCancel;
  final VoidCallback onTap;

  const _WinHalf({
    required this.team,
    required this.players,
    required this.pressed,
    required this.onDown,
    required this.onCancel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.teamColor(team);
    return GestureDetector(
      onTapDown: (_) => onDown(),
      onTapUp: (_) => onTap(),
      onTapCancel: onCancel,
      child: AnimatedScale(
        scale: pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 150,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: pressed ? 0.32 : 0.16),
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: color, width: 2),
          ),
          child: Column(
            children: [
              Icon(Icons.emoji_events, color: color, size: 26),
              const SizedBox(height: 6),
              Text(
                team == 1 ? 'TEAM A' : 'TEAM B',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: color,
                ),
              ),
              const SizedBox(height: 10),
              ...players.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: playerColor(p.id),
                        child: Text(
                          playerInitials(p.name),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.arenaText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${team == 1 ? 'A' : 'B'} won',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two compact steppers for the optional A / B exact score.
class _ScoreRow extends StatelessWidget {
  final int scoreA;
  final int scoreB;
  final ValueChanged<int> onA;
  final ValueChanged<int> onB;

  const _ScoreRow({
    required this.scoreA,
    required this.scoreB,
    required this.onA,
    required this.onB,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _stepper('A', scoreA, AppColors.teamA, onA),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text('–',
                style: TextStyle(
                    color: AppColors.arenaTextDim,
                    fontWeight: FontWeight.w800)),
          ),
          _stepper('B', scoreB, AppColors.teamB, onB),
        ],
      ),
    );
  }

  Widget _stepper(String label, int value, Color color, ValueChanged<int> on) {
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value > 0 ? () => on(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline,
              color: AppColors.arenaTextDim, size: 20),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value < 40 ? () => on(value + 1) : null,
          icon: Icon(Icons.add_circle_outline, color: color, size: 20),
        ),
      ],
    );
  }
}

class _CenterVs extends StatelessWidget {
  const _CenterVs();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.arenaSurfaceHi,
          shape: BoxShape.circle,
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
