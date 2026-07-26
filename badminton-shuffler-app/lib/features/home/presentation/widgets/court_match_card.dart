import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_match_model.dart';

class CourtMatchCard extends StatelessWidget {
  final MatchModel match;
  final VoidCallback? onTap;
  final String? actionLabel;

  const CourtMatchCard({
    super.key,
    required this.match,
    this.onTap,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.gray200),
        boxShadow: [AppTheme.shadowMd],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🏸 COURT ${match.courtNumber}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _TeamBox(
                          label: 'Team A',
                          players: match.teamA,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: _VsBadge(),
                      ),
                      Expanded(
                        child: _TeamBox(
                          label: 'Team B',
                          players: match.teamB,
                        ),
                      ),
                    ],
                  ),
                  if (onTap != null && actionLabel != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: onTap,
                        child: Text(actionLabel!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              height: 3,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primary400],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamBox extends StatelessWidget {
  final String label;
  final List<PlayerMatchModel> players;

  const _TeamBox({required this.label, required this.players});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.gray400,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          ...players.map(_PlayerPill.new),
        ],
      ),
    );
  }
}

class _PlayerPill extends StatelessWidget {
  final PlayerMatchModel player;

  const _PlayerPill(this.player);

  @override
  Widget build(BuildContext context) {
    final color = playerColor(player.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              player.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.gray800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VsBadge extends StatelessWidget {
  const _VsBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        color: AppColors.gray100,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Text(
        'VS',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.gray500,
        ),
      ),
    );
  }
}

class QueueSection extends StatelessWidget {
  final List<PlayerMatchModel> players;
  final int? waitingCount;
  final bool darkTheme;

  /// Optional: called when a waiting player chip is tapped (e.g. to change
  /// their availability). When null, chips are display-only as before.
  final void Function(PlayerMatchModel player)? onPlayerTap;

  const QueueSection({
    super.key,
    required this.players,
    this.waitingCount,
    this.darkTheme = false,
    this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    final count = waitingCount ?? players.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '⏳ QUEUE (RESTING)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: darkTheme
                    ? Colors.white.withValues(alpha: 0.5)
                    : AppColors.gray400,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: darkTheme
                    ? Colors.white.withValues(alpha: 0.15)
                    : AppColors.primary50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count waiting',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: darkTheme ? Colors.white70 : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (players.isEmpty)
          Text(
            'No players in queue',
            style: TextStyle(
              fontSize: 13,
              color: darkTheme
                  ? Colors.white.withValues(alpha: 0.5)
                  : AppColors.gray400,
            ),
          )
        else
          Wrap(
          spacing: 8,
          runSpacing: 8,
          children: players.map((p) {
            final color = playerColor(p.id);
            final chip = Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: darkTheme
                    ? Colors.white.withValues(alpha: 0.1)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: darkTheme
                      ? Colors.white.withValues(alpha: 0.15)
                      : AppColors.gray200,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    p.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: darkTheme
                          ? Colors.white.withValues(alpha: 0.7)
                          : AppColors.gray600,
                    ),
                  ),
                  if (onPlayerTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.more_horiz,
                      size: 14,
                      color: darkTheme
                          ? Colors.white54
                          : AppColors.gray400,
                    ),
                  ],
                ],
              ),
            );
            if (onPlayerTap == null) return chip;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onPlayerTap!(p),
              child: chip,
            );
          }).toList(),
        ),
      ],
    );
  }
}
