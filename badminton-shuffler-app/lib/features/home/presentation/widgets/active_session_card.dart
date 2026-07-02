import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/rotation_type_selector.dart';
import '../../../../shared/widgets/selection_banner.dart';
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
    }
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
        );
      } else {
        await repo.createSession(
          title: titleController.text.trim(),
          description: descriptionController.text.trim(),
          totalCourts: courts,
          maxPlayers: players,
          rotationType: rotationType.value,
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
              decoration: const InputDecoration(labelText: 'Session name *'),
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
                if (n == null) return 'Enter a valid number';
                if (n < 4) return 'Minimum 4 players';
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
