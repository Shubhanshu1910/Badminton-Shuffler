import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../player/presentation/providers/player_provider.dart';
import '../providers/session_provider.dart';

class PlayerStatisticsPage extends ConsumerWidget {
  final String sessionId;
  final String playerId;
  final String playerName;

  const PlayerStatisticsPage({
    super.key,
    required this.sessionId,
    required this.playerId,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (sessionId: sessionId, playerId: playerId);
    final statsAsync = ref.watch(playerStatisticsProvider(args));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(playerName)),
      body: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () => ref.invalidate(playerStatisticsProvider(args)),
        ),
        data: (stats) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _PerformanceCard(stats: stats),
            const SizedBox(height: 20),
            _statGrid(stats),
            const SizedBox(height: 24),
            // ── Shot profile + coaching ──────────────────────────────────
            _ShotProfileSection(playerId: playerId, playerName: playerName),
            const SizedBox(height: 24),
            _HeadToHead(
              title: 'Best with (teammates)',
              records: (stats['teammateRecords'] as List?) ?? [],
              wantStrong: true,
            ),
            const SizedBox(height: 20),
            _HeadToHead(
              title: 'Rivalries (opponents)',
              records: (stats['opponentRecords'] as List?) ?? [],
              wantStrong: false,
            ),
          ],
        ),
      ),
    );
  }

  /// Signed net point difference (points for − against), e.g. "+18".
  String _margin(Map<String, dynamic> s) {
    final diff =
        ((s['pointsFor'] ?? 0) as num) - ((s['pointsAgainst'] ?? 0) as num);
    return diff > 0 ? '+$diff' : '$diff';
  }

  Widget _statGrid(Map<String, dynamic> s) {
    final tiles = <(String, String)>[
      ('Played', '${s['matchesPlayed'] ?? 0}'),
      ('Won', '${s['matchesWon'] ?? 0}'),
      ('Lost', '${s['matchesLost'] ?? 0}'),
      ('Win %', '${s['winPct'] ?? 0}%'),
      ('Points for', '${s['pointsFor'] ?? 0}'),
      ('Points against', '${s['pointsAgainst'] ?? 0}'),
      ('Point margin', _margin(s)),
      ('Rounds rested', '${s['roundsRested'] ?? 0}'),
      ('Current streak', '${s['currentStreak'] ?? 0}'),
      ('Longest streak', '${s['longestStreak'] ?? 0}'),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.3,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: tiles
          .map(
            (t) => Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.gray200),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    t.$2,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.$1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.gray500,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Performance rating + graph ──────────────────────────────────────────────────

class _PerformanceCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _PerformanceCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final rating = (stats['performanceRating'] ?? 0) as num;
    final timeline = (stats['matchTimeline'] as List?) ?? [];
    final points = timeline
        .map((e) => ((e as Map)['cumulativeWinPct'] as num).toDouble())
        .toList();
    final results = timeline.map((e) => (e as Map)['won'] == true).toList();

    final (label, color) = _band(rating.toDouble());

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: [AppTheme.shadowLg],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PERFORMANCE RATING',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: Colors.white54)),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('${rating.round()}',
                          style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1)),
                      const Text(' /100',
                          style:
                              TextStyle(color: Colors.white38, fontSize: 14)),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(label,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Win-rate over matches',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 8),
          SizedBox(
            height: 90,
            width: double.infinity,
            child: points.length < 2
                ? const Center(
                    child: Text(
                      'Play a few matches to see the trend',
                      style: TextStyle(color: Colors.white38, fontSize: 13),
                    ),
                  )
                : CustomPaint(
                    painter: _WinRateChartPainter(
                      points: points,
                      results: results.cast<bool>(),
                      line: color,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  (String, Color) _band(double r) {
    if (r >= 75) return ('On fire', AppColors.success);
    if (r >= 55) return ('Strong', AppColors.primary);
    if (r >= 40) return ('Steady', AppColors.warning);
    return ('Building', AppColors.error);
  }
}

/// Lightweight, dependency-free line chart of cumulative win-% (0–100) with a
/// dot per match coloured by win/loss.
class _WinRateChartPainter extends CustomPainter {
  final List<double> points; // 0–100
  final List<bool> results;
  final Color line;

  _WinRateChartPainter({
    required this.points,
    required this.results,
    required this.line,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 6.0;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;

    double x(int i) => pad + (points.length == 1 ? 0 : w * i / (points.length - 1));
    double y(double v) => pad + h * (1 - (v / 100).clamp(0.0, 1.0));

    // Faint 50% guide line.
    final guide = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    canvas.drawLine(Offset(pad, y(50)), Offset(pad + w, y(50)), guide);

    // Gradient fill under the line.
    final path = Path()..moveTo(x(0), y(points[0]));
    for (int i = 1; i < points.length; i++) {
      path.lineTo(x(i), y(points[i]));
    }
    final fill = Path.from(path)
      ..lineTo(x(points.length - 1), pad + h)
      ..lineTo(x(0), pad + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.35), line.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // The line itself.
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    // Win/loss dots.
    for (int i = 0; i < points.length; i++) {
      canvas.drawCircle(
        Offset(x(i), y(points[i])),
        3,
        Paint()
          ..color = results[i] ? AppColors.success : AppColors.error,
      );
    }
  }

  @override
  bool shouldRepaint(_WinRateChartPainter old) =>
      old.points != points || old.line != line;
}

// ── Shot profile ──────────────────────────────────────────────────────────────

const _shotLabels = <String, String>{
  'SERVE': 'Serve',
  'CLEAR': 'Clear',
  'DROP': 'Drop',
  'SMASH': 'Smash',
  'NET': 'Net',
  'BACKHAND': 'Backhand',
};

class _ShotProfileSection extends ConsumerWidget {
  final String playerId;
  final String playerName;

  const _ShotProfileSection({required this.playerId, required this.playerName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shotProfileProvider(playerId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Shot profile',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.gray800)),
            ),
            TextButton.icon(
              onPressed: () => _openEditor(context, ref),
              icon: const Icon(Icons.star_rounded, size: 18),
              label: const Text('Rate shots'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(friendlyErrorMessage(e),
              style: const TextStyle(color: AppColors.gray400)),
          data: (p) {
            if (p['hasData'] != true) {
              return _emptyCard(context, ref);
            }
            final shots = (p['shots'] as List?) ?? [];
            final weakest = p['weakest'] as Map?;
            final strongest = p['strongest'] as Map?;
            final tip = p['tip'] as String?;
            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(color: AppColors.gray200),
                    boxShadow: [AppTheme.shadowSm],
                  ),
                  child: Column(
                    children: [
                      for (final s in shots)
                        _ShotBar(
                          label: _shotLabels[s['shot']] ?? '${s['shot']}',
                          avg: (s['avg'] as num?)?.toDouble() ?? 0,
                          rated: s['rated'] == true,
                          isWeak: weakest?['shot'] == s['shot'],
                          isStrong: strongest?['shot'] == s['shot'],
                        ),
                    ],
                  ),
                ),
                if (tip != null) ...[
                  const SizedBox(height: 10),
                  _CoachTip(
                    shot: _shotLabels[weakest?['shot']] ?? '',
                    tip: tip,
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _emptyCard(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.primary100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('No shot ratings yet',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Rate this player’s shots to see their strengths, weakest shot, '
            'and a tip to improve.',
            style: TextStyle(color: AppColors.gray600, fontSize: 13),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => _openEditor(context, ref),
            icon: const Icon(Icons.star_rounded, size: 18),
            label: const Text('Rate shots'),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, WidgetRef ref) async {
    final current = ref.read(shotProfileProvider(playerId)).valueOrNull;
    final initial = <String, int>{};
    for (final s in (current?['shots'] as List?) ?? []) {
      if (s['rated'] == true) {
        initial[s['shot'] as String] = ((s['avg'] as num).round()).clamp(1, 5);
      }
    }

    final saved = await showModalBottomSheet<Map<String, int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ShotRatingEditor(
        playerName: playerName,
        initial: initial,
      ),
    );

    if (saved != null && saved.isNotEmpty) {
      await ref
          .read(playerRepositoryProvider)
          .saveShotRatings(playerId, ratings: saved);
      ref.invalidate(shotProfileProvider(playerId));
    }
  }
}

class _ShotBar extends StatelessWidget {
  final String label;
  final double avg;
  final bool rated;
  final bool isWeak;
  final bool isStrong;

  const _ShotBar({
    required this.label,
    required this.avg,
    required this.rated,
    required this.isWeak,
    required this.isStrong,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = (avg / 5).clamp(0.0, 1.0);
    final color = !rated
        ? AppColors.gray300
        : isWeak
            ? AppColors.warning
            : isStrong
                ? AppColors.success
                : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.gray800)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  Container(height: 10, color: AppColors.gray100),
                  FractionallySizedBox(
                    widthFactor: rated ? (fraction == 0 ? 0.02 : fraction) : 0,
                    child: Container(height: 10, color: color),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              rated ? '${avg.toStringAsFixed(1)}/5' : '—',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: rated ? color : AppColors.gray400),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachTip extends StatelessWidget {
  final String shot;
  final String tip;

  const _CoachTip({required this.shot, required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.tips_and_updates_rounded,
              color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Improve your $shot',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.gray800,
                        fontSize: 13)),
                const SizedBox(height: 3),
                Text(tip,
                    style: const TextStyle(
                        color: AppColors.gray600, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom-sheet editor: 1–5 stars per shot type.
class _ShotRatingEditor extends StatefulWidget {
  final String playerName;
  final Map<String, int> initial;

  const _ShotRatingEditor({required this.playerName, required this.initial});

  @override
  State<_ShotRatingEditor> createState() => _ShotRatingEditorState();
}

class _ShotRatingEditorState extends State<_ShotRatingEditor> {
  late final Map<String, int> _ratings = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.gray200,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('Rate ${widget.playerName}',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gray800)),
          const Text('Tap the stars for each shot (skip any you’re unsure of)',
              style: TextStyle(color: AppColors.gray500, fontSize: 13)),
          const SizedBox(height: 12),
          for (final entry in _shotLabels.entries)
            _StarRow(
              label: entry.value,
              value: _ratings[entry.key] ?? 0,
              onChanged: (v) => setState(() => _ratings[entry.key] = v),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _ratings.values.any((v) => v > 0)
                  ? () => Navigator.pop(
                        context,
                        Map.fromEntries(
                            _ratings.entries.where((e) => e.value > 0)),
                      )
                  : null,
              child: const Text('Save ratings',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _StarRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.gray800)),
          ),
          for (int i = 1; i <= 5; i++)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(i),
              icon: Icon(
                i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                color: i <= value ? AppColors.primary : AppColors.gray300,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Head-to-head (best-with / rivalries) ────────────────────────────────────────

class _HeadToHead extends StatelessWidget {
  final String title;
  final List<dynamic> records;
  final bool wantStrong;

  const _HeadToHead({
    required this.title,
    required this.records,
    required this.wantStrong,
  });

  @override
  Widget build(BuildContext context) {
    final parsed = records
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList()
      ..sort((a, b) {
        final wa = (a['wins'] ?? 0) as int;
        final wb = (b['wins'] ?? 0) as int;
        return wb.compareTo(wa);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.gray800)),
        const SizedBox(height: 8),
        if (parsed.isEmpty)
          const Text('No data yet', style: TextStyle(color: AppColors.gray400))
        else
          ...parsed.map((m) {
            final wins = (m['wins'] ?? 0) as int;
            final losses = (m['losses'] ?? 0) as int;
            // Tag the standout: teammate you win most with / opponent you beat.
            final strong = wins > losses;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppColors.gray200),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(m['name'] ?? '',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.gray800)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (strong ? AppColors.success : AppColors.error)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      strong ? 'Strong' : 'Tough',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: strong ? AppColors.success : AppColors.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${wins}W / ${losses}L',
                      style: const TextStyle(color: AppColors.gray500)),
                ],
              ),
            );
          }),
      ],
    );
  }
}
