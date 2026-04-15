import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/weight_log_model.dart';
import '../../core/models/member_model.dart';
import '../../core/providers/members_provider.dart';

class LogWeightScreen extends ConsumerStatefulWidget {
  final String memberId;
  final String memberName;

  const LogWeightScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  ConsumerState<LogWeightScreen> createState() => _LogWeightScreenState();
}

class _LogWeightScreenState extends ConsumerState<LogWeightScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _weightCtrl = TextEditingController();
  final _bodyFatCtrl = TextEditingController();
  final _muscleMassCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();
  final _hipsCtrl = TextEditingController();
  final _chestCtrl = TextEditingController();
  final _waterCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _mood;
  int? _energyLevel;
  bool _showMeasurements = false;
  bool _saving = false;

  final _moods = ['great', 'good', 'okay', 'bad'];
  final _moodEmojis = ['😄', '😊', '😐', '😔'];

  @override
  void dispose() {
    _weightCtrl.dispose();
    _bodyFatCtrl.dispose();
    _muscleMassCtrl.dispose();
    _waistCtrl.dispose();
    _hipsCtrl.dispose();
    _chestCtrl.dispose();
    _waterCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Log — ${widget.memberName}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionCard(
              title: 'Weight',
              icon: Icons.monitor_weight_outlined,
              child: Column(
                children: [
                  _buildTextField(
                    controller: _weightCtrl,
                    label: 'Current Weight (kg)',
                    suffix: 'kg',
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _bodyFatCtrl,
                          label: 'Body Fat %',
                          suffix: '%',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          controller: _muscleMassCtrl,
                          label: 'Muscle (kg)',
                          suffix: 'kg',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Body measurements (collapsible)
            _SectionCard(
              title: 'Body Measurements',
              icon: Icons.straighten,
              trailing: Switch(
                value: _showMeasurements,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _showMeasurements = v),
              ),
              child: _showMeasurements
                  ? Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _chestCtrl,
                                label: 'Chest (cm)',
                                suffix: 'cm',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildTextField(
                                controller: _waistCtrl,
                                label: 'Waist (cm)',
                                suffix: 'cm',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _hipsCtrl,
                          label: 'Hips (cm)',
                          suffix: 'cm',
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    )
                  : const Text('Enable to log measurements',
                      style: TextStyle(color: AppColors.textSecondary)),
            ),
            const SizedBox(height: 16),

            // Daily habits
            _SectionCard(
              title: 'Daily Habits',
              icon: Icons.wb_sunny_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTextField(
                    controller: _waterCtrl,
                    label: 'Water intake (L)',
                    suffix: 'L',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  const Text('Mood',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(4, (i) {
                      final selected = _mood == _moods[i];
                      return GestureDetector(
                        onTap: () => setState(() => _mood = _moods[i]),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withOpacity(0.15)
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(_moodEmojis[i],
                                  style: const TextStyle(fontSize: 24)),
                              Text(_moods[i],
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  const Text('Energy Level',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(5, (i) {
                      final lvl = i + 1;
                      final selected = _energyLevel == lvl;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _energyLevel = lvl),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.background,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '$lvl',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            _SectionCard(
              title: 'Coach Notes',
              icon: Icons.note_outlined,
              child: TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Any observations, feedback...',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.cardBorder)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.primary)),
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Save Log',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.cardBorder)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary)),
        filled: true,
        fillColor: AppColors.background,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final log = WeightLog(
        id: '',
        memberId: widget.memberId,
        coachId: uid,
        loggedAt: DateTime.now(),
        weight: double.parse(_weightCtrl.text.trim()),
        bodyFatPercent: _bodyFatCtrl.text.isNotEmpty
            ? double.tryParse(_bodyFatCtrl.text)
            : null,
        muscleMassKg: _muscleMassCtrl.text.isNotEmpty
            ? double.tryParse(_muscleMassCtrl.text)
            : null,
        waterIntakeLiters: _waterCtrl.text.isNotEmpty
            ? double.tryParse(_waterCtrl.text)
            : null,
        chest: _chestCtrl.text.isNotEmpty
            ? double.tryParse(_chestCtrl.text)
            : null,
        waist: _waistCtrl.text.isNotEmpty
            ? double.tryParse(_waistCtrl.text)
            : null,
        hips: _hipsCtrl.text.isNotEmpty
            ? double.tryParse(_hipsCtrl.text)
            : null,
        mood: _mood,
        energyLevel: _energyLevel,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        loggedByCoach: true,
      );

      await ref.read(memberServiceProvider).addWeightLog(log);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Weight log saved!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    setState(() => _saving = false);
  }
}

// ── Section Card ─────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
