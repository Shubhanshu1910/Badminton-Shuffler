import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../providers/tournament_provider.dart';
import 'create_tournament_page.dart';
import 'tournament_detail_page.dart';

class TournamentsPage extends ConsumerWidget {
  const TournamentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournaments = ref.watch(tournamentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tournaments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            AppPageRoute(builder: (_) => const CreateTournamentPage()),
          );
          ref.invalidate(tournamentsProvider);
        },
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: tournaments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () => ref.invalidate(tournamentsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.emoji_events,
              title: 'No tournaments yet',
              subtitle: 'Create a single-elimination or round-robin tournament',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(tournamentsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final t = list[i];
                return Card(
                  child: ListTile(
                    leading: Icon(Icons.emoji_events,
                        color: AppColors.primary),
                    title: Text(t.name),
                    subtitle: Text(
                      '${t.isRoundRobin ? 'Round Robin' : 'Single Elimination'}'
                      ' · ${t.gameMode} · ${t.status}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      AppPageRoute(
                        builder: (_) => TournamentDetailPage(tournamentId: t.id),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
