import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

enum RotationTypeOption {
  roundRobin('ROUND_ROBIN', 'Round Robin'),
  fcfs('FCFS', 'FCFS');

  const RotationTypeOption(this.value, this.label);
  final String value;
  final String label;

  static RotationTypeOption fromValue(String value) {
    return RotationTypeOption.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => RotationTypeOption.roundRobin,
    );
  }
}

class RotationTypeSelector extends StatelessWidget {
  final RotationTypeOption selected;
  final ValueChanged<RotationTypeOption> onChanged;
  final bool enabled;

  const RotationTypeSelector({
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
          'Match scheduling',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.gray500,
          ),
        ),
        const SizedBox(height: 8),
        ...RotationTypeOption.values.map((option) {
          final isSelected = selected == option;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: isSelected ? AppColors.primary50 : AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              child: InkWell(
                onTap: enabled ? () => onChanged(option) : null,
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
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.gray400,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          option.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.gray800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline, size: 20),
                        color: AppColors.primary,
                        onPressed: () => _showInfo(context, option),
                        tooltip: 'Learn more',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showInfo(BuildContext context, RotationTypeOption option) {
    final (title, body, example) = switch (option) {
      RotationTypeOption.roundRobin => (
          'Round Robin',
          'Fair scheduling where all courts finish a round together, then everyone is reshuffled. '
              'Partners and opponents rotate using play history so the same pairings are minimized.',
          '8 players · 2 courts → Round 1: everyone plays. When both courts finish, Round 2 starts with new partners based on who you have and have not played with.',
        ),
      RotationTypeOption.fcfs => (
          'FCFS (First Come, First Served)',
          'As soon as a court frees up, the next 4 waiting players jump in immediately — '
              'you do not wait for other courts to finish.',
          'Court 1 ends at 8:10 while Court 2 is still playing → the 4 waiting players instantly start on Court 1. Court 2 keeps going independently.',
        ),
    };

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(body),
              const SizedBox(height: 16),
              const Text(
                'Example',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  example,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
