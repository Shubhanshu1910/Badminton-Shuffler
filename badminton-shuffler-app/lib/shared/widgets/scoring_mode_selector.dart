import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

enum ScoringModeOption {
  simple('SIMPLE', 'Simple', 'Just pick the winner'),
  detailed('DETAILED', 'Detailed', 'Best of 3 · enter scores');

  const ScoringModeOption(this.value, this.label, this.subtitle);
  final String value;
  final String label;
  final String subtitle;

  static ScoringModeOption fromValue(String value) {
    return ScoringModeOption.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => ScoringModeOption.simple,
    );
  }
}

class ScoringModeSelector extends StatelessWidget {
  final ScoringModeOption selected;
  final ValueChanged<ScoringModeOption> onChanged;

  const ScoringModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Scoring',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.gray500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ScoringModeOption.values.map((option) {
            final isSelected = selected == option;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: option == ScoringModeOption.values.first ? 10 : 0,
                ),
                child: Material(
                  color: isSelected ? AppColors.primary50 : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: InkWell(
                    onTap: () => onChanged(option),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.gray200,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.gray800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            option.subtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.gray500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
