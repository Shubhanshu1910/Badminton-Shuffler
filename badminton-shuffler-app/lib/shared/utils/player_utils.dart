import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

Color playerColor(String id) {
  final hash = id.hashCode.abs();
  return AppColors.playerPalette[hash % AppColors.playerPalette.length];
}

String playerInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    return parts.first.length >= 2
        ? parts.first.substring(0, 2).toUpperCase()
        : parts.first.toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String skillLabel(int level) {
  if (level >= 4) return 'Advanced';
  if (level >= 3) return 'Intermediate';
  if (level >= 2) return 'Beginner+';
  return 'Beginner';
}
