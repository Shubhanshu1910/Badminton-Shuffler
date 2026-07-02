import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

class SelectionBanner extends StatelessWidget {
  final int selected;
  final int max;
  final int min;
  final String label;

  const SelectionBanner({
    super.key,
    required this.selected,
    required this.max,
    required this.min,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final belowMin = selected < min;
    final atMax = selected >= max;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: belowMin
            ? AppColors.warningBg
            : atMax
                ? AppColors.primary50
                : AppColors.gray100,
        border: Border(
          bottom: BorderSide(color: AppColors.gray200),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Selected $selected / $max $label',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: belowMin ? AppColors.warning : AppColors.primary,
              ),
            ),
          ),
          if (belowMin)
            Text(
              'Min $min required',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  final String message;

  const InfoBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: AppColors.primary100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
