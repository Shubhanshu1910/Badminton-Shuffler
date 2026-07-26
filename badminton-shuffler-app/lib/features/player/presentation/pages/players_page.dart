import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/utils/error_utils.dart';
import '../providers/player_provider.dart';
import '../pages/add_player_page.dart';
import '../widgets/player_card.dart';

class PlayersPage extends ConsumerStatefulWidget {
  const PlayersPage({super.key});

  @override
  ConsumerState<PlayersPage> createState() => _PlayersPageState();
}

class _PlayersPageState extends ConsumerState<PlayersPage> {
  final searchController = TextEditingController();
  String search = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Players'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(
                context,
                AppPageRoute(
                  builder: (_) => const AddPlayerPage(),
                ),
              );
              ref.invalidate(playerProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: AppSearchBar(
              controller: searchController,
              hint: 'Search players…',
              onChanged: (v) => setState(() => search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: players.when(
              loading: () => GridView.count(
                padding: const EdgeInsets.all(20),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
                children: List.generate(
                  6,
                  (_) => SkeletonBox(
                    height: double.infinity,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
              error: (e, _) => ErrorRetryWidget(
                message: friendlyErrorMessage(e),
                onRetry: () => ref.invalidate(playerProvider),
              ),
              data: (data) {
                final filtered = data
                    .where((p) => p.name.toLowerCase().contains(search))
                    .toList()
                  ..sort((a, b) => a.name.compareTo(b.name));

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline,
                    title: search.isEmpty
                        ? 'No players yet'
                        : 'No players found',
                    subtitle: search.isEmpty
                        ? 'Tap + to add your first player'
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(playerProvider),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(20),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: filtered.length + 1,
                    itemBuilder: (_, index) {
                      // Cap the stagger so long lists don't feel slow.
                      final delay = AppMotion.stagger *
                          (index < 8 ? index : 8);
                      if (index == filtered.length) {
                        return FadeSlideIn(
                          delay: delay,
                          child: _AddPlayerTile(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                AppPageRoute(
                                  builder: (_) => const AddPlayerPage(),
                                ),
                              );
                              ref.invalidate(playerProvider);
                            },
                          ),
                        );
                      }
                      return FadeSlideIn(
                        delay: delay,
                        child: PlayerCard(player: filtered[index]),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPlayerTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddPlayerTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: AppColors.gray300,
              width: 2,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 28, color: AppColors.gray300),
              SizedBox(height: 8),
              Text(
                'Add player',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.gray400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
