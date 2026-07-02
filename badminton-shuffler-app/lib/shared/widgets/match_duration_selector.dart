import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

class MatchDurationSelector extends StatelessWidget {
  final Duration selected;
  final ValueChanged<Duration> onChanged;

  const MatchDurationSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const presets = [
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 20),
  ];

  @override
  Widget build(BuildContext context) {
    final isCustom = !presets.contains(selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Match duration',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.gray500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final preset in presets)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: preset == presets.last ? 8 : 8,
                  ),
                  child: _DurationChip(
                    label: '${preset.inMinutes} min',
                    selected: selected == preset,
                    onTap: () => onChanged(preset),
                  ),
                ),
              ),
            Expanded(
              child: _DurationChip(
                label: isCustom ? '${selected.inMinutes} min' : 'Custom',
                selected: isCustom,
                onTap: () => _showCustomPicker(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showCustomPicker(BuildContext context) async {
    final controller = TextEditingController(
      text: selected.inMinutes.toString(),
    );

    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom duration'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutes',
            suffixText: 'min',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value == null || value < 1 || value > 120) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a duration between 1 and 120 minutes'),
                  ),
                );
                return;
              }
              Navigator.pop(ctx, value);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    if (minutes != null) {
      onChanged(Duration(minutes: minutes));
    }
  }
}

class _DurationChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary50 : AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.gray200,
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.gray500,
            ),
          ),
        ),
      ),
    );
  }
}
