import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/models/weight_log_model.dart';
import 'package:aaveg/core/providers/members_provider.dart';

enum ChartView { weight, bodyFat, muscleMass }

final _weightLogsProvider =
    StreamProvider.family<List<WeightLog>, String>((ref, memberId) {
  final service = ref.read(memberServiceProvider);
  return service.watchMemberWeightLogs(memberId, limitDays: 30);
});

class WeightHistoryScreen extends ConsumerStatefulWidget {
  final String memberId;
  final String memberName;

  const WeightHistoryScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  ConsumerState<WeightHistoryScreen> createState() =>
      _WeightHistoryScreenState();
}

class _WeightHistoryScreenState extends ConsumerState<WeightHistoryScreen> {
  ChartView _chartView = ChartView.weight;

  String _moodEmoji(String? mood) {
    switch (mood) {
      case 'great':
        return '';
      case 'good':
        return '';
      case 'okay':
        return '';
      case 'bad':
        return '';
      default:
        return '';
    }
  }

  String _chartLabel(ChartView view) {
    switch (view) {
      case ChartView.weight:
        return 'Weight (kg)';
      case ChartView.bodyFat:
        return 'Body Fat (%)';
      case ChartView.muscleMass:
        return 'Muscle Mass (kg)';
    }
  }

  Color _chartColor(ChartView view) {
    switch (view) {
      case ChartView.weight:
        return AppColors.primary;
      case ChartView.bodyFat:
        return AppColors.accent;
      case ChartView.muscleMass:
        return AppColors.info;
    }
  }

  double? _getValue(WeightLog log, ChartView view) {
    switch (view) {
      case ChartView.weight:
        return log.weight;
      case ChartView.bodyFat:
        return log.bodyFatPercent;
      case ChartView.muscleMass:
        return log.muscleMassKg;
    }
  }

  List<FlSpot> _buildSpots(List<WeightLog> logs) {
    if (logs.isEmpty) return [];
    final reversed = logs.reversed.toList();
    return reversed.asMap().entries.map((e) {
      final val = _getValue(e.value, _chartView);
      return FlSpot(e.key.toDouble(), val ?? 0);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(_weightLogsProvider(widget.memberId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName}\'s History'),
      ),
      body: logsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.show_chart,
                      size: 64,
                      color: AppColors.textHint.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  const Text(
                    'No weight logs yet',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          final sortedLogs = [...logs]
            ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
          final first = sortedLogs.first;
          final latest = sortedLogs.last;
          final totalChange = first.weight - latest.weight;
          final spots = _buildSpots(logs);
          final chartColor = _chartColor(_chartView);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Stats row
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatBubble(
                      label: 'Start',
                      value: '${first.weight} kg',
                    ),
                    Container(
                        width: 1, height: 40, color: Colors.white30),
                    _StatBubble(
                      label: 'Current',
                      value: '${latest.weight} kg',
                    ),
                    Container(
                        width: 1, height: 40, color: Colors.white30),
                    _StatBubble(
                      label: totalChange >= 0 ? 'Lost' : 'Gained',
                      value:
                          '${totalChange.abs().toStringAsFixed(1)} kg',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Chart view toggle
              Row(
                children: ChartView.values.map((v) {
                  final selected = _chartView == v;
                  final labels = {
                    ChartView.weight: 'Weight',
                    ChartView.bodyFat: 'Body Fat',
                    ChartView.muscleMass: 'Muscle',
                  };
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _chartView = v),
                        child: Container(
                          padding:
                              const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? _chartColor(v)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? _chartColor(v)
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            labels[v]!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Chart
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_chartLabel(_chartView)} — Last 30 Days',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 200,
                      child: spots.isEmpty
                          ? const Center(
                              child: Text(
                                'No data for this metric',
                                style: TextStyle(
                                    color: AppColors.textHint),
                              ),
                            )
                          : LineChart(
                              LineChartData(
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (_) =>
                                      FlLine(
                                    color: AppColors.divider,
                                    strokeWidth: 1,
                                  ),
                                ),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 40,
                                      getTitlesWidget: (val, _) =>
                                          Text(
                                        val.toStringAsFixed(0),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textHint,
                                        ),
                                      ),
                                    ),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: false,
                                    ),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false),
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: spots,
                                    isCurved: true,
                                    color: chartColor,
                                    barWidth: 2.5,
                                    isStrokeCapRound: true,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color:
                                          chartColor.withOpacity(0.1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Recent logs list
              const Text(
                'Recent Logs',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...logs.take(20).map((log) => _WeightLogTile(log: log,
                  moodEmoji: _moodEmoji(log.mood))),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}

class _StatBubble extends StatelessWidget {
  final String label;
  final String value;

  const _StatBubble({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _WeightLogTile extends StatelessWidget {
  final WeightLog log;
  final String moodEmoji;

  const _WeightLogTile({required this.log, required this.moodEmoji});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  '${log.loggedAt.day}\n${_month(log.loggedAt.month)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${log.weight} kg',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(moodEmoji, style: const TextStyle(fontSize: 16)),
                      if (log.bodyFatPercent != null) ...[
                        const Spacer(),
                        Text(
                          'BF: ${log.bodyFatPercent!.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (log.notes != null && log.notes!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        log.notes!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _month(int m) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[m];
  }
}
