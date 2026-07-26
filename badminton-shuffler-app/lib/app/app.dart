import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Active brand-palette index. Changing it recolours the entire app.
final paletteProvider = StateProvider<int>((ref) => AppColors.brandIndex);

class MatchOrbitApp extends ConsumerWidget {
  const MatchOrbitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep AppColors in sync with the provider, then build the theme from it.
    final index = ref.watch(paletteProvider);
    AppColors.setPalette(index);

    return MaterialApp.router(
      routerConfig: appRouter,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
    );
  }
}
