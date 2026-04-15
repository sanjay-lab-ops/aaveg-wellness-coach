import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class DailyLogScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  const DailyLogScreen({super.key, required this.memberId, required this.memberName});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  static const _geminiKey = 'AIzaSyBVkoWKkWXZDZe3C8SbNaw4szUd9TObxuI';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName} — Daily Log'),
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          indicatorColor: AppColors.gold,
          tabs: const [
            Tab(icon: Icon(Icons.restaurant_rounded, size: 18), text: 'Food'),
            Tab(icon: Icon(Icons.fitness_center_rounded, size: 18), text: 'Exercise'),
            Tab(icon: Icon(Icons.insights_rounded, size: 18), text: 'Summary'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _FoodTab(memberId: widget.memberId, today: _today, geminiKey: _geminiKey),
          _ExerciseTab(memberId: widget.memberId, today: _today),
          _SummaryTab(memberId: widget.memberId, today: _today, geminiKey: _geminiKey),
        ],
      ),
    );
  }
}

// ── Food Tab ──────────────────────────────────────────────────────────────────
class _FoodTab extends StatefulWidget {
  final String memberId;
  final String today;
  final String geminiKey;
  const _FoodTab({required this.memberId, required this.today, required this.geminiKey});

  @override
  State<_FoodTab> createState() => _FoodTabState();
}

class _FoodTabState extends State<_FoodTab> {
  final _foodCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  String _meal = 'breakfast';
  bool _saving = false;
  bool _scanning = false;

  final _meals = ['breakfast', 'lunch', 'dinner', 'snack'];
  final _mealIcons = {'breakfast': '🌅', 'lunch': '☀️', 'dinner': '🌙', 'snack': '🍎'};

  Future<void> _scanFood() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked == null) return;
    setState(() => _scanning = true);
    try {
      final bytes = await File(picked.path).readAsBytes();
      final b64 = base64Encode(bytes);
      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${widget.geminiKey}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [
              {'text': 'Identify the food in this image and estimate its nutrition. Return ONLY a JSON object with: food_name (string), calories (number), protein_g (number), carbs_g (number), fat_g (number). Be concise, single serving estimate.'},
              {'inline_data': {'mime_type': 'image/jpeg', 'data': b64}},
            ]
          }],
          'generationConfig': {'temperature': 0.2},
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final text = (data['candidates'][0]['content']['parts'][0]['text'] as String)
            .replaceAll('```json', '').replaceAll('```', '').trim();
        final vals = jsonDecode(text);
        setState(() {
          _foodCtrl.text = vals['food_name'] ?? '';
          _calCtrl.text = '${vals['calories'] ?? ''}';
          _proteinCtrl.text = '${vals['protein_g'] ?? ''}';
          _carbsCtrl.text = '${vals['carbs_g'] ?? ''}';
          _fatCtrl.text = '${vals['fat_g'] ?? ''}';
        });
      }
    } catch (_) {}
    setState(() => _scanning = false);
  }

  Future<void> _save() async {
    if (_foodCtrl.text.isEmpty || _calCtrl.text.isEmpty) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('daily_food_logs').add({
        'memberId': widget.memberId,
        'date': widget.today,
        'meal': _meal,
        'food': _foodCtrl.text.trim(),
        'calories': int.tryParse(_calCtrl.text) ?? 0,
        'protein': double.tryParse(_proteinCtrl.text) ?? 0,
        'carbs': double.tryParse(_carbsCtrl.text) ?? 0,
        'fat': double.tryParse(_fatCtrl.text) ?? 0,
        'loggedAt': Timestamp.now(),
        'loggedBy': FirebaseAuth.instance.currentUser?.uid ?? '',
      });
      _foodCtrl.clear(); _calCtrl.clear(); _proteinCtrl.clear(); _carbsCtrl.clear(); _fatCtrl.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food logged!'), backgroundColor: AppColors.success));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('daily_food_logs')
          .where('memberId', isEqualTo: widget.memberId)
          .where('date', isEqualTo: widget.today)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        docs.sort((a, b) => (b['loggedAt'] as Timestamp).compareTo(a['loggedAt'] as Timestamp));
        final totalCal = docs.fold<int>(0, (s, d) => s + ((d['calories'] as num?)?.toInt() ?? 0));
        final totalProtein = docs.fold<double>(0, (s, d) => s + ((d['protein'] as num?)?.toDouble() ?? 0));
        final totalCarbs = docs.fold<double>(0, (s, d) => s + ((d['carbs'] as num?)?.toDouble() ?? 0));
        final totalFat = docs.fold<double>(0, (s, d) => s + ((d['fat'] as num?)?.toDouble() ?? 0));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Today's totals
            if (docs.isNotEmpty) _buildTotalsCard(totalCal, totalProtein, totalCarbs, totalFat),
            if (docs.isNotEmpty) const SizedBox(height: 16),

            // Scan food banner
            GestureDetector(
              onTap: _scanning ? null : _scanFood,
              child: Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.darkBg, AppColors.darkSurface]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldDark]), borderRadius: BorderRadius.circular(12)),
                      child: _scanning
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Scan Food with AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('Take photo → AI detects food + calories', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ])),
                  ],
                ),
              ),
            ),

            // Add food form
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Log Food', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  // Meal selector
                  Row(
                    children: _meals.map((m) {
                      final sel = m == _meal;
                      return Expanded(child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _meal = m),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(children: [
                              Text(_mealIcons[m]!, style: const TextStyle(fontSize: 16)),
                              Text(m[0].toUpperCase() + m.substring(1),
                                  style: TextStyle(fontSize: 9, color: sel ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.w700)),
                            ]),
                          ),
                        ),
                      ));
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _foodCtrl, decoration: const InputDecoration(labelText: 'Food name', prefixIcon: Icon(Icons.restaurant_menu_rounded, size: 18))),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(controller: _calCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Calories', suffixText: 'kcal'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _proteinCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Protein', suffixText: 'g'))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: _carbsCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Carbs', suffixText: 'g'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _fatCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Fat', suffixText: 'g'))),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: Text(_saving ? 'Saving...' : 'Add Food Entry'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            if (docs.isNotEmpty) ...[
              const Text("Today's Food Log", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              ...docs.map((d) => _FoodTile(doc: d)),
            ] else
              const Center(child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text('No food logged today.\nTap "Scan Food" or add manually above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, height: 1.6)),
              )),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _buildTotalsCard(int cal, double protein, double carbs, double fat) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Today's Intake", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            Text('$cal kcal', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 18)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _macroChip('Protein', '${protein.toStringAsFixed(0)}g', Colors.greenAccent),
            const SizedBox(width: 8),
            _macroChip('Carbs', '${carbs.toStringAsFixed(0)}g', Colors.orangeAccent),
            const SizedBox(width: 8),
            _macroChip('Fat', '${fat.toStringAsFixed(0)}g', Colors.pinkAccent),
          ]),
        ],
      ),
    );
  }

  Widget _macroChip(String label, String val, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Text(val, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}

class _FoodTile extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _FoodTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final meal = data['meal'] ?? 'snack';
    final mealIcons = {'breakfast': '🌅', 'lunch': '☀️', 'dinner': '🌙', 'snack': '🍎'};
    final cal = (data['calories'] as num?)?.toInt() ?? 0;

    return Dismissible(
      key: Key(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) => doc.reference.delete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Text(mealIcons[meal] ?? '🍽️', style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(data['food'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text('${meal[0].toUpperCase()}${meal.substring(1)} • P:${(data['protein'] as num?)?.toStringAsFixed(0) ?? 0}g  C:${(data['carbs'] as num?)?.toStringAsFixed(0) ?? 0}g  F:${(data['fat'] as num?)?.toStringAsFixed(0) ?? 0}g',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$cal\nkcal', textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary, height: 1.2)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Exercise Tab ──────────────────────────────────────────────────────────────
class _ExerciseTab extends StatefulWidget {
  final String memberId;
  final String today;
  const _ExerciseTab({required this.memberId, required this.today});

  @override
  State<_ExerciseTab> createState() => _ExerciseTabState();
}

class _ExerciseTabState extends State<_ExerciseTab> {
  String _type = 'walk';
  final _durationCtrl = TextEditingController();
  final _customCtrl = TextEditingController();
  bool _saving = false;

  final _exercises = [
    {'key': 'walk', 'label': 'Walk', 'icon': '🚶', 'calPerMin': 4.5},
    {'key': 'run', 'label': 'Run', 'icon': '🏃', 'calPerMin': 10.0},
    {'key': 'cycle', 'label': 'Cycle', 'icon': '🚴', 'calPerMin': 8.0},
    {'key': 'yoga', 'label': 'Yoga', 'icon': '🧘', 'calPerMin': 3.5},
    {'key': 'gym', 'label': 'Gym', 'icon': '🏋️', 'calPerMin': 7.0},
    {'key': 'swim', 'label': 'Swim', 'icon': '🏊', 'calPerMin': 9.0},
    {'key': 'dance', 'label': 'Dance', 'icon': '💃', 'calPerMin': 6.0},
    {'key': 'other', 'label': 'Other', 'icon': '⚡', 'calPerMin': 5.0},
  ];

  double get _calPerMin => (_exercises.firstWhere((e) => e['key'] == _type, orElse: () => {'calPerMin': 5.0})['calPerMin'] as double);
  int get _estimatedCal => ((_calPerMin * (double.tryParse(_durationCtrl.text) ?? 0))).toInt();

  Future<void> _save() async {
    final dur = int.tryParse(_durationCtrl.text) ?? 0;
    if (dur <= 0) return;
    setState(() => _saving = true);
    try {
      final exLabel = _type == 'other' && _customCtrl.text.isNotEmpty
          ? _customCtrl.text.trim()
          : (_exercises.firstWhere((e) => e['key'] == _type)['label'] as String);
      await FirebaseFirestore.instance.collection('daily_exercise_logs').add({
        'memberId': widget.memberId,
        'date': widget.today,
        'exercise': exLabel,
        'type': _type,
        'durationMinutes': dur,
        'caloriesBurned': _estimatedCal,
        'loggedAt': Timestamp.now(),
        'loggedBy': FirebaseAuth.instance.currentUser?.uid ?? '',
      });
      _durationCtrl.clear(); _customCtrl.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exercise logged!'), backgroundColor: AppColors.success));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('daily_exercise_logs')
          .where('memberId', isEqualTo: widget.memberId)
          .where('date', isEqualTo: widget.today)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final totalCal = docs.fold<int>(0, (s, d) => s + ((d['caloriesBurned'] as num?)?.toInt() ?? 0));
        final totalMin = docs.fold<int>(0, (s, d) => s + ((d['durationMinutes'] as num?)?.toInt() ?? 0));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (docs.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1A1A2E), Color(0xFF16213E)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _exStat('🔥', '$totalCal', 'kcal burned'),
                    _exStat('⏱️', '$totalMin', 'minutes'),
                    _exStat('🏅', '${docs.length}', 'activities'),
                  ],
                ),
              ),
            ],

            // Exercise type picker
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Log Exercise', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.1,
                    children: _exercises.map((e) {
                      final sel = e['key'] == _type;
                      return GestureDetector(
                        onTap: () => setState(() => _type = e['key'] as String),
                        child: Container(
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary.withOpacity(0.12) : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 1.5),
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(e['icon'] as String, style: const TextStyle(fontSize: 20)),
                            Text(e['label'] as String, style: TextStyle(fontSize: 9, color: sel ? AppColors.primary : AppColors.textSecondary, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                          ]),
                        ),
                      );
                    }).toList(),
                  ),
                  if (_type == 'other') ...[
                    const SizedBox(height: 10),
                    TextField(controller: _customCtrl, decoration: const InputDecoration(labelText: 'Exercise name', prefixIcon: Icon(Icons.edit_outlined, size: 18))),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _durationCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Duration (minutes)',
                      prefixIcon: const Icon(Icons.timer_outlined, size: 18),
                      suffixText: _estimatedCal > 0 ? '≈ $_estimatedCal kcal burned' : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: Text(_saving ? 'Saving...' : 'Add Exercise'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            if (docs.isNotEmpty) ...[
              const Text("Today's Exercise", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              ...docs.map((d) {
                final data = d.data() as Map<String, dynamic>;
                final ex = _exercises.firstWhere((e) => e['key'] == data['type'], orElse: () => {'icon': '⚡'});
                return Dismissible(
                  key: Key(d.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.delete_rounded, color: Colors.white),
                  ),
                  onDismissed: (_) => d.reference.delete(),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder)),
                    child: Row(
                      children: [
                        Text(ex['icon'] as String, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(data['exercise'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${data['durationMinutes']} minutes', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ])),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                          child: Text('${data['caloriesBurned']}\nkcal', textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.accent, height: 1.2)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _exStat(String icon, String val, String label) => Column(children: [
    Text(icon, style: const TextStyle(fontSize: 22)),
    Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
    Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
  ]);
}

// ── Summary / AI Coach Tab ─────────────────────────────────────────────────────
class _SummaryTab extends StatefulWidget {
  final String memberId;
  final String today;
  final String geminiKey;
  const _SummaryTab({required this.memberId, required this.today, required this.geminiKey});

  @override
  State<_SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<_SummaryTab> {
  String? _aiInsight;
  bool _loadingAi = false;

  Future<void> _getAiCoach(int foodCal, int burnedCal, int bmr, double bodyFat, double protein) async {
    setState(() { _loadingAi = true; _aiInsight = null; });
    try {
      final net = foodCal - burnedCal;
      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${widget.geminiKey}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [{'text': '''You are a personal wellness coach. Member stats today:
- Calories eaten: $foodCal kcal
- Calories burned (exercise): $burnedCal kcal
- Net calories: $net kcal
- BMR (daily base burn): $bmr kcal
- Body fat: ${bodyFat.toStringAsFixed(1)}%
- Protein consumed: ${protein.toStringAsFixed(0)}g

Give a short, motivating personal coach message (3-4 sentences). Be specific about their numbers. Tell them if they're in deficit/surplus, if protein is good, and one actionable tip. Sound warm and human, not robotic.'''}]
          }],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 200},
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() => _aiInsight = data['candidates'][0]['content']['parts'][0]['text'] as String);
      }
    } catch (_) {
      setState(() => _aiInsight = 'Keep going! Every healthy choice counts. Stay consistent and results will follow.');
    }
    setState(() => _loadingAi = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('daily_food_logs')
          .where('memberId', isEqualTo: widget.memberId)
          .where('date', isEqualTo: widget.today)
          .snapshots(),
      builder: (context, foodSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('daily_exercise_logs')
              .where('memberId', isEqualTo: widget.memberId)
              .where('date', isEqualTo: widget.today)
              .snapshots(),
          builder: (context, exSnap) {
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('body_params')
                  .where('memberId', isEqualTo: widget.memberId)
                  .limit(5)
                  .snapshots(),
              builder: (context, bpSnap) {
                final foodDocs = foodSnap.data?.docs ?? [];
                final exDocs = exSnap.data?.docs ?? [];
                final bpDocs = [...(bpSnap.data?.docs ?? [])];
                bpDocs.sort((a, b) {
                  final at = b['recordedAt'] as Timestamp?;
                  final bt = a['recordedAt'] as Timestamp?;
                  if (at == null || bt == null) return 0;
                  return at.compareTo(bt);
                });

                final foodCal = foodDocs.fold<int>(0, (s, d) => s + ((d['calories'] as num?)?.toInt() ?? 0));
                final burnedCal = exDocs.fold<int>(0, (s, d) => s + ((d['caloriesBurned'] as num?)?.toInt() ?? 0));
                final protein = foodDocs.fold<double>(0, (s, d) => s + ((d['protein'] as num?)?.toDouble() ?? 0));
                final carbs = foodDocs.fold<double>(0, (s, d) => s + ((d['carbs'] as num?)?.toDouble() ?? 0));
                final fat = foodDocs.fold<double>(0, (s, d) => s + ((d['fat'] as num?)?.toDouble() ?? 0));

                final bp = bpDocs.isNotEmpty ? bpDocs.first.data() as Map<String, dynamic> : <String, dynamic>{};
                final bmr = (bp['bmr'] as num?)?.toInt() ?? 1500;
                final bodyFat = (bp['bodyFatPct'] as num?)?.toDouble() ?? 0;
                final net = foodCal - burnedCal;
                final deficit = bmr - net;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Calorie balance card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.darkBg, AppColors.darkSurface]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          const Text("Today's Calorie Balance", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 20),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                            _calPill('🍽️ Eaten', foodCal, AppColors.gold),
                            const Text('−', style: TextStyle(color: Colors.white54, fontSize: 24, fontWeight: FontWeight.bold)),
                            _calPill('🔥 Burned', burnedCal, AppColors.accent),
                            const Text('=', style: TextStyle(color: Colors.white54, fontSize: 24, fontWeight: FontWeight.bold)),
                            _calPill('⚡ Net', net, net > bmr ? AppColors.error : AppColors.success),
                          ]),
                          const SizedBox(height: 16),
                          // BMR comparison
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text('Your BMR (daily need)', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                Text('$bmr kcal/day', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                              ]),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text(deficit >= 0 ? 'Deficit' : 'Surplus', style: TextStyle(color: deficit >= 0 ? AppColors.success : AppColors.error, fontSize: 11)),
                                Text('${deficit.abs()} kcal', style: TextStyle(color: deficit >= 0 ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold, fontSize: 15)),
                              ]),
                            ]),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Macros breakdown
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Macros Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 14),
                          _macroBar('Protein', protein, 120, Colors.greenAccent.shade700),
                          const SizedBox(height: 10),
                          _macroBar('Carbs', carbs, 200, Colors.orangeAccent.shade700),
                          const SizedBox(height: 10),
                          _macroBar('Fat', fat, 65, Colors.pinkAccent.shade700),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // AI Coach
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [AppColors.primary.withOpacity(0.8), AppColors.primaryDark]),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Text('🤖', style: TextStyle(fontSize: 20)),
                            SizedBox(width: 8),
                            Text('AI Coach Insight', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          ]),
                          const SizedBox(height: 12),
                          if (_loadingAi)
                            const Center(child: CircularProgressIndicator(color: Colors.white))
                          else if (_aiInsight != null)
                            Text(_aiInsight!, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.6))
                          else
                            ElevatedButton.icon(
                              onPressed: () => _getAiCoach(foodCal, burnedCal, bmr, bodyFat, protein),
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: const Text('Get AI Coach Feedback'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                                minimumSize: const Size(double.infinity, 44),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _calPill(String label, int val, Color color) => Column(children: [
    Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
    const SizedBox(height: 4),
    Text('$val', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)),
    Text('kcal', style: const TextStyle(color: Colors.white38, fontSize: 10)),
  ]);

  Widget _macroBar(String label, double val, double target, Color color) {
    final pct = (val / target).clamp(0.0, 1.0);
    final over = val > target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text('${val.toStringAsFixed(0)}g / ${target.toInt()}g target',
              style: TextStyle(fontSize: 12, color: over ? AppColors.error : AppColors.textSecondary)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: color.withOpacity(0.15),
            valueColor: AlwaysStoppedAnimation<Color>(over ? AppColors.error : color),
          ),
        ),
      ],
    );
  }
}
