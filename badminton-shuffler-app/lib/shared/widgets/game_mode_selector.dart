import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

enum GameModeOption {
  doubles('DOUBLES', 'Doubles', '2 vs 2', Icons.groups),
  singles('SINGLES', 'Singles', '1 vs 1', Icons.person);

  const GameModeOption(this.value, this.label, this.subtitle, this.icon);
  final String value;
  final String label;
  final String subtitle;
  final IconData icon;

  static GameModeOption fromValue(String value) {
    return GameModeOption.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => GameModeOption.doubles,
    );
  }
}

/// Segmented selector for the session game mode (Singles / Doubles).
/// Mirrors the visual language of [RotationTypeSelector].
class GameModeSelector extends StatelessWidget {
  final GameModeOption selected;
  final ValueChanged<GameModeOption> onChanged;
  final bool enabled;

  const GameModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Game mode',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.gray500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: GameModeOption.values.map((option) {
            final isSelected = selected == option;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: option == GameModeOption.values.first ? 10 : 0,
                ),
                child: Material(
                  color: isSelected ? AppColors.primary50 : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: InkWell(
                    onTap: enabled ? () => onChanged(option) : null,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 12,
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
                          Icon(
                            option.icon,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.gray400,
                            size: 26,
                          ),
                          const SizedBox(height: 8),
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
                              fontSize: 12,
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
