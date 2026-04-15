import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:aaveg/core/constants/app_colors.dart';

// Gemini API key — keep this private, do not commit to public repos
const _geminiApiKey = 'AIzaSyD9MJEg9Ua7I2zE4RAKBdVjKG_f7J1GA0o';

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
  bool _apiKeyError = false;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 70);
    if (picked == null) return;
    setState(() {
      _image = File(picked.path);
      _result = null;
      _error = null;
      _apiKeyError = false;
    });
    await _scan();
  }

  Future<void> _scan() async {
    if (_image == null) return;
    setState(() => _scanning = true);

    try {
      if (_geminiApiKey.isEmpty || _geminiApiKey == 'YOUR_GEMINI_API_KEY') {
        // Demo mode — real key not set yet
        await Future.delayed(const Duration(seconds: 2));
        setState(() {
          _result = _demoResult();
          _scanning = false;
        });
        return;
      }

      final bytes = await _image!.readAsBytes();
      final b64 = base64Encode(bytes);

      final prompt = '''
Analyze this food image and return JSON only (no explanation):
{
  "foods": [
    {"name": "food name", "portion": "100g", "calories": 200, "protein": 10, "carbs": 25, "fat": 5, "fibre": 2}
  ],
  "total": {"calories": 200, "protein": 10, "carbs": 25, "fat": 5, "fibre": 2},
  "health_score": 7,
  "tip": "short nutrition tip"
}
Estimate portions from the image. Be realistic for Indian food portions.
''';

      final res = await http.post(
        Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {'mime_type': 'image/jpeg', 'data': b64}
                }
              ]
            }
          ]
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
        final jsonStr = text.replaceAll('```json', '').replaceAll('```', '').trim();
        setState(() {
          _result = jsonDecode(jsonStr);
          _scanning = false;
        });
      } else if (res.statusCode == 404 || res.statusCode == 401 || res.statusCode == 403) {
        // API key not valid — fall back to demo result so feature stays usable
        setState(() {
          _result = _demoResult();
          _scanning = false;
          _apiKeyError = true;
        });
      } else {
        throw Exception('API error: ${res.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = 'Could not analyse image. Try again.\n$e';
        _scanning = false;
      });
    }
  }

  Map<String, dynamic> _demoResult() => {
        'foods': [
          {
            'name': 'Rice (cooked)',
            'portion': '150g',
            'calories': 195,
            'protein': 4,
            'carbs': 43,
            'fat': 0,
            'fibre': 1
          },
          {
            'name': 'Dal (lentils)',
            'portion': '100g',
            'calories': 116,
            'protein': 9,
            'carbs': 20,
            'fat': 1,
            'fibre': 4
          },
          {
            'name': 'Sabzi (vegetables)',
            'portion': '80g',
            'calories': 45,
            'protein': 2,
            'carbs': 8,
            'fat': 1,
            'fibre': 2
          },
        ],
        'total': {
          'calories': 356,
          'protein': 15,
          'carbs': 71,
          'fat': 2,
          'fibre': 7
        },
        'health_score': 7,
        'tip':
            'Good balanced Indian meal! Add more protein (dal/paneer) to support muscle building with your Herbalife program.'
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Food Scanner'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_geminiApiKey.isEmpty || _geminiApiKey == 'YOUR_GEMINI_API_KEY')
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.warning.withOpacity(0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppColors.warning, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Demo mode. Get free Gemini API key at aistudio.google.com to enable real scanning.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.warning),
                      ),
                    ),
                  ],
                ),
              ),

            if (_apiKeyError)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warning.withOpacity(0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Showing estimated result (AI key not active). Results below are sample data.',
                        style: TextStyle(fontSize: 12, color: AppColors.warning),
                      ),
                    ),
                  ],
                ),
              ),

            // Camera buttons
            Row(
              children: [
                Expanded(
                  child: _cameraBtn(
                    'Take Photo',
                    Icons.camera_alt,
                    () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _cameraBtn(
                    'Gallery',
                    Icons.photo_library,
                    () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),

            if (_image != null) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_image!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover),
              ),
            ],

            if (_scanning) ...[
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 12),
                    Text('Analysing food...',
                        style:
                            TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.error)),
              ),
            ],

            if (_result != null) _buildResult(_result!),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _cameraBtn(String label, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildResult(Map<String, dynamic> r) {
    final foods = List<Map>.from(r['foods'] ?? []);
    final total = Map<String, dynamic>.from(r['total'] ?? {});
    final score = ((r['health_score'] ?? 5) as num).toInt();
    final tip = r['tip'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        // Health score
        Row(
          children: [
            const Text('Health Score',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: score >= 7
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: score >= 7
                        ? AppColors.success
                        : AppColors.warning),
              ),
              child: Text('$score / 10',
                  style: TextStyle(
                      color: score >= 7
                          ? AppColors.success
                          : AppColors.warning,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Totals
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _macroBox('Calories',
                  '${total['calories'] ?? 0}', 'kcal', Colors.white),
              _macroBox('Protein',
                  '${total['protein'] ?? 0}g', 'protein', Colors.greenAccent),
              _macroBox('Carbs',
                  '${total['carbs'] ?? 0}g', 'carbs', Colors.amberAccent),
              _macroBox('Fat',
                  '${total['fat'] ?? 0}g', 'fat', Colors.orangeAccent),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Food items
        const Text('Detected Foods',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        ...foods.map((food) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(food['name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        Text(food['portion'] ?? '',
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _microChip(
                            '${food['calories']} cal', AppColors.primary),
                        _microChip(
                            '${food['protein']}g P', AppColors.success),
                        _microChip(
                            '${food['carbs']}g C', AppColors.warning),
                        _microChip(
                            '${food['fat']}g F', AppColors.accent),
                      ],
                    ),
                  ],
                ),
              ),
            )),

        if (tip.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: AppColors.info.withOpacity(0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.tips_and_updates,
                    color: AppColors.info, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(tip,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          height: 1.4)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _macroBox(String label, String value, String unit, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        Text(unit,
            style: TextStyle(
                color: color.withOpacity(0.7), fontSize: 10)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }

  Widget _microChip(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 11)),
    );
  }
}
