import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/selection_banner.dart';
import '../../../court/presentation/providers/court_provider.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';

class AssignCourtsPage extends ConsumerStatefulWidget {
  final SessionModel session;

  const AssignCourtsPage({super.key, required this.session});

  @override
  ConsumerState<AssignCourtsPage> createState() => _AssignCourtsPageState();
}

class _AssignCourtsPageState extends ConsumerState<AssignCourtsPage> {
  final selectedCourts = <String>{};
  bool saving = false;

  int get maxCourts => widget.session.totalCourts;
  int get minCourts => 1;
  bool get canSave =>
      selectedCourts.length >= minCourts &&
      selectedCourts.length <= maxCourts &&
      !saving;

  @override
  void initState() {
    super.initState();
    // Refresh which courts are busy in other live sessions.
    Future.microtask(() => ref.invalidate(busyResourcesProvider));
  }

  void _toggleCourt(String id, bool? value) {
    setState(() {
      if (value == true) {
        if (selectedCourts.length < maxCourts) {
          selectedCourts.add(id);
        }
      } else {
        selectedCourts.remove(id);
      }
    });
  }

  Future<void> _save() async {
    if (!canSave) return;

    setState(() => saving = true);

    try {
      await ref.read(sessionRepositoryProvider).addCourts(
            widget.session.id,
            selectedCourts.toList(),
          );

      ref.invalidate(sessionProvider);
      ref.invalidate(sessionDetailProvider(widget.session.id));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${selectedCourts.length} courts assigned successfully',
            ),
          ),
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
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courts = ref.watch(courtProvider);
    // Court ids busy in another ACTIVE session (empty set until loaded).
    final busy = ref.watch(busyResourcesProvider).valueOrNull?.courtIds ??
        const <String>{};
    final max = maxCourts;

    return Scaffold(
      appBar: AppBar(title: const Text('Assign Courts')),
      body: Column(
        children: [
          SelectionBanner(
            selected: selectedCourts.length,
            max: max,
            min: minCourts,
            label: 'courts',
          ),
          Expanded(
            child: courts.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetryWidget(
                message: friendlyErrorMessage(e),
                onRetry: () => ref.invalidate(courtProvider),
              ),
              data: (data) {
                final activeCourts = data.where((c) => c.isActive).toList()
                  ..sort((a, b) => a.courtNumber.compareTo(b.courtNumber));

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: activeCourts.length,
                  itemBuilder: (_, index) {
                    final court = activeCourts[index];
                    final selected = selectedCourts.contains(court.id);
                    final atMax = selectedCourts.length >= max;
                    final inUse = busy.contains(court.id);
                    // Can't pick a court already used by another live session.
                    final disabled = inUse || (!selected && atMax);

                    return Opacity(
                      opacity: disabled ? 0.45 : 1,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: CheckboxListTile(
                          value: selected,
                          onChanged: disabled
                              ? null
                              : (v) => _toggleCourt(court.id, v),
                          secondary: CircleAvatar(
                            backgroundColor: AppColors.primary50,
                            child: Text(
                              '${court.courtNumber}',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            court.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: inUse
                              ? const Text(
                                  'In use · another live session',
                                  style: TextStyle(color: AppColors.warning),
                                )
                              : Text('Court ${court.courtNumber}'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              label: 'Save Assignment',
              loading: saving,
              onPressed: canSave ? _save : null,
            ),
          ),
        ],
      ),
    );
  }
}
