import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:aaveg/core/constants/app_colors.dart';

const _geminiApiKey = 'AIzaSyBVkoWKkWXZDZe3C8SbNaw4szUd9TObxuI';

class FoodScannerScreen extends StatefulWidget {
  const FoodScannerScreen({super.key});

  @override
  State<FoodScannerScreen> createState() => _FoodScannerScreenState();
}

class _FoodScannerScreenState extends State<FoodScannerScreen> {
  File? _image;
  bool _scanning = false;
  Map<String, dynamic>? _result;
  String? _error;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 75);
    if (picked == null) return;
    setState(() { _image = File(picked.path); _result = null; _error = null; });
    await _scan();
  }

  Future<void> _scan() async {
    if (_image == null) return;
    setState(() => _scanning = true);
    try {
      final bytes = await _image!.readAsBytes();
      final b64 = base64Encode(bytes);
      const prompt = '''
Analyze this food image. Return ONLY valid JSON, no explanation:
{
  "foods": [
    {"name": "food name", "portion": "100g", "calories": 200, "protein": 10, "carbs": 25, "fat": 5, "fibre": 2}
  ],
  "total": {"calories": 200, "protein": 10, "carbs": 25, "fat": 5, "fibre": 2},
  "health_score": 7,
  "tip": "short practical nutrition tip"
}
Estimate realistic Indian food portions. Be accurate.
''';
      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$_geminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [
              {'text': prompt},
              {'inline_data': {'mime_type': 'image/jpeg', 'data': b64}},
            ]
          }]
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
        final jsonStr = text.replaceAll('```json', '').replaceAll('```', '').trim();
        setState(() { _result = jsonDecode(jsonStr); _scanning = false; });
      } else {
        setState(() { _error = 'Could not analyse this image (${res.statusCode}). Try a clearer photo.'; _scanning = false; });
      }
    } catch (e) {
      setState(() { _error = 'Scan failed. Check your internet and try again.'; _scanning = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: AppColors.darkBg,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.luxuryGradient),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text('🍽️  AI Food Scanner',
                            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Point camera at your meal — AI analyses calories instantly',
                            style: TextStyle(color: Colors.white60, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // Camera / Gallery buttons
                Row(children: [
                  Expanded(child: _scanBtn(
                    icon: Icons.camera_alt_rounded,
                    label: 'Take Photo',
                    onTap: () => _pickImage(ImageSource.camera),
                    primary: true,
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _scanBtn(
                    icon: Icons.photo_library_rounded,
                    label: 'From Gallery',
                    onTap: () => _pickImage(ImageSource.gallery),
                    primary: false,
                  )),
                ]),
                const SizedBox(height: 16),

                // Image preview
                if (_image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        Image.file(_image!, width: double.infinity, height: 220, fit: BoxFit.cover),
                        if (_scanning)
                          Container(
                            width: double.infinity,
                            height: 220,
                            color: Colors.black54,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: AppColors.gold, strokeWidth: 3),
                                SizedBox(height: 14),
                                Text('Analysing your meal...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.error.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                    ]),
                  ),
                ],

                if (_result != null && !_scanning) ...[
                  const SizedBox(height: 20),
                  _buildResult(_result!),
                ],

                if (_image == null) ...[
                  const SizedBox(height: 32),
                  _emptyState(),
                ],

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scanBtn({required IconData icon, required String label, required VoidCallback onTap, required bool primary}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: primary ? AppColors.primaryGradient : null,
          color: primary ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: primary ? null : Border.all(color: AppColors.cardBorder),
          boxShadow: primary ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))] : null,
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: primary ? Colors.white : AppColors.textPrimary, size: 20),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(
            color: primary ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          )),
        ]),
      ),
    );
  }

  Widget _emptyState() {
    return Column(children: [
      Container(
        width: 100, height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withOpacity(0.08),
          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        ),
        child: const Icon(Icons.camera_alt_rounded, size: 44, color: AppColors.primary),
      ),
      const SizedBox(height: 16),
      const Text('Take a photo of your meal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
      const SizedBox(height: 6),
      const Text('AI instantly identifies every food item,\ncalories, protein, carbs and fat.',
          textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
    ]);
  }

  Widget _buildResult(Map<String, dynamic> r) {
    final foods = List<Map>.from(r['foods'] ?? []);
    final total = Map<String, dynamic>.from(r['total'] ?? {});
    final score = ((r['health_score'] ?? 5) as num).toInt();
    final tip = r['tip'] as String? ?? '';
    final scoreColor = score >= 7 ? AppColors.success : score >= 5 ? AppColors.warning : AppColors.error;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Total nutrition card
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.darkBg, AppColors.darkSurface]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Meal Analysis', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: scoreColor.withOpacity(0.2), borderRadius: BorderRadius.circular(20), border: Border.all(color: scoreColor.withOpacity(0.5))),
              child: Text('$score/10 health score', style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _macroCol('${total['calories'] ?? 0}', 'kcal', 'Calories', AppColors.gold),
            _divider(),
            _macroCol('${total['protein'] ?? 0}g', 'protein', 'Protein', AppColors.success),
            _divider(),
            _macroCol('${total['carbs'] ?? 0}g', 'carbs', 'Carbs', AppColors.info),
            _divider(),
            _macroCol('${total['fat'] ?? 0}g', 'fat', 'Fat', AppColors.accent),
          ]),
        ]),
      ),
      const SizedBox(height: 16),

      // Food items
      const Text('Detected Foods', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
      const SizedBox(height: 10),
      ...foods.map((food) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(food['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 2),
            Text(food['portion'] ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ])),
          Wrap(spacing: 6, children: [
            _chip('${food['calories']} cal', AppColors.primary),
            _chip('${food['protein']}g P', AppColors.success),
            _chip('${food['carbs']}g C', AppColors.warning),
          ]),
        ]),
      )),

      if (tip.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.gold.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold.withOpacity(0.3)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('💡', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(tip, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.5))),
          ]),
        ),
      ],
    ]);
  }

  Widget _macroCol(String value, String unit, String label, Color color) => Column(children: [
    Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)),
    Text(unit, style: TextStyle(color: color.withOpacity(0.7), fontSize: 10)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
  ]);

  Widget _divider() => Container(width: 1, height: 40, color: Colors.white12);

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
    child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}
