import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/animations.dart';
import '../providers/court_provider.dart';
import '../widgets/court_card.dart';
import 'add_court_page.dart';

class CourtsPage extends ConsumerWidget {
  const CourtsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courts = ref.watch(courtProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Courts"),
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            AppPageRoute(
              builder: (_) => const AddCourtPage(),
            ),
          );

          ref.invalidate(courtProvider);
        },
      ),

      body: courts.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(12),
          children: List.generate(
            5,
            (_) => const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: SkeletonBox(height: 72),
            ),
          ),
        ),
        error: (e, _) => Center(
          child: Text("$e"),
        ),
        data: (data) {
          if (data.isEmpty) {
            return const Center(
              child: Text("No Courts Found"),
            );
          }

          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (_, index) {
              return FadeSlideIn(
                delay: AppMotion.stagger * (index < 8 ? index : 8),
                child: CourtCard(court: data[index]),
              );
            },
          );
        },
      ),
    );
  }
}