import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';
import '../../data/models/session_model.dart';
import '../../data/models/round_response.dart';
import '../providers/game_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/court_block.dart';
import '../widgets/radial_result_ring.dart';
import '../widgets/rotation_reveal.dart';
import '../widgets/standings_sheet.dart';
import 'score_page.dart';

/// The LIVE console — the centre of gravity of the app.
///
/// One dark "arena" surface: a countdown header, a stack of courts you swipe to
/// record (A won ← / → B won), and a warm-sorted waiting strip. Detailed
/// scoring routes to the keypad; simple scoring is a single swipe + undo.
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
  Duration _remaining = Duration.zero;
  bool _firedTimeUp = false;
  bool _timeUpOpen = false; // guards against duplicate time-up dialogs
  Timer? _timer;

  /// When each court's match started, for the per-court count-up timer.
  final Map<String, DateTime> _courtStart = {};

  /// Every partner pair seen so far this session ("idA|idB", ids sorted), used
  /// to flag repeat pairings in the rotation reveal.
  final Set<String> _seenPairs = {};

  /// Highest round number we've already revealed, so we only reveal on advance.
  int _lastRevealedRound = 0;
  bool _revealPrimed = false;

  /// The reveal currently being shown (null = none).
  _RevealData? _reveal;

  /// A just-recorded result awaiting its 5s undo window (null = none).
  _PendingUndo? _pendingUndo;

  String get _sessionId => widget.session.id;
  bool get _detailed => widget.session.isDetailedScoring;

  static String _pairKey(PlayerMatchModel a, PlayerMatchModel b) {
    final ids = [a.id, b.id]..sort();
    return ids.join('|');
  }

  @override
  void initState() {
    super.initState();
    // Ensure a deadline exists (e.g. if opened via Resume without a fresh
    // start), then derive remaining time from it so the timer is continuous.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(matchDeadlineProvider(_sessionId).notifier);
      if (ref.read(matchDeadlineProvider(_sessionId)) == null) {
        notifier.state = DateTime.now().add(widget.matchDuration);
      }
      _recomputeRemaining();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _recomputeRemaining();
    });
  }

  /// Recompute time-left from the persisted deadline (survives navigation and
  /// self-corrects, so re-entering the screen never resets the clock).
  void _recomputeRemaining() {
    final deadline = ref.read(matchDeadlineProvider(_sessionId));
    final left = deadline == null
        ? widget.matchDuration
        : deadline.difference(DateTime.now());
    final clamped = left.isNegative ? Duration.zero : left;
    if (clamped.inSeconds != _remaining.inSeconds) {
      setState(() => _remaining = clamped);
    }
    if (clamped == Duration.zero && !_firedTimeUp) {
      _firedTimeUp = true;
      HapticFeedback.mediumImpact();
      _promptTimeUp();
    } else if (clamped > Duration.zero) {
      _firedTimeUp = false;
    }
  }

  /// When the timer reaches zero, let the coordinator decide: keep playing
  /// (extend by the same match length) or end the session now.
  Future<void> _promptTimeUp() async {
    if (_timeUpOpen) return;
    _timeUpOpen = true;
    final timeUp = _remaining == Duration.zero;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.arenaSurface,
        title: Row(
          children: [
            Icon(timeUp ? Icons.timer_off_rounded : Icons.timer_outlined,
                color: timeUp ? AppColors.statusDanger : AppColors.primary),
            const SizedBox(width: 10),
            Text(timeUp ? "Time's up" : 'Session timer',
                style: const TextStyle(color: AppColors.arenaText)),
          ],
        ),
        content: Text(
          timeUp
              ? 'The ${widget.matchDuration.inMinutes}-minute timer has finished. '
                  'Keep playing or end the session?'
              : 'Keep playing (restart the ${widget.matchDuration.inMinutes}-minute '
                  'timer) or end the session now?',
          style: const TextStyle(color: AppColors.arenaTextDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'end'),
            child: const Text('End session',
                style: TextStyle(color: AppColors.statusDanger)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(context, 'continue'),
            child: Text(timeUp ? 'Keep playing' : 'Restart timer'),
          ),
        ],
      ),
    );
    _timeUpOpen = false;

    if (choice == 'continue') {
      // Extend the deadline by another full match length from now.
      ref.read(matchDeadlineProvider(_sessionId).notifier).state =
          DateTime.now().add(widget.matchDuration);
      _firedTimeUp = false;
      _recomputeRemaining();
    } else if (choice == 'end') {
      await _endSession();
    }
  }

  Future<void> _endSession() async {
    try {
      await ref.read(sessionRepositoryProvider).endSession(_sessionId);
      ref.read(matchDeadlineProvider(_sessionId).notifier).state = null;
      ref.invalidate(sessionProvider);
      ref.invalidate(sessionDetailProvider(_sessionId));
      ref.invalidate(busyResourcesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session ended')),
        );
        Navigator.of(context).pop(); // leave the live console
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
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

  Color get _timerColor {
    if (_remaining.inSeconds == 0) return AppColors.statusDanger;
    if (_remaining.inSeconds <= 120) return AppColors.statusWaiting;
    return AppColors.arenaText;
  }

  DateTime _startFor(MatchModel m) =>
      _courtStart.putIfAbsent(m.matchId, () => DateTime.now());

  // ── Rotation reveal ─────────────────────────────────────────────────────────

  /// True if a team's two players have already partnered earlier this session.
  bool _isRepeatTeam(List<PlayerMatchModel> team) {
    if (team.length < 2) return false;
    return _seenPairs.contains(_pairKey(team[0], team[1]));
  }

  /// Called when the round number increases. Builds the reveal (flagging repeat
  /// vs fresh pairings) BEFORE recording the new pairs into history.
  void _onRoundAdvanced(RoundResponse round) {
    final matches = <RevealMatch>[
      for (final m in round.matches)
        RevealMatch(
          match: m,
          teamARepeat: _isRepeatTeam(m.teamA),
          teamBRepeat: _isRepeatTeam(m.teamB),
        ),
    ];

    // Record this round's pairs so future rounds can detect repeats.
    for (final m in round.matches) {
      if (m.teamA.length >= 2) _seenPairs.add(_pairKey(m.teamA[0], m.teamA[1]));
      if (m.teamB.length >= 2) _seenPairs.add(_pairKey(m.teamB[0], m.teamB[1]));
    }

    setState(() {
      _reveal = _RevealData(
        roundNumber: round.round.roundNumber,
        matches: matches,
        nextUp: round.waitingPlayers,
      );
    });
  }

  Future<void> _reshuffleFromReveal() async {
    setState(() => _reveal = null);
    try {
      final result =
          await ref.read(currentRoundProvider(_sessionId).notifier).reshuffle();
      // Re-reveal the freshly shuffled round (pairs already recorded above, so
      // this correctly re-flags any that are still repeats).
      if (result != null && mounted) _onRoundAdvanced(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
  }

  // ── Recording a result ────────────────────────────────────────────────────

  /// Simple mode: swipe records the winner immediately (1 gesture), with a 5s
  /// undo. An optional exact score (from the radial ring) flows into stats.
  /// Detailed mode: open the keypad instead.
  Future<void> _recordWinner(MatchModel match, int team,
      {int? scoreA, int? scoreB}) async {
    if (_detailed) {
      _openKeypad(match);
      return;
    }

    final endedIds = ref.read(endedMatchIdsProvider(_sessionId));
    if (endedIds.contains(match.matchId)) return;

    // Optimistically mark ended so the card locks/dims instantly.
    ref.read(endedMatchIdsProvider(_sessionId).notifier).state = {
      ...endedIds,
      match.matchId,
    };

    // Show the corner undo chip with a 5s countdown.
    setState(() {
      _pendingUndo = _PendingUndo(
        match: match,
        team: team,
        deadline: DateTime.now().add(const Duration(seconds: 5)),
      );
    });

    // Commit after the 5s undo window closes (unless undone).
    Future.delayed(const Duration(seconds: 5), () async {
      if (!mounted) return;
      final stillEnded =
          ref.read(endedMatchIdsProvider(_sessionId)).contains(match.matchId);
      if (!stillEnded) return; // undone
      if (mounted && _pendingUndo?.match.matchId == match.matchId) {
        setState(() => _pendingUndo = null);
      }
      await _commitWinner(match, team, scoreA: scoreA, scoreB: scoreB);
    });
  }

  void _undo(String matchId) {
    final ids = {...ref.read(endedMatchIdsProvider(_sessionId))}
      ..remove(matchId);
    ref.read(endedMatchIdsProvider(_sessionId).notifier).state = ids;
    if (_pendingUndo?.match.matchId == matchId) {
      setState(() => _pendingUndo = null);
    }
  }

  Future<void> _commitWinner(MatchModel match, int team,
      {int? scoreA, int? scoreB}) async {
    try {
      final repo = ref.read(gameRepositoryProvider);
      try {
        await repo.startGame(match.matchId);
      } catch (_) {/* already started */}
      // Use the exact score if the coordinator entered one; otherwise a nominal
      // 1-0 to accompany the winner.
      final a = scoreA ?? (team == 1 ? 1 : 0);
      final b = scoreB ?? (team == 2 ? 1 : 0);
      await repo.updateScore(match.matchId, a, b);
      await repo.finishGame(match.matchId, team);
      await ref.read(currentRoundProvider(_sessionId).notifier).refreshRound();
      ref.read(endedMatchIdsProvider(_sessionId).notifier).state = {};
    } catch (e) {
      if (mounted) {
        _undo(match.matchId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
  }

  /// Tapping a court (not swiping): detailed mode → keypad; simple mode →
  /// radial "who won" ring, then the same record + undo path as a swipe.
  Future<void> _tapCourt(MatchModel match) async {
    if (ref.read(endedMatchIdsProvider(_sessionId)).contains(match.matchId)) {
      return;
    }
    if (_detailed) {
      _openKeypad(match);
      return;
    }
    final result = await RadialResultRing.show(context, match);
    if (result != null) {
      _recordWinner(match, result.team,
          scoreA: result.scoreA, scoreB: result.scoreB);
    }
  }

  Future<void> _openKeypad(MatchModel match) async {
    final result = await Navigator.push<bool>(
      context,
      AppPageRoute(
        builder: (_) => ScorePage(match: match, session: widget.session),
      ),
    );
    if (result == true && mounted) {
      await ref.read(currentRoundProvider(_sessionId).notifier).refreshRound();
      ref.read(endedMatchIdsProvider(_sessionId).notifier).state = {};
    }
  }

  Future<void> _courtOptions(MatchModel match) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.arenaSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Court ${match.courtNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.arenaText,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppColors.teamB),
              title: const Text('Enter exact score',
                  style: TextStyle(color: AppColors.arenaText)),
              onTap: () => Navigator.pop(context, 'score'),
            ),
          ],
        ),
      ),
    );

    if (choice == 'score' && mounted) _openKeypad(match);
  }

  void _openStandings() {
    // Refresh so the sheet reflects results recorded this round.
    ref.invalidate(leaderboardProvider(_sessionId));
    StandingsSheet.show(context, _sessionId);
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  /// Detect a round advance from any round payload and prime the reveal.
  void _maybeReveal(RoundResponse? round) {
    if (round == null) return;
    final n = round.round.roundNumber;
    if (!_revealPrimed) {
      // First load: seed history + baseline, don't reveal the round already
      // in progress.
      _revealPrimed = true;
      _lastRevealedRound = n;
      for (final m in round.matches) {
        if (m.teamA.length >= 2) {
          _seenPairs.add(_pairKey(m.teamA[0], m.teamA[1]));
        }
        if (m.teamB.length >= 2) {
          _seenPairs.add(_pairKey(m.teamB[0], m.teamB[1]));
        }
      }
      return;
    }
    if (n > _lastRevealedRound) {
      _lastRevealedRound = n;
      _onRoundAdvanced(round);
    }
  }

  @override
  Widget build(BuildContext context) {
    // React to new rounds pushed by the engine (socket-driven refreshRound).
    ref.listen(currentRoundProvider(_sessionId), (prev, next) {
      final round = next.valueOrNull;
      if (round != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeReveal(round));
      }
    });

    final roundAsync = ref.watch(currentRoundProvider(_sessionId));
    final endedIds = ref.watch(endedMatchIdsProvider(_sessionId));

    return Scaffold(
      backgroundColor: AppColors.arenaBg,
      body: Stack(
        children: [
          SafeArea(
            child: roundAsync.when(
          loading: () => Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                friendlyErrorMessage(e),
                style: const TextStyle(color: AppColors.arenaTextDim),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (round) {
            if (round == null) {
              return const Center(
                child: Text('No active round',
                    style: TextStyle(color: AppColors.arenaTextDim)),
              );
            }
            return Column(
              children: [
                _header(round.round.roundNumber),
                // Live pulse: a flowing accent line reinforces "match is running".
                FlowingAccentLine(color: AppColors.statusPlaying, height: 2),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    children: [
                      ...staggeredColumn([
                        for (final m in round.matches)
                          CourtBlock(
                            match: m,
                            startedAt: _startFor(m),
                            ended: endedIds.contains(m.matchId) ||
                                m.isCompleted,
                            onWinner: (team) => _recordWinner(m, team),
                            onTap: () => _tapCourt(m),
                            onLongPressOptions: () => _courtOptions(m),
                          ),
                      ]),
                      const SizedBox(height: 8),
                      _WaitingStrip(players: round.waitingPlayers),
                    ],
                  ),
                ),
              ],
            );
          },
            ),
          ),
          // Top-right undo chip with a 5s countdown after recording a winner.
          if (_pendingUndo != null)
            Positioned(
              top: 74,
              right: 16,
              child: _UndoChip(
                key: ValueKey(_pendingUndo!.match.matchId),
                pending: _pendingUndo!,
                onUndo: () => _undo(_pendingUndo!.match.matchId),
              ),
            ),
          // Rotation reveal overlay — appears when a new round is generated.
          if (_reveal != null)
            RotationReveal(
              key: ValueKey('reveal-${_reveal!.roundNumber}'),
              roundNumber: _reveal!.roundNumber,
              matches: _reveal!.matches,
              nextUp: _reveal!.nextUp,
              onReshuffle: _reshuffleFromReveal,
              onDismiss: () => setState(() => _reveal = null),
            ),
        ],
      ),
    );
  }

  Widget _header(int roundNumber) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.arenaBorder)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.arenaText),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.arenaText,
                  ),
                ),
                Text(
                  'ROUND $roundNumber · LIVE',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.statusPlaying,
                  ),
                ),
              ],
            ),
          ),
          // Standings — glanceable wins + fairness, without leaving the court.
          IconButton(
            icon: const Icon(Icons.leaderboard_outlined,
                color: AppColors.arenaTextDim),
            tooltip: 'Standings',
            onPressed: _openStandings,
          ),
          // Countdown timer — big, tabular so it never jitters. Tap to end or
          // extend the session at any time (not only when it hits zero).
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _promptTimeUp,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.arenaSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.arenaBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 16, color: _timerColor),
                    const SizedBox(width: 6),
                    Text(
                      _timerText,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _timerColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal strip of waiting players, sorted warmest-first (longest wait).
class _WaitingStrip extends StatelessWidget {
  final List<PlayerMatchModel> players;

  const _WaitingStrip({required this.players});

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        alignment: Alignment.center,
        child: const Text(
          "Everyone's on court 🎉",
          style: TextStyle(color: AppColors.arenaTextDim, fontSize: 13),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.arenaSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.arenaBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_bottom,
                  size: 14, color: AppColors.statusWaiting),
              const SizedBox(width: 6),
              Text(
                'WAITING · ${players.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.statusWaiting,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < players.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    // The queue is already priority-ordered (longest wait
                    // first), so earlier positions get hotter chips.
                    child: _WaitChip(
                      player: players[i],
                      heat: players.length - i,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaitChip extends StatelessWidget {
  final PlayerMatchModel player;
  final int heat;

  const _WaitChip({required this.player, required this.heat});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.waitHeat(heat);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.arenaSurfaceHi,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: playerColor(player.id),
            child: Text(
              playerInitials(player.name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            player.name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.arenaText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Snapshot of the data driving the rotation reveal overlay.
class _RevealData {
  final int roundNumber;
  final List<RevealMatch> matches;
  final List<PlayerMatchModel> nextUp;

  const _RevealData({
    required this.roundNumber,
    required this.matches,
    required this.nextUp,
  });
}

/// A result recorded but still inside its undo window.
class _PendingUndo {
  final MatchModel match;
  final int team;
  final DateTime deadline;

  const _PendingUndo({
    required this.match,
    required this.team,
    required this.deadline,
  });
}

/// Floating top-right undo chip with a shrinking 5-second ring.
class _UndoChip extends StatefulWidget {
  final _PendingUndo pending;
  final VoidCallback onUndo;

  const _UndoChip({super.key, required this.pending, required this.onUndo});

  @override
  State<_UndoChip> createState() => _UndoChipState();
}

class _UndoChipState extends State<_UndoChip> {
  late final Stream<int> _tick =
      Stream.periodic(const Duration(milliseconds: 100), (i) => i);

  @override
  Widget build(BuildContext context) {
    final total = const Duration(seconds: 5).inMilliseconds;
    final color = AppColors.teamColor(widget.pending.team);

    return StreamBuilder<int>(
      stream: _tick,
      builder: (context, _) {
        final left = widget.pending.deadline
            .difference(DateTime.now())
            .inMilliseconds
            .clamp(0, total);
        final fraction = left / total;
        final secs = (left / 1000).ceil();

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: widget.onUndo,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.arenaSurfaceHi,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: color.withValues(alpha: 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Shrinking countdown ring with the seconds inside.
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: fraction,
                          strokeWidth: 2.5,
                          color: color,
                          backgroundColor: AppColors.arenaBorder,
                        ),
                        Text(
                          '$secs',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.arenaText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.undo, size: 16, color: AppColors.arenaText),
                  const SizedBox(width: 4),
                  const Text(
                    'Undo',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.arenaText,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
