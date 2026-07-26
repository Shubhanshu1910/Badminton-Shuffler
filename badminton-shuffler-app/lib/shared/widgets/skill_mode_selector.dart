import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

enum SkillModeOption {
  none('NONE', 'Random', 'Ignore skill'),
  balanced('BALANCED', 'Balanced', 'Even team strength'),
  similar('SIMILAR', 'Similar', 'Group by level');

  const SkillModeOption(this.value, this.label, this.subtitle);
  final String value;
  final String label;
  final String subtitle;

  static SkillModeOption fromValue(String value) {
    return SkillModeOption.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => SkillModeOption.none,
    );
  }
}

class SkillModeSelector extends StatelessWidget {
  final SkillModeOption selected;
  final ValueChanged<SkillModeOption> onChanged;

  const SkillModeSelector({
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
          'Skill matching',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.gray500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: SkillModeOption.values.map((option) {
            final isSelected = selected == option;
            final isLast = option == SkillModeOption.values.last;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 8),
                child: Material(
                  color: isSelected ? AppColors.primary50 : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: InkWell(
                    onTap: () => onChanged(option),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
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
                        children: [
                          Text(
                            option.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.gray800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            option.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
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
