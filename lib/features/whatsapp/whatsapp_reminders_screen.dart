import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aaveg/core/constants/app_colors.dart';

class WhatsAppRemindersScreen extends StatefulWidget {
  const WhatsAppRemindersScreen({super.key});

  @override
  State<WhatsAppRemindersScreen> createState() =>
      _WhatsAppRemindersScreenState();
}

class _WhatsAppRemindersScreenState extends State<WhatsAppRemindersScreen> {
  List<Map<String, dynamic>> _members = [];
  String? _selectedPhone;
  String? _selectedName;
  bool _sendToAll = false;
  final _customCtrl = TextEditingController();
  bool _loading = true;

  final List<Map<String, String>> _templates = [
    {
      'title': '🌅 Morning Wellness Reminder',
      'msg':
          'Good morning! 🌿 Start your day right — drink a glass of water, do 5 minutes of stretching, and log your weight in the AAVEG app. Your body will thank you! 💪 — Coach (AAVEG)',
    },
    {
      'title': '📍 Missed Attendance',
      'msg':
          'Hi! We missed you at the club today 😊 Your streak is at risk. Come tomorrow — even 30 minutes makes a difference. See you! — Coach (AAVEG)',
    },
    {
      'title': '⚖️ Log Your Weight',
      'msg':
          'Reminder: Please log your weight today in the AAVEG app. Tracking daily = faster results. Numbers don\'t lie! 📊 — Coach (AAVEG)',
    },
    {
      'title': '📅 Weekly Check-in',
      'msg':
          'Weekly check-in time! 🎯 How are you feeling this week? Any changes in energy, sleep, or hunger? Reply here — I\'m listening. — Coach (AAVEG)',
    },
    {
      'title': '🔥 Motivation Boost',
      'msg':
          'Remember WHY you started 💚 Every healthy meal, every workout, every log is a step closer to your goal. You\'re doing great — keep going! — Coach (AAVEG)',
    },
    {
      'title': '🥗 Food Log Reminder',
      'msg':
          'Don\'t forget to log what you ate today in the AAVEG app! Your monthly calorie trend helps us track real progress. Open the app → Daily Log → Food tab. 📱 — Coach (AAVEG)',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final snap = await FirebaseFirestore.instance
        .collection('members')
        .where('coachId', isEqualTo: uid)
        .get();
    setState(() {
      _members = snap.docs.map((d) {
        final data = d.data();
        return {'name': data['name'] ?? '', 'phone': data['phone'] ?? ''};
      }).toList();
      _loading = false;
    });
  }

  void _send(String msg) {
    final phones = _sendToAll
        ? _members.map((m) => m['phone'] as String).toList()
        : (_selectedPhone != null ? [_selectedPhone!] : []);

    if (phones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select a member or tap Send to All')));
      return;
    }

    for (final phone in phones) {
      final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
      final number = clean.startsWith('91') ? clean : '91$clean';
      final encoded = Uri.encodeComponent(msg);
      final url = 'https://wa.me/$number?text=$encoded';
      _launchUrl(url);
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp not installed on this device')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('WhatsApp Reminders'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _memberSelector(),
                  const SizedBox(height: 20),
                  const Text('Quick Templates',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  const Text('Tap a template → WhatsApp opens with message pre-filled',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 12),
                  ..._templates.map((t) => _templateCard(t)),
                  const SizedBox(height: 20),
                  const Text('Custom Message',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _customCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Type your own message here...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_customCtrl.text.isNotEmpty) {
                          _send(_customCtrl.text);
                        }
                      },
                      icon: const Icon(Icons.send),
                      label: const Text('Send Custom Message'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _memberSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Send To',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _members.isEmpty
                    ? const Text('No members yet',
                        style:
                            TextStyle(color: AppColors.textSecondary))
                    : DropdownButtonFormField<String>(
                        value: _selectedPhone,
                        hint: const Text('Select member'),
                        items: _members
                            .map((m) => DropdownMenuItem<String>(
                                  value: m['phone'] as String,
                                  child: Text(m['name'] as String),
                                ))
                            .toList(),
                        onChanged: _sendToAll
                            ? null
                            : (v) => setState(() {
                                  _selectedPhone = v;
                                  _selectedName = _members.firstWhere(
                                      (m) => m['phone'] == v)['name'];
                                }),
                      ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  const Text('All', style: TextStyle(fontSize: 12)),
                  Switch(
                    value: _sendToAll,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() {
                      _sendToAll = v;
                      if (v) _selectedPhone = null;
                    }),
                  ),
                ],
              ),
            ],
          ),
          if (_sendToAll)
            Text('Will send to all ${_members.length} members',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
        ],
      ),
    );
  }

  Widget _templateCard(Map<String, String> t) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(t['title']!,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            t['msg']!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ),
        trailing: ElevatedButton(
          onPressed: () => _send(t['msg']!),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Send', style: TextStyle(fontSize: 12)),
        ),
      ),
    );
  }
}
