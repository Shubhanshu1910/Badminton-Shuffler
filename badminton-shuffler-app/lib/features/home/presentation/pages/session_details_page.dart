import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_label.dart';
import '../../../../shared/widgets/selection_banner.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';
import '../widgets/standings_sheet.dart';
import 'assign_courts_page.dart';
import 'assign_players_page.dart';
import 'match_page.dart';

class SessionDetailsPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const SessionDetailsPage({super.key, required this.session});

  @override
  ConsumerState<SessionDetailsPage> createState() =>
      _SessionDetailsPageState();
}

class _SessionDetailsPageState extends ConsumerState<SessionDetailsPage> {
  bool starting = false;
  bool deleting = false;

  Future<void> _refreshSession() async {
    ref.invalidate(sessionDetailProvider(widget.session.id));
    ref.invalidate(sessionProvider);
  }

  Future<void> _deleteSession() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Session'),
        content: Text('Delete "${widget.session.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => deleting = true);

    try {
      await ref
          .read(sessionRepositoryProvider)
          .deleteSession(widget.session.id);
      ref.invalidate(sessionProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session deleted')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => deleting = false);
    }
  }

  Future<void> _startOrResume(SessionModel session) async {
    final isActive = session.status.toUpperCase() == 'ACTIVE';
    final isCompleted = session.status.toUpperCase() == 'COMPLETED';

    if (isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This session is already completed')),
      );
      return;
    }

    if (isActive) {
      if (!mounted) return;
      Navigator.push(
        context,
        AppPageRoute(
          builder: (_) => MatchPage(session: session),
        ),
      );
      return;
    }

    setState(() => starting = true);

    try {
      await ref.read(sessionRepositoryProvider).startSession(session.id);
      ref.invalidate(sessionDetailProvider(session.id));
      ref.invalidate(sessionProvider);

      final updated = await ref.read(
        sessionDetailProvider(session.id).future,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session started — round generated')),
        );
        Navigator.pushAndRemoveUntil(
          context,
          AppPageRoute(
            builder: (_) => MatchPage(session: updated),
          ),
          (route) => route.isFirst,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(
      sessionDetailProvider(widget.session.id),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session.title),
        actions: [
          IconButton(
            icon: deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
            onPressed: deleting ? null : _deleteSession,
          ),
        ],
      ),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: _refreshSession,
        ),
        data: (session) {
          final status = session.status.toUpperCase();
          final isActive = status == 'ACTIVE';
          final isCompleted = status == 'COMPLETED';
          final isDraft = status == 'DRAFT';

          return RefreshIndicator(
            onRefresh: _refreshSession,
            child: FadeSlideIn(
              child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gray800,
                              ),
                            ),
                          ),
                          StatusChip(status: session.status),
                        ],
                      ),
                      if (session.description?.isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        Text(
                          session.description!,
                          style: const TextStyle(color: AppColors.gray500),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionLabel(label: 'Session Information'),
                _InfoCard(
                  child: Column(
                    children: [
                      _DetailRow(
                        icon: Icons.people_outline,
                        label: 'Max Players',
                        value: '${session.maxPlayers}',
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.sports_tennis,
                        label: 'Total Courts',
                        value: '${session.totalCourts}',
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.repeat,
                        label: 'Current Round',
                        value: '${session.currentRound}',
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.shuffle,
                        label: 'Scheduling',
                        value: session.isFcfs ? 'FCFS' : 'Round Robin',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionLabel(label: 'Players Assigned'),
                _InfoCard(
                  child: Row(
                    children: [
                      Icon(Icons.group, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Up to ${session.maxPlayers} players · min 4 required',
                          style: const TextStyle(color: AppColors.gray600),
                        ),
                      ),
                      if (!isCompleted)
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              AppPageRoute(
                                builder: (_) =>
                                    AssignPlayersPage(session: session),
                              ),
                            );
                            _refreshSession();
                          },
                          child: const Text('Assign'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionLabel(label: 'Courts Assigned'),
                _InfoCard(
                  child: Row(
                    children: [
                      Icon(Icons.stadium, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Up to ${session.totalCourts} courts · min 1 required',
                          style: const TextStyle(color: AppColors.gray600),
                        ),
                      ),
                      if (!isCompleted)
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              AppPageRoute(
                                builder: (_) =>
                                    AssignCourtsPage(session: session),
                              ),
                            );
                            _refreshSession();
                          },
                          child: const Text('Assign'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionLabel(label: 'Current Status'),
                _InfoCard(
                  child: Row(
                    children: [
                      Icon(
                        isActive
                            ? Icons.play_circle_fill
                            : isCompleted
                                ? Icons.check_circle
                                : Icons.edit_note,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isActive
                              ? 'Session is live — matches in progress'
                              : isCompleted
                                  ? 'Session completed'
                                  : 'Draft — assign players and courts to start',
                          style: const TextStyle(color: AppColors.gray600),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDraft) ...[
                  const SizedBox(height: 16),
                  const InfoBanner(
                    message:
                        'Assign at least 4 players and 1 court before starting the session.',
                  ),
                ],
                // Standings + player stats stay reachable for live AND
                // completed sessions (stats don't disappear after ending).
                if (isActive || isCompleted) ...[
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'View standings & stats',
                    icon: Icons.leaderboard,
                    onPressed: () =>
                        StandingsSheet.show(context, session.id),
                  ),
                ],
                const SizedBox(height: 28),
                if (!isCompleted) ...[
                  PrimaryButton(
                    label: isActive ? 'Resume Session' : 'Start Session',
                    icon: isActive ? Icons.play_arrow : Icons.rocket_launch,
                    loading: starting,
                    onPressed: starting ? null : () => _startOrResume(session),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        AppPageRoute(
                          builder: (_) =>
                              AssignPlayersPage(session: session),
                        ),
                      );
                      _refreshSession();
                    },
                    icon: const Icon(Icons.people),
                    label: const Text('Assign Players'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        AppPageRoute(
                          builder: (_) => AssignCourtsPage(session: session),
                        ),
                      );
                      _refreshSession();
                    },
                    icon: const Icon(Icons.sports_tennis),
                    label: const Text('Assign Courts'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                    ),
                  ),
                ],
              ],
            ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.gray200),
        boxShadow: [AppTheme.shadowSm],
      ),
      child: child,
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.gray400, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.gray600)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.gray800,
          ),
        ),
      ],
    );
  }
}
