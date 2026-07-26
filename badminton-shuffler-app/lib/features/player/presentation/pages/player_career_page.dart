import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../providers/player_provider.dart';

const _shotLabels = <String, String>{
  'SERVE': 'Serve',
  'CLEAR': 'Clear',
  'DROP': 'Drop',
  'SMASH': 'Smash',
  'NET': 'Net',
  'BACKHAND': 'Backhand',
};

/// Player-wide (career) stats aggregated across every session the player has
/// featured in — distinct from the per-session stats page.
class PlayerCareerPage extends ConsumerWidget {
  final String playerId;
  final String playerName;

  const PlayerCareerPage({
    super.key,
    required this.playerId,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(careerProvider(playerId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('$playerName · career')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () => ref.invalidate(careerProvider(playerId)),
        ),
        data: (c) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            FadeSlideIn(child: _Hero(name: playerName, c: c)),
            const SizedBox(height: 20),
            FadeSlideIn(delay: AppMotion.stagger, child: _statGrid(c)),
            const SizedBox(height: 24),
            FadeSlideIn(
              delay: AppMotion.stagger * 2,
              child: _relations(c),
            ),
            const SizedBox(height: 24),
            FadeSlideIn(
              delay: AppMotion.stagger * 3,
              child: _shotProfile(c['shotProfile'] as Map?),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statGrid(Map<String, dynamic> c) {
    final diff = (c['pointsDiff'] ?? 0) as num;
    final tiles = <(String, String)>[
      ('Sessions', '${c['sessionsPlayed'] ?? 0}'),
      ('Matches', '${c['matchesPlayed'] ?? 0}'),
      ('Win %', '${c['winPct'] ?? 0}%'),
      ('Won', '${c['matchesWon'] ?? 0}'),
      ('Lost', '${c['matchesLost'] ?? 0}'),
      ('Best streak', '${c['longestStreak'] ?? 0}'),
      ('Points for', '${c['pointsFor'] ?? 0}'),
      ('Points against', '${c['pointsAgainst'] ?? 0}'),
      ('Point margin', diff > 0 ? '+$diff' : '$diff'),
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
                  Text(t.$2,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(t.$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.gray500)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _relations(Map<String, dynamic> c) {
    final best = c['bestPartner'] as Map?;
    final tough = c['toughestOpponent'] as Map?;
    return Row(
      children: [
        Expanded(
          child: _RelationCard(
            title: 'Best partner',
            icon: Icons.handshake_rounded,
            color: AppColors.success,
            name: best?['name'] as String?,
            detail: best == null
                ? null
                : '${best['wins']}W together · ${best['games']} games',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _RelationCard(
            title: 'Toughest rival',
            icon: Icons.bolt_rounded,
            color: AppColors.error,
            name: tough?['name'] as String?,
            detail: tough == null
                ? null
                : 'lost ${tough['losses']} · ${tough['games']} games',
          ),
        ),
      ],
    );
  }

  Widget _shotProfile(Map? profile) {
    if (profile == null || profile['hasData'] != true) {
      return const SizedBox.shrink();
    }
    final shots = (profile['shots'] as List?) ?? [];
    final weakest = profile['weakest'] as Map?;
    final strongest = profile['strongest'] as Map?;
    final tip = profile['tip'] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Shot profile (all sessions)',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.gray800)),
        const SizedBox(height: 10),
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border:
                  Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.tips_and_updates_rounded,
                    color: AppColors.warning, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(tip,
                      style: const TextStyle(
                          color: AppColors.gray600, fontSize: 13, height: 1.4)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  final String name;
  final Map<String, dynamic> c;

  const _Hero({required this.name, required this.c});

  @override
  Widget build(BuildContext context) {
    final color = playerColor(c['playerId'] as String? ?? name);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: [AppTheme.shadowLg],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, Color.lerp(color, Colors.black, 0.25)!],
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(playerInitials(name),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${c['winPct'] ?? 0}% win rate · ${c['matchesPlayed'] ?? 0} career matches',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RelationCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? name;
  final String? detail;

  const _RelationCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.name,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.gray200),
        boxShadow: [AppTheme.shadowSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(title,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gray500)),
            ],
          ),
          const SizedBox(height: 10),
          Text(name ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gray800)),
          const SizedBox(height: 2),
          Text(detail ?? 'Not enough games yet',
              style: const TextStyle(fontSize: 12, color: AppColors.gray400)),
        ],
      ),
    );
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
