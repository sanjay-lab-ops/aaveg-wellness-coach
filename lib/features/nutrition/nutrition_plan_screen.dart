import 'package:flutter/material.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/constants/app_strings.dart';

class NutritionPlanScreen extends StatefulWidget {
  final String memberId;
  final String memberName;

  const NutritionPlanScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  State<NutritionPlanScreen> createState() => _NutritionPlanScreenState();
}

class _NutritionPlanScreenState extends State<NutritionPlanScreen> {
  int _waterGlasses = 0;
  static const int _waterTarget = 8;

  void _incrementWater() {
    if (_waterGlasses < _waterTarget) {
      setState(() => _waterGlasses++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName}\'s Plan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.restaurant_menu,
                    color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AppStrings.herbalifePlan,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Daily Nutrition Schedule',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Meal plan
          const Text(
            AppStrings.mealPlan,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          _MealCard(
            time: 'Morning',
            icon: Icons.wb_sunny_outlined,
            iconColor: AppColors.warning,
            items: const [
              _MealItem(
                name: AppStrings.formula1,
                detail: '2 scoops + 250ml water/milk',
                icon: Icons.local_drink,
              ),
              _MealItem(
                name: AppStrings.teaConcentrate,
                detail: '1/2 tsp in hot water — before breakfast',
                icon: Icons.emoji_food_beverage,
              ),
            ],
          ),
          const SizedBox(height: 12),

          _MealCard(
            time: 'Afternoon',
            icon: Icons.wb_cloudy_outlined,
            iconColor: AppColors.info,
            items: const [
              _MealItem(
                name: AppStrings.aloeVera,
                detail: '30ml in water after lunch',
                icon: Icons.eco,
              ),
              _MealItem(
                name: 'Light Snack',
                detail: 'Fruits or nuts (avoid fried foods)',
                icon: Icons.apple,
              ),
            ],
          ),
          const SizedBox(height: 12),

          _MealCard(
            time: 'Evening',
            icon: Icons.nightlight_outlined,
            iconColor: AppColors.primaryDark,
            items: const [
              _MealItem(
                name: AppStrings.formula1,
                detail: '2 scoops + 250ml water/milk',
                icon: Icons.local_drink,
              ),
              _MealItem(
                name: AppStrings.teaConcentrate,
                detail: '1/2 tsp — 30 min before dinner',
                icon: Icons.emoji_food_beverage,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Water tracker
          const Text(
            'Daily Water Tracker',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_waterGlasses / $_waterTarget glasses',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${(_waterGlasses * 250 / 1000).toStringAsFixed(1)}L',
                      style: const TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: List.generate(_waterTarget, (i) {
                    final filled = i < _waterGlasses;
                    return Expanded(
                      child: GestureDetector(
                        onTap: _incrementWater,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(
                            filled ? Icons.water_drop : Icons.water_drop_outlined,
                            color: filled ? AppColors.info : AppColors.cardBorder,
                            size: 30,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _waterGlasses / _waterTarget,
                    minHeight: 8,
                    backgroundColor: AppColors.cardBorder,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.info),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _incrementWater,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.info.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: AppColors.info, size: 18),
                        SizedBox(width: 4),
                        Text(
                          'Log a Glass',
                          style: TextStyle(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Calories breakdown
          const Text(
            AppStrings.calories,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    _CalorieStat(label: 'Total', value: '~1,200', unit: 'kcal'),
                    _CalorieStat(label: 'Protein', value: '40g', unit: ''),
                    _CalorieStat(label: 'Carbs', value: '120g', unit: ''),
                    _CalorieStat(label: 'Fat', value: '35g', unit: ''),
                  ],
                ),
                const SizedBox(height: 16),
                const _NutrientBar(
                    label: 'Protein',
                    value: 0.33,
                    color: AppColors.weightLoss),
                const SizedBox(height: 8),
                const _NutrientBar(
                    label: 'Carbs', value: 0.5, color: AppColors.warning),
                const SizedBox(height: 8),
                const _NutrientBar(
                    label: 'Fat', value: 0.17, color: AppColors.error),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tips
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb, color: AppColors.accent),
                    SizedBox(width: 8),
                    Text(
                      'Coaching Tips',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._tips.map((tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ',
                              style: TextStyle(color: AppColors.primary)),
                          Expanded(
                            child: Text(
                              tip,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

const _tips = [
  'Stay consistent with your shake timing — same time daily for best results.',
  'Have the Formula 1 shake within 30 minutes of waking up for best metabolism boost.',
  'Aloe vera helps digestion — take it 20 min before or after meals.',
  'Avoid skipping meals. The plan is designed for 5-6 small meals daily.',
  'Track your water intake every day — 2-3L minimum.',
  'Weigh yourself at the same time each morning for accurate tracking.',
];

class _MealCard extends StatelessWidget {
  final String time;
  final IconData icon;
  final Color iconColor;
  final List<_MealItem> items;

  const _MealCard({
    required this.time,
    required this.icon,
    required this.iconColor,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  time,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          ...items.map((item) => item),
        ],
      ),
    );
  }
}

class _MealItem extends StatelessWidget {
  final String name;
  final String detail;
  final IconData icon;

  const _MealItem({
    required this.name,
    required this.detail,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _CalorieStat({
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: AppColors.textPrimary,
          ),
        ),
        if (unit.isNotEmpty)
          Text(unit,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary)),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _NutrientBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _NutrientBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: AppColors.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 10,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${(value * 100).toStringAsFixed(0)}%',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
