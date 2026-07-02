import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/match_model.dart';
import '../providers/game_provider.dart';

class ScorePage extends ConsumerStatefulWidget {
  final MatchModel match;

  const ScorePage({super.key, required this.match});

  @override
  ConsumerState<ScorePage> createState() => _ScorePageState();
}

class _ScorePageState extends ConsumerState<ScorePage> {
  int scoreA = 0;
  int scoreB = 0;
  int? winnerTeam;

  bool get canSave => winnerTeam != null;

  String get _teamAPlayers =>
      widget.match.teamA.map((p) => p.name).join(' & ');

  String get _teamBPlayers =>
      widget.match.teamB.map((p) => p.name).join(' & ');

  Future<void> _save() async {
    if (!canSave) return;

    final matchId = widget.match.matchId;
    final submitting = ref.read(scoreSubmittingProvider(matchId));
    if (submitting) return;

    ref.read(scoreSubmittingProvider(matchId).notifier).state = true;

    try {
      final repo = ref.read(gameRepositoryProvider);

      try {
        await repo.startGame(matchId);
      } catch (_) {
        // Match may already be in progress
      }

      await repo.updateScore(matchId, scoreA, scoreB);
      await repo.finishGame(matchId, winnerTeam!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Score saved — round completed')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      ref.read(scoreSubmittingProvider(matchId).notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchId = widget.match.matchId;
    final loading = ref.watch(scoreSubmittingProvider(matchId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Court ${widget.match.courtNumber}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            const Text(
              'Enter Score',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.gray800,
              ),
            ),
            Text(
              'Court ${widget.match.courtNumber}',
              style: const TextStyle(color: AppColors.gray400),
            ),
            const SizedBox(height: 28),
            _TeamScoreCard(
              teamName: 'Team A',
              players: _teamAPlayers,
              score: scoreA,
              isWinner: winnerTeam == 1,
              accent: AppColors.primary50,
              onTap: () => setState(() => winnerTeam = 1),
              onScoreChanged: (v) => setState(() {
                scoreA = v;
                if (scoreA > scoreB) winnerTeam = 1;
                else if (scoreB > scoreA) winnerTeam = 2;
              }),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'VS',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gray300,
                ),
              ),
            ),
            _TeamScoreCard(
              teamName: 'Team B',
              players: _teamBPlayers,
              score: scoreB,
              isWinner: winnerTeam == 2,
              accent: const Color(0xFFFCE4EC),
              onTap: () => setState(() => winnerTeam = 2),
              onScoreChanged: (v) => setState(() {
                scoreB = v;
                if (scoreB > scoreA) winnerTeam = 2;
                else if (scoreA > scoreB) winnerTeam = 1;
              }),
            ),
            if (winnerTeam != null) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(color: AppColors.primary100),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Winner preview: Team ${winnerTeam == 1 ? 'A' : 'B'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Save Score',
              loading: loading,
              onPressed: canSave && !loading ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamScoreCard extends StatelessWidget {
  final String teamName;
  final String players;
  final int score;
  final bool isWinner;
  final Color accent;
  final VoidCallback onTap;
  final ValueChanged<int> onScoreChanged;

  const _TeamScoreCard({
    required this.teamName,
    required this.players,
    required this.score,
    required this.isWinner,
    required this.accent,
    required this.onTap,
    required this.onScoreChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isWinner ? AppColors.primary50 : AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: isWinner ? AppColors.primary : AppColors.gray200,
              width: isWinner ? 2 : 1,
            ),
            boxShadow: isWinner ? [AppTheme.shadowMd] : [AppTheme.shadowSm],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      teamName == 'Team A' ? '🔵' : '🔴',
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teamName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.gray800,
                          ),
                        ),
                        Text(
                          players,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.gray400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isWinner)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '✓ Winner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                score.toString(),
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gray800,
                ),
              ),
              Slider(
                min: 0,
                max: 30,
                divisions: 30,
                value: score.toDouble(),
                activeColor: AppColors.primary,
                onChanged: (v) => onScoreChanged(v.toInt()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
