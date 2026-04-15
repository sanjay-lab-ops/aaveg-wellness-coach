import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class MeasurementsScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  const MeasurementsScreen(
      {super.key, required this.memberId, required this.memberName});

  @override
  State<MeasurementsScreen> createState() => _MeasurementsScreenState();
}

class _MeasurementsScreenState extends State<MeasurementsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final Map<String, TextEditingController> _ctrls = {
    'chest': TextEditingController(),
    'waist': TextEditingController(),
    'hips': TextEditingController(),
    'arms': TextEditingController(),
    'thighs': TextEditingController(),
    'neck': TextEditingController(),
    'shoulders': TextEditingController(),
    'calves': TextEditingController(),
  };
  bool _saving = false;

  final Map<String, IconData> _icons = {
    'chest': Icons.favorite_outline,
    'waist': Icons.circle_outlined,
    'hips': Icons.airline_seat_recline_extra,
    'arms': Icons.fitness_center,
    'thighs': Icons.directions_walk,
    'neck': Icons.person_outline,
    'shoulders': Icons.accessibility_new,
    'calves': Icons.directions_run,
  };

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final filled = _ctrls.entries
        .where((e) => e.value.text.isNotEmpty)
        .toList();
    if (filled.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter at least one measurement')));
      return;
    }
    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
      final data = <String, dynamic>{
        'memberId': widget.memberId,
        'coachId': uid,
        'recordedAt': Timestamp.now(),
      };
      for (final e in filled) {
        data[e.key] = double.tryParse(e.value.text) ?? 0;
      }
      await FirebaseFirestore.instance.collection('measurements').add(data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Measurements saved!'),
                backgroundColor: AppColors.success));
        _tabs.animateTo(1);
        for (final c in _ctrls.values) {
          c.clear();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName} — Measurements'),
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
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.info.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.info, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Use a measuring tape. Measure at the widest point. Enter in centimetres (cm).',
                    style: TextStyle(fontSize: 12, color: AppColors.info),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._ctrls.entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: e.value,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText:
                        '${e.key[0].toUpperCase()}${e.key.substring(1)}',
                    suffixText: 'cm',
                    prefixIcon: Icon(_icons[e.key] ?? Icons.straighten,
                        color: AppColors.primary, size: 20),
                  ),
                ),
              )),
          const SizedBox(height: 8),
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
              label: Text(_saving ? 'Saving...' : 'Save Measurements'),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('measurements')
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
              child: Text('No measurements yet.',
                  style: TextStyle(color: AppColors.textSecondary)));
        }

        // Show comparison between latest two if available
        Map<String, dynamic>? prev =
            docs.length > 1 ? docs[1].data() as Map<String, dynamic> : null;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data() as Map<String, dynamic>;
            final date =
                (d['recordedAt'] as Timestamp).toDate();
            final compare = i == 0 ? prev : null;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('dd MMM yyyy').format(date),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _ctrls.keys
                          .where((k) => d[k] != null && d[k] != 0)
                          .map((k) {
                        final val = (d[k] as num).toDouble();
                        final prevVal = compare != null &&
                                compare[k] != null
                            ? (compare[k] as num).toDouble()
                            : null;
                        final diff = prevVal != null ? val - prevVal : null;
                        return _measChip(k, val, diff);
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _measChip(String label, double val, double? diff) {
    Color chipColor = AppColors.primary;
    String diffStr = '';
    if (diff != null) {
      diffStr = diff < 0
          ? ' ▼${diff.abs().toStringAsFixed(1)}'
          : diff > 0
              ? ' ▲${diff.toStringAsFixed(1)}'
              : '';
      chipColor = diff < 0
          ? AppColors.success
          : diff > 0
              ? AppColors.error
              : AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: chipColor.withOpacity(0.3)),
      ),
      child: Text(
        '${label[0].toUpperCase()}${label.substring(1)}: ${val.toStringAsFixed(1)} cm$diffStr',
        style: TextStyle(
            fontSize: 12, color: chipColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
