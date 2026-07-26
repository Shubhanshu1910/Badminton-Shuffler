import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../providers/session_provider.dart';
import '../widgets/active_session_card.dart';
import '../widgets/session_card.dart';

class SessionsPage extends ConsumerStatefulWidget {
  const SessionsPage({super.key});

  @override
  ConsumerState<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends ConsumerState<SessionsPage> {
  final searchController = TextEditingController();
  String search = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(sessionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Sessions')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            AppPageRoute(
              builder: (_) => const AddSessionPage(),
            ),
          );
          ref.invalidate(sessionProvider);
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: AppSearchBar(
              controller: searchController,
              hint: 'Search sessions…',
              onChanged: (v) => setState(() => search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(sessionProvider),
              child: sessions.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorRetryWidget(
                  message: friendlyErrorMessage(e),
                  onRetry: () => ref.invalidate(sessionProvider),
                ),
                data: (data) {
                  final filtered = data
                      .where((e) => e.title.toLowerCase().contains(search))
                      .toList();

                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: Icons.event_note,
                      title: search.isEmpty
                          ? 'No sessions yet'
                          : 'No sessions found',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: filtered.length,
                    itemBuilder: (_, index) =>
                        SessionCard(session: filtered[index]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
