import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class BodyParametersScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  const BodyParametersScreen(
      {super.key, required this.memberId, required this.memberName});

  @override
  State<BodyParametersScreen> createState() => _BodyParametersScreenState();
}

class _BodyParametersScreenState extends State<BodyParametersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  // Form controllers
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _visceralCtrl = TextEditingController();
  final _subcutCtrl = TextEditingController();
  final _bodyFatCtrl = TextEditingController();
  final _bodyAgeCtrl = TextEditingController();
  final _muscleMassCtrl = TextEditingController();
  final _bmrCtrl = TextEditingController();

  bool _saving = false;
  bool _scanning = false;
  static const _geminiKey = 'AIzaSyBVkoWKkWXZDZe3C8SbNaw4szUd9TObxuI';

  double get _weight => double.tryParse(_weightCtrl.text) ?? 0;
  double get _height => double.tryParse(_heightCtrl.text) ?? 0;
  double get _bmi =>
      _height > 0 ? _weight / ((_height / 100) * (_height / 100)) : 0;
  double _pctToKg(String pct) =>
      _weight * (double.tryParse(pct) ?? 0) / 100;

  String _bmiLabel() {
    if (_bmi < 18.5) return 'Underweight';
    if (_bmi < 25) return 'Normal';
    if (_bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor() {
    if (_bmi < 18.5) return AppColors.info;
    if (_bmi < 25) return AppColors.success;
    if (_bmi < 30) return AppColors.warning;
    return AppColors.error;
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    for (final c in [
      _weightCtrl, _heightCtrl, _visceralCtrl, _subcutCtrl,
      _bodyFatCtrl, _bodyAgeCtrl, _muscleMassCtrl, _bmrCtrl
    ]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final c in [
      _weightCtrl, _heightCtrl, _visceralCtrl, _subcutCtrl,
      _bodyFatCtrl, _bodyAgeCtrl, _muscleMassCtrl, _bmrCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_weightCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter at least body weight')));
      return;
    }
    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
      await FirebaseFirestore.instance
          .collection('body_params')
          .add({
        'memberId': widget.memberId,
        'coachId': uid,
        'recordedAt': Timestamp.now(),
        'weight': _weight,
        'heightCm': double.tryParse(_heightCtrl.text) ?? 0,
        'bmi': double.parse(_bmi.toStringAsFixed(1)),
        'visceralFatPct': double.tryParse(_visceralCtrl.text) ?? 0,
        'visceralFatKg': _pctToKg(_visceralCtrl.text),
        'subcutaneousFatPct': double.tryParse(_subcutCtrl.text) ?? 0,
        'subcutaneousFatKg': _pctToKg(_subcutCtrl.text),
        'bodyFatPct': double.tryParse(_bodyFatCtrl.text) ?? 0,
        'bodyFatKg': _pctToKg(_bodyFatCtrl.text),
        'muscleMassPct': double.tryParse(_muscleMassCtrl.text) ?? 0,
        'muscleMassKg': _pctToKg(_muscleMassCtrl.text),
        'bodyAge': int.tryParse(_bodyAgeCtrl.text) ?? 0,
        'bmr': int.tryParse(_bmrCtrl.text) ?? 0,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Body parameters saved!'),
                backgroundColor: AppColors.success));
        _tabs.animateTo(1);
        for (final c in [
          _weightCtrl, _heightCtrl, _visceralCtrl, _subcutCtrl,
          _bodyFatCtrl, _bodyAgeCtrl, _muscleMassCtrl, _bmrCtrl
        ]) {
          c.clear();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() => _saving = false);
  }

  Future<void> _scanInBody() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (picked == null) return;

    setState(() => _scanning = true);
    try {
      final bytes = await File(picked.path).readAsBytes();
      final b64 = base64Encode(bytes);

      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$_geminiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [
              {'text': 'This is an InBody or body composition result sheet. Extract these values as a JSON object: weight_kg, height_cm, body_fat_pct, visceral_fat (number), subcutaneous_fat_pct, muscle_mass_pct (skeletal muscle mass as % of weight), body_age, bmr_kcal. Use 0 for any value not found. Return ONLY the JSON, no explanation.'},
              {'inline_data': {'mime_type': 'image/jpeg', 'data': b64}}
            ]
          }],
          'generationConfig': {'temperature': 0.1}
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final text = (data['candidates'][0]['content']['parts'][0]['text'] as String)
            .replaceAll('```json', '').replaceAll('```', '').trim();
        final vals = jsonDecode(text) as Map<String, dynamic>;

        setState(() {
          if ((vals['weight_kg'] ?? 0) > 0) _weightCtrl.text = '${vals['weight_kg']}';
          if ((vals['height_cm'] ?? 0) > 0) _heightCtrl.text = '${vals['height_cm']}';
          if ((vals['body_fat_pct'] ?? 0) > 0) _bodyFatCtrl.text = '${vals['body_fat_pct']}';
          if ((vals['visceral_fat'] ?? 0) > 0) _visceralCtrl.text = '${vals['visceral_fat']}';
          if ((vals['subcutaneous_fat_pct'] ?? 0) > 0) _subcutCtrl.text = '${vals['subcutaneous_fat_pct']}';
          if ((vals['muscle_mass_pct'] ?? 0) > 0) _muscleMassCtrl.text = '${vals['muscle_mass_pct']}';
          if ((vals['body_age'] ?? 0) > 0) _bodyAgeCtrl.text = '${vals['body_age']}';
          if ((vals['bmr_kcal'] ?? 0) > 0) _bmrCtrl.text = '${vals['bmr_kcal']}';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('InBody data extracted! Review and save.'),
            backgroundColor: AppColors.success,
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan failed: $e')),
        );
      }
    }
    setState(() => _scanning = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName} — Body Params'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: 'Log Today'), Tab(text: 'History')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_buildForm(), _buildHistory()],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // InBody Scan Banner
          GestureDetector(
            onTap: _scanning ? null : _scanInBody,
            child: Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.darkBg, AppColors.darkSurface],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12)],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldDark]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _scanning
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.document_scanner_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _scanning ? 'Reading InBody sheet...' : 'Scan InBody Sheet',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Take photo of InBody printout — AI fills all fields',
                          style: TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.camera_alt_rounded, color: Colors.white54, size: 20),
                ],
              ),
            ),
          ),

          _sectionTitle('Basic Measurements'),
          Row(
            children: [
              Expanded(
                  child: _field(_weightCtrl, 'Body Weight', 'kg',
                      icon: Icons.monitor_weight)),
              const SizedBox(width: 12),
              Expanded(
                  child: _field(_heightCtrl, 'Height', 'cm',
                      icon: Icons.height)),
            ],
          ),
          if (_bmi > 0)
            _bmiCard(),
          const SizedBox(height: 16),
          _sectionTitle('Body Composition (enter %)'),
          const Text(
            'App auto-converts % → kg based on body weight',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _pctField(_bodyFatCtrl, 'Body Fat', Icons.water_drop,
              AppColors.warning),
          _pctField(_visceralCtrl, 'Visceral Fat', Icons.circle,
              AppColors.error),
          _pctField(_subcutCtrl, 'Subcutaneous Fat', Icons.layers,
              AppColors.accent),
          _pctField(_muscleMassCtrl, 'Muscle Mass', Icons.fitness_center,
              AppColors.success),
          const SizedBox(height: 16),
          _sectionTitle('Other Parameters'),
          Row(
            children: [
              Expanded(
                  child: _field(_bodyAgeCtrl, 'Body Age', 'yrs',
                      icon: Icons.person, isInt: true)),
              const SizedBox(width: 12),
              Expanded(
                  child: _field(_bmrCtrl, 'BMR', 'kcal/day',
                      icon: Icons.local_fire_department, isInt: true)),
            ],
          ),
          if (_weight > 0) _summaryCard(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save),
              label:
                  Text(_saving ? 'Saving...' : 'Save Body Parameters'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 8),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary)),
      );

  Widget _field(TextEditingController ctrl, String label, String unit,
      {required IconData icon, bool isInt = false}) {
    return TextField(
      controller: ctrl,
      keyboardType:
          isInt ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
      ),
    );
  }

  Widget _pctField(
      TextEditingController ctrl, String label, IconData icon, Color color) {
    final pct = double.tryParse(ctrl.text) ?? 0;
    final kg = _pctToKg(ctrl.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: label,
                suffixText: '%',
                prefixIcon: Icon(icon, size: 18, color: color),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    pct > 0 ? '${kg.toStringAsFixed(1)} kg' : '— kg',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: color, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  Text('= ${pct.toStringAsFixed(1)}%',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bmiCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _bmiColor().withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _bmiColor().withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.calculate, color: _bmiColor()),
          const SizedBox(width: 8),
          Text('BMI: ${_bmi.toStringAsFixed(1)}',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _bmiColor(),
                  fontSize: 16)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: _bmiColor().withOpacity(0.15),
                borderRadius: BorderRadius.circular(8)),
            child: Text(_bmiLabel(),
                style: TextStyle(
                    color: _bmiColor(),
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    final bf = _pctToKg(_bodyFatCtrl.text);
    final mm = _pctToKg(_muscleMassCtrl.text);
    final lean = _weight - bf;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00A651), Color(0xFF007A3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Body Composition Summary',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 12),
          _summaryRow('Total Weight', '${_weight.toStringAsFixed(1)} kg',
              Colors.white),
          if (bf > 0)
            _summaryRow('Body Fat',
                '${_bodyFatCtrl.text}% = ${bf.toStringAsFixed(1)} kg',
                Colors.orangeAccent),
          if (mm > 0)
            _summaryRow('Muscle Mass',
                '${_muscleMassCtrl.text}% = ${mm.toStringAsFixed(1)} kg',
                Colors.greenAccent),
          if (lean > 0 && bf > 0)
            _summaryRow('Lean Mass', '${lean.toStringAsFixed(1)} kg',
                Colors.lightBlueAccent),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
            Text(value,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      );

  Widget _buildHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('body_params')
          .where('memberId', isEqualTo: widget.memberId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data?.docs ?? [];
        docs.sort((a, b) {
          final at = (a['recordedAt'] as Timestamp).toDate();
          final bt = (b['recordedAt'] as Timestamp).toDate();
          return bt.compareTo(at);
        });
        if (docs.isEmpty) {
          return const Center(
              child: Text('No records yet. Log body parameters above.',
                  style: TextStyle(color: AppColors.textSecondary)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data() as Map<String, dynamic>;
            final date = (d['recordedAt'] as Timestamp).toDate();
            final w = (d['weight'] ?? 0).toDouble();
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('dd MMM yyyy').format(date),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary),
                        ),
                        Text('${w.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    if ((d['bmi'] ?? 0) > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                          'BMI: ${(d['bmi'] as num?)?.toStringAsFixed(1) ?? '—'}  •  Body Age: ${d['bodyAge'] ?? '—'}  •  BMR: ${(d['bmr'] as num?)?.toInt() ?? '—'} kcal',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                    ],
                    const Divider(height: 16),
                    _histRow('💧 Body Fat',
                        d['bodyFatPct'], d['bodyFatKg'], AppColors.warning),
                    _histRow('🔴 Visceral Fat',
                        d['visceralFatPct'], d['visceralFatKg'], AppColors.error),
                    _histRow('🟡 Subcut. Fat',
                        d['subcutaneousFatPct'], d['subcutaneousFatKg'],
                        AppColors.accent),
                    _histRow('💪 Muscle Mass',
                        d['muscleMassPct'], d['muscleMassKg'], AppColors.success),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _histRow(String label, dynamic pct, dynamic kg, Color color) {
    if ((pct ?? 0) == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          Text(
            '${(pct as num).toStringAsFixed(1)}%  =  ${(kg as num).toStringAsFixed(2)} kg',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
