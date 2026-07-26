import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/utils/player_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/player_model.dart';
import '../providers/player_provider.dart';

class AddPlayerPage extends ConsumerStatefulWidget {
  final PlayerModel? player;

  const AddPlayerPage({super.key, this.player});

  @override
  ConsumerState<AddPlayerPage> createState() => _AddPlayerPageState();
}

// Named skill levels. null = "No skill level" (allowed per spec).
const _skillOptions = <String?>[
  null,
  'BEGINNER',
  'INTERMEDIATE',
  'ADVANCED',
  'EXPERT',
];

String _skillLabel(String? s) {
  switch (s) {
    case 'BEGINNER':
      return 'Beginner';
    case 'INTERMEDIATE':
      return 'Intermediate';
    case 'ADVANCED':
      return 'Advanced';
    case 'EXPERT':
      return 'Expert';
    default:
      return 'No level';
  }
}

class _AddPlayerPageState extends ConsumerState<AddPlayerPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  String? skill;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.player != null) {
      nameController.text = widget.player!.name;
      phoneController.text = widget.player?.phone ?? '';
      skill = widget.player!.skill;
    }
    // Rebuild the avatar preview as the name is typed.
    nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  bool get _canSave => nameController.text.trim().isNotEmpty && !saving;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => saving = true);
    final isEdit = widget.player != null;
    try {
      final repo = ref.read(playerRepositoryProvider);
      if (isEdit) {
        await repo.updatePlayer(
          widget.player!.id,
          nameController.text.trim(),
          phoneController.text.trim(),
          skillLabel: skill,
        );
      } else {
        await repo.createPlayer(
          name: nameController.text.trim(),
          phone: phoneController.text.trim(),
          skillLabel: skill,
        );
      }
      ref.invalidate(playerProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEdit ? 'Player updated' : 'Player added')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.player != null;
    final name = nameController.text.trim();
    // Preview colour: stable by id when editing, by typed name when new.
    final avatarColor = playerColor(widget.player?.id ?? name);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(isEdit ? 'Edit player' : 'New player')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // ── Live avatar preview — makes "who is this" obvious at a glance ──
          FadeSlideIn(
            child: Center(
              child: Column(
                children: [
                  _AvatarPreview(
                    name: name,
                    color: avatarColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name.isEmpty ? 'New player' : name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: name.isEmpty ? AppColors.gray400 : AppColors.gray800,
                    ),
                  ),
                  if (skill != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _skillLabel(skill),
                      style: TextStyle(
                        color: avatarColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),

          // ── Details ──────────────────────────────────────────────────────
          FadeSlideIn(
            delay: AppMotion.stagger,
            child: _FieldCard(
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'e.g. Arjun',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Skill as tappable chips (clearer than a dropdown) ─────────────
          FadeSlideIn(
            delay: AppMotion.stagger * 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Skill level',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _skillOptions.map((s) {
                    final selected = skill == s;
                    return GestureDetector(
                      onTap: () => setState(() => skill = s),
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.gray300,
                          ),
                        ),
                        child: Text(
                          _skillLabel(s),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.gray600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          FadeSlideIn(
            delay: AppMotion.stagger * 3,
            child: PrimaryButton(
              label: isEdit ? 'Update player' : 'Add player',
              icon: isEdit ? Icons.check : Icons.person_add_alt_1,
              loading: saving,
              onPressed: _canSave ? _save : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big circular avatar that previews the player's initials + colour live.
class _AvatarPreview extends StatelessWidget {
  final String name;
  final Color color;

  const _AvatarPreview({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    final initials = name.isEmpty ? '?' : playerInitials(name);
    return AnimatedContainer(
      duration: AppMotion.medium,
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.25)!],
        ),
        shape: BoxShape.circle,
        boxShadow: [AppTheme.glow(color)],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 34,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  final List<Widget> children;
  const _FieldCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.gray200),
        boxShadow: [AppTheme.shadowSm],
      ),
      child: Column(children: children),
    );
  }
}
