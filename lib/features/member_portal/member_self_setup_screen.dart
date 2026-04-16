import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:aaveg/core/constants/app_colors.dart';

/// Shown when a member logs in but has no profile yet.
/// They fill in basic details → a member doc is created → access granted.
class MemberSelfSetupScreen extends StatefulWidget {
  const MemberSelfSetupScreen({super.key});

  @override
  State<MemberSelfSetupScreen> createState() => _MemberSelfSetupScreenState();
}

class _MemberSelfSetupScreenState extends State<MemberSelfSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _currentWeightCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController();

  String _gender = 'Male';
  String _goal = 'loss';
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _currentWeightCtrl.dispose();
    _targetWeightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final phone = user.phoneNumber ?? '';

      await FirebaseFirestore.instance.collection('members').add({
        'name': _nameCtrl.text.trim(),
        'phone': phone,
        'age': int.parse(_ageCtrl.text.trim()),
        'gender': _gender,
        'heightCm': double.parse(_heightCtrl.text.trim()),
        'startWeight': double.parse(_currentWeightCtrl.text.trim()),
        'currentWeight': double.parse(_currentWeightCtrl.text.trim()),
        'targetWeight': double.parse(_targetWeightCtrl.text.trim()),
        'weightGoal': _goal,
        'status': 'active',        // self-registered = active immediately
        'coachId': '',              // no coach assigned
        'joinedAt': FieldValue.serverTimestamp(),
        'currentStreak': 0,
        'longestStreak': 0,
        'totalAttendance': 0,
        'hasLoggedToday': false,
        'selfRegistered': true,
      });

      if (mounted) context.go('/member-portal');
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B1D13), Color(0xFF1B3A26)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('👋  Welcome!',
                          style: TextStyle(color: AppColors.gold, fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text(
                        'Set up your Personal Health Assistant.\nTrack food, exercise & progress — for life.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                _label('Your Name'),
                _field(_nameCtrl, 'e.g. Priya Sharma', validator: (v) => v!.trim().isEmpty ? 'Required' : null),
                const SizedBox(height: 16),

                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Age'),
                    _field(_ageCtrl, 'e.g. 28',
                        type: TextInputType.number,
                        validator: (v) => int.tryParse(v ?? '') == null ? 'Enter age' : null),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Height (cm)'),
                    _field(_heightCtrl, 'e.g. 165',
                        type: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => double.tryParse(v ?? '') == null ? 'Enter height' : null),
                  ])),
                ]),
                const SizedBox(height: 16),

                _label('Gender'),
                const SizedBox(height: 8),
                Row(children: ['Male', 'Female', 'Other'].map((g) => Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(g),
                    selected: _gender == g,
                    onSelected: (_) => setState(() => _gender = g),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _gender == g ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: AppColors.surface,
                  ),
                )).toList()),
                const SizedBox(height: 16),

                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Current Weight (kg)'),
                    _field(_currentWeightCtrl, 'e.g. 75',
                        type: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => double.tryParse(v ?? '') == null ? 'Enter weight' : null),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Target Weight (kg)'),
                    _field(_targetWeightCtrl, 'e.g. 65',
                        type: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => double.tryParse(v ?? '') == null ? 'Enter target' : null),
                  ])),
                ]),
                const SizedBox(height: 16),

                _label('Goal'),
                const SizedBox(height: 8),
                Row(children: [
                  _goalChip('Weight Loss', 'loss', Icons.trending_down),
                  const SizedBox(width: 10),
                  _goalChip('Weight Gain', 'gain', Icons.trending_up),
                  const SizedBox(width: 10),
                  _goalChip('Maintain', 'maintenance', Icons.balance),
                ]),
                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.darkBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _saving
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(color: AppColors.darkBg, strokeWidth: 2))
                        : const Text('Start My Wellness Journey',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      if (context.mounted) context.go('/auth');
                    },
                    child: const Text('Sign Out', style: TextStyle(color: Colors.white38)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: const TextStyle(
      color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 13)),
  );

  Widget _field(TextEditingController ctrl, String hint,
      {TextInputType type = TextInputType.text, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white.withOpacity(0.07),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        errorStyle: const TextStyle(color: AppColors.error),
      ),
    );
  }

  Widget _goalChip(String label, String value, IconData icon) {
    final selected = _goal == value;
    return GestureDetector(
      onTap: () => setState(() => _goal = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.2) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.white.withOpacity(0.15),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: selected ? AppColors.primary : Colors.white54),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(
            fontSize: 12,
            color: selected ? AppColors.primary : Colors.white54,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          )),
        ]),
      ),
    );
  }
}
