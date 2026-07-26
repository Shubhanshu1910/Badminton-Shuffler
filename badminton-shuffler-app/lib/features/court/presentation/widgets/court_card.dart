import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/animations.dart' show AppPageRoute;
import '../../data/models/court_model.dart';
import '../pages/add_court_page.dart';
import '../providers/court_provider.dart';

class CourtCard extends ConsumerWidget {
  final CourtModel court;

  const CourtCard({
    super.key,
    required this.court,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.sports_tennis),
        ),
        title: Text(court.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Court No. ${court.courtNumber}"),
            Text("Status: ${court.status}"),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                Icons.edit,
                color: AppColors.primary,
              ),
              onPressed: () async {
                await Navigator.push(
                  context,
                  AppPageRoute(
                    builder: (_) => AddCourtPage(
                      court: court,
                    ),
                  ),
                );

                ref.invalidate(courtProvider);
              },
            ),
            IconButton(
              icon: const Icon(
                Icons.delete,
                color: AppColors.error,
              ),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Delete Court"),
                    content: Text(
                      "Delete ${court.name}?",
                    ),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, false),
                        child: const Text("Cancel"),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, true),
                        child: const Text("Delete"),
                      ),
                    ],
                  ),
                );

                if (confirm != true) return;

                await ref
                    .read(courtRepositoryProvider)
                    .deleteCourt(court.id);

                ref.invalidate(courtProvider);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        "${court.name} deleted",
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}