import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/tournament_models.dart';
import '../providers/tournament_provider.dart';

class TournamentDetailPage extends ConsumerWidget {
  final String tournamentId;

  const TournamentDetailPage({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(tournamentDetailProvider(tournamentId));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Tournament'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Matches'), Tab(text: 'Standings')],
          ),
        ),
        body: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorRetryWidget(
            message: friendlyErrorMessage(e),
            onRetry: () =>
                ref.invalidate(tournamentDetailProvider(tournamentId)),
          ),
          data: (detail) => TabBarView(
            children: [
              _MatchesTab(detail: detail, tournamentId: tournamentId),
              _StandingsTab(tournamentId: tournamentId),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchesTab extends ConsumerWidget {
  final TournamentDetail detail;
  final String tournamentId;

  const _MatchesTab({required this.detail, required this.tournamentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = detail.tournament;

    if (t.status == 'DRAFT' || detail.matches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${detail.participants.length} participants ready',
                style: const TextStyle(color: AppColors.gray600),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Generate ${t.isRoundRobin ? 'Schedule' : 'Bracket'}',
                onPressed: () async {
                  try {
                    await ref
                        .read(tournamentRepositoryProvider)
                        .generate(tournamentId);
                    ref.invalidate(tournamentDetailProvider(tournamentId));
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(friendlyErrorMessage(e))),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      );
    }

    // Group matches by round.
    final byRound = <int, List<TournamentMatch>>{};
    for (final m in detail.matches) {
      byRound.putIfAbsent(m.round, () => []).add(m);
    }
    final rounds = byRound.keys.toList()..sort();

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(tournamentDetailProvider(tournamentId)),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final r in rounds) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                t.isRoundRobin ? 'Round $r' : _roundLabel(r, t.rounds),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            ...byRound[r]!.map(
              (m) => _MatchCard(
                detail: detail,
                match: m,
                tournamentId: tournamentId,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _roundLabel(int round, int totalRounds) {
    final fromEnd = totalRounds - round;
    if (fromEnd == 0) return 'Final';
    if (fromEnd == 1) return 'Semifinals';
    if (fromEnd == 2) return 'Quarterfinals';
    return 'Round $round';
  }
}

class _MatchCard extends ConsumerWidget {
  final TournamentDetail detail;
  final TournamentMatch match;
  final String tournamentId;

  const _MatchCard({
    required this.detail,
    required this.match,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aName = detail.labelFor(match.participantAId);
    final bName = detail.labelFor(match.participantBId);
    final isBye = match.status == 'BYE';
    final done = match.status == 'COMPLETED';
    final canReport = !done &&
        !isBye &&
        match.participantAId != null &&
        match.participantBId != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _side(aName, match.winnerParticipantId == match.participantAId,
                      done),
                  const SizedBox(height: 4),
                  _side(bName, match.winnerParticipantId == match.participantBId,
                      done),
                ],
              ),
            ),
            if (isBye)
              const Text('BYE', style: TextStyle(color: AppColors.gray400))
            else if (done)
              Text(
                '${match.teamAScore}-${match.teamBScore}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              )
            else if (canReport)
              TextButton(
                onPressed: () => _report(context, ref),
                child: const Text('Report'),
              )
            else
              const Text('TBD', style: TextStyle(color: AppColors.gray400)),
          ],
        ),
      ),
    );
  }

  Widget _side(String name, bool isWinner, bool done) {
    return Row(
      children: [
        if (done && isWinner)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Icon(Icons.check, size: 14, color: AppColors.success),
          ),
        Flexible(
          child: Text(
            name,
            style: TextStyle(
              fontWeight: isWinner ? FontWeight.w700 : FontWeight.w500,
              color: done && !isWinner ? AppColors.gray400 : AppColors.gray800,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final aName = detail.labelFor(match.participantAId);
    final bName = detail.labelFor(match.participantBId);
    final aCtrl = TextEditingController(text: '0');
    final bCtrl = TextEditingController(text: '0');

    final winner = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report result'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(aName)),
                SizedBox(
                  width: 48,
                  child: TextField(
                    controller: aCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text(bName)),
                SizedBox(
                  width: 48,
                  child: TextField(
                    controller: bCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, match.participantAId),
            child: Text('$aName wins'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, match.participantBId),
            child: Text('$bName wins'),
          ),
        ],
      ),
    );

    if (winner == null) return;

    try {
      await ref.read(tournamentRepositoryProvider).reportResult(
            match.id,
            winnerParticipantId: winner,
            teamAScore: int.tryParse(aCtrl.text) ?? 0,
            teamBScore: int.tryParse(bCtrl.text) ?? 0,
          );
      ref.invalidate(tournamentDetailProvider(tournamentId));
      ref.invalidate(tournamentStandingsProvider(tournamentId));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    }
  }
}

class _StandingsTab extends ConsumerWidget {
  final String tournamentId;

  const _StandingsTab({required this.tournamentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standings = ref.watch(tournamentStandingsProvider(tournamentId));

    return standings.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorRetryWidget(
        message: friendlyErrorMessage(e),
        onRetry: () => ref.invalidate(tournamentStandingsProvider(tournamentId)),
      ),
      data: (rows) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: rows.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final s = rows[i];
          return ListTile(
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primary50,
              child: Text('${s.rank}',
                  style: TextStyle(
                      color: AppColors.primary, fontSize: 12)),
            ),
            title: Text(s.label),
            subtitle: Text('${s.played} played · ${s.wins}W / ${s.losses}L'),
            trailing: Text(
              '${s.pointsDiff >= 0 ? '+' : ''}${s.pointsDiff}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          );
        },
      ),
    );
  }
}
