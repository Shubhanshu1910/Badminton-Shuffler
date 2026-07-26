import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/game_mode_selector.dart';
import '../../../../shared/widgets/rotation_type_selector.dart';
import '../../../../shared/widgets/scoring_mode_selector.dart';
import '../../../../shared/widgets/selection_banner.dart';
import '../../../../shared/widgets/skill_mode_selector.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/session_model.dart';
import '../providers/session_provider.dart';

class AddSessionPage extends ConsumerStatefulWidget {
  final SessionModel? session;

  const AddSessionPage({super.key, this.session});

  @override
  ConsumerState<AddSessionPage> createState() => _AddSessionPageState();
}

class _AddSessionPageState extends ConsumerState<AddSessionPage> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final courtController = TextEditingController(text: '2');
  final playerController = TextEditingController(text: '8');
  bool saving = false;
  RotationTypeOption rotationType = RotationTypeOption.roundRobin;
  GameModeOption gameMode = GameModeOption.doubles;
  ScoringModeOption scoringMode = ScoringModeOption.simple;
  SkillModeOption skillMode = SkillModeOption.none;

  @override
  void initState() {
    super.initState();
    if (widget.session != null) {
      titleController.text = widget.session!.title;
      descriptionController.text = widget.session!.description ?? '';
      courtController.text = widget.session!.totalCourts.toString();
      playerController.text = widget.session!.maxPlayers.toString();
      rotationType = RotationTypeOption.fromValue(
        widget.session!.rotationType,
      );
      gameMode = GameModeOption.fromValue(
        widget.session!.gameMode,
      );
      scoringMode = ScoringModeOption.fromValue(
        widget.session!.scoringMode,
      );
      skillMode = SkillModeOption.fromValue(
        widget.session!.skillMode,
      );
    } else {
      // New session: prefill a smart, contextual name the user can keep or swap.
      titleController.text = _suggestName();
    }
  }

  /// Generate a friendly, contextual session name from day + time of day, with
  /// a little variety so repeated taps feel fresh.
  static const _vibes = [
    'Smash', 'Rally', 'Shuttle', 'Drop Shot', 'Clash',
    'Session', 'Games', 'Meetup', 'Open Play', 'Showdown',
  ];

  String _suggestName() {
    final now = DateTime.now();
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];
    final day = days[now.weekday - 1];
    final partOfDay = now.hour < 12
        ? 'Morning'
        : now.hour < 17
            ? 'Afternoon'
            : 'Night';
    // Rotate the vibe word by minute so the suggest button gives variety.
    final vibe = _vibes[(now.minute + now.second) % _vibes.length];
    // Mix a couple of styles.
    final styles = <String>[
      '$day $vibe',
      '$day $partOfDay $vibe',
      '$vibe · $day',
    ];
    return styles[(now.second) % styles.length];
  }

  void _suggestNewName() {
    setState(() => titleController.text = _suggestName());
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    courtController.dispose();
    playerController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => saving = true);

    try {
      final repo = ref.read(sessionRepositoryProvider);
      final courts = int.parse(courtController.text);
      final players = int.parse(playerController.text);

      if (widget.session != null) {
        await repo.updateSession(
          widget.session!.id,
          titleController.text.trim(),
          descriptionController.text.trim(),
          courts,
          players,
          rotationType: rotationType.value,
          gameMode: gameMode.value,
          scoringMode: scoringMode.value,
          skillMode: skillMode.value,
        );
      } else {
        await repo.createSession(
          title: titleController.text.trim(),
          description: descriptionController.text.trim(),
          totalCourts: courts,
          maxPlayers: players,
          rotationType: rotationType.value,
          gameMode: gameMode.value,
          scoringMode: scoringMode.value,
          skillMode: skillMode.value,
        );
      }

      ref.invalidate(sessionProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.session != null
                  ? 'Session updated'
                  : 'Session created',
            ),
          ),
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
    final isEdit = widget.session != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Session' : 'Session setup'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: List.generate(3, (i) {
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: i == 0 ? AppColors.primary : AppColors.gray200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: 'Session name *',
                helperText: 'Tap the ✨ to suggest a name',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.auto_awesome),
                  color: AppColors.primary,
                  tooltip: 'Suggest a name',
                  onPressed: _suggestNewName,
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            GameModeSelector(
              selected: gameMode,
              onChanged: (v) => setState(() => gameMode = v),
            ),
            const SizedBox(height: 16),
            ScoringModeSelector(
              selected: scoringMode,
              onChanged: (v) => setState(() => scoringMode = v),
            ),
            const SizedBox(height: 16),
            SkillModeSelector(
              selected: skillMode,
              onChanged: (v) => setState(() => skillMode = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: courtController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total courts *'),
              validator: (v) {
                final n = int.tryParse(v ?? '');
                if (n == null) return 'Enter a valid number';
                if (n < 1) return 'Minimum 1 court';
                if (n > 20) return 'Maximum 20 courts';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: playerController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max players *'),
              validator: (v) {
                final n = int.tryParse(v ?? '');
                final minPlayers =
                    gameMode == GameModeOption.singles ? 2 : 4;
                if (n == null) return 'Enter a valid number';
                if (n < minPlayers) return 'Minimum $minPlayers players';
                if (n > 50) return 'Maximum 50 players';
                return null;
              },
            ),
            const SizedBox(height: 16),
            RotationTypeSelector(
              selected: rotationType,
              onChanged: (v) => setState(() => rotationType = v),
            ),
            const SizedBox(height: 16),
            const InfoBanner(
              message:
                  'Max players and courts define session limits. Assign specific players and courts after creating the session.',
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: isEdit ? 'Update Session' : 'Create Session',
              loading: saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
