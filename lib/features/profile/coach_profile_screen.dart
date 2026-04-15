import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/models/coach_model.dart';
import 'package:aaveg/core/providers/auth_provider.dart';
import 'package:aaveg/core/providers/coach_provider.dart';

class CoachProfileScreen extends ConsumerStatefulWidget {
  const CoachProfileScreen({super.key});

  @override
  ConsumerState<CoachProfileScreen> createState() =>
      _CoachProfileScreenState();
}

class _CoachProfileScreenState extends ConsumerState<CoachProfileScreen> {
  bool _updatingLocation = false;
  bool _updatingCerts = false;

  Future<void> _captureClubLocation(Coach coach) async {
    setState(() => _updatingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final user = ref.read(currentUserProvider);
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection('coaches')
          .doc(user.uid)
          .update({
        'clubLocation': {
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'radiusMeters': 100.0,
          'address': 'Club Location',
        },
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Club GPS location updated!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingLocation = false);
    }
  }

  Future<void> _toggleCert(
      Coach coach, String field, bool currentValue) async {
    setState(() => _updatingCerts = true);
    try {
      final user = ref.read(currentUserProvider);
      if (user == null) return;
      await FirebaseFirestore.instance
          .collection('coaches')
          .doc(user.uid)
          .update({field: !currentValue});
    } catch (_) {} finally {
      if (mounted) setState(() => _updatingCerts = false);
    }
  }

  Future<void> _clearAllData(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear All Data?'),
        content: const Text(
          'This will permanently delete ALL members, weight logs, attendance records, body parameters, memberships, and reminders.\n\nThis cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final db = FirebaseFirestore.instance;
      final collections = ['members', 'weight_logs', 'attendance', 'body_params', 'memberships', 'reminders', 'measurements', 'coaches'];
      for (final col in collections) {
        final snap = await db.collection(col).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All data cleared. Fresh start!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authServiceProvider).signOut();
      if (mounted) context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final coachAsync = ref.watch(coachProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Coach Profile')),
      body: coachAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (coach) {
          if (coach == null) {
            return const Center(child: Text('Profile not found'));
          }

          final expiry = coach.fssaiExpiryDate;
          final daysLeft = expiry != null
              ? expiry.difference(DateTime.now()).inDays
              : null;
          Color fssaiColor = AppColors.success;
          String fssaiStatus = 'Valid';
          if (daysLeft == null) {
            fssaiColor = AppColors.textHint;
            fssaiStatus = 'Not Set';
          } else if (daysLeft < 0) {
            fssaiColor = AppColors.error;
            fssaiStatus = 'Expired';
          } else if (daysLeft < 30) {
            fssaiColor = AppColors.warning;
            fssaiStatus = 'Expiring Soon';
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      backgroundImage: coach.photoUrl != null
                          ? NetworkImage(coach.photoUrl!)
                          : null,
                      child: coach.photoUrl == null
                          ? Text(
                              coach.name.isNotEmpty
                                  ? coach.name[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      coach.name.isNotEmpty ? coach.name : 'Coach Vinod',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      coach.phone,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coach.clubName,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // FSSAI
              _SectionCard(
                title: 'FSSAI License',
                icon: Icons.assignment,
                children: [
                  _InfoRow(
                    label: 'License No.',
                    value: coach.fssaiLicenseNumber ?? 'Not Added',
                  ),
                  if (expiry != null)
                    _InfoRow(
                      label: 'Expiry Date',
                      value:
                          '${expiry.day}/${expiry.month}/${expiry.year}',
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: fssaiColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            fssaiStatus,
                            style: TextStyle(
                              color: fssaiColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Club GPS location
              _SectionCard(
                title: 'Club GPS Location',
                icon: Icons.location_on,
                children: [
                  if (coach.clubLocation != null)
                    _InfoRow(
                      label: 'Coordinates',
                      value:
                          '${coach.clubLocation!.latitude.toStringAsFixed(4)}, ${coach.clubLocation!.longitude.toStringAsFixed(4)}',
                    ),
                  if (coach.clubLocation == null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'No GPS location set. Tap below to capture your current location as the club location.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _updatingLocation ? null : () => _captureClubLocation(coach),
                      icon: _updatingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location, size: 18),
                      label: Text(coach.clubLocation != null
                          ? 'Update Club Location'
                          : 'Set Club Location'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Certifications
              _SectionCard(
                title: 'Certifications',
                icon: Icons.verified,
                children: [
                  SwitchListTile(
                    title: const Text('Yoga Instructor'),
                    value: coach.isYogaInstructor,
                    onChanged: _updatingCerts
                        ? null
                        : (val) => _toggleCert(
                            coach, 'isYogaInstructor', coach.isYogaInstructor),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                  ),
                  SwitchListTile(
                    title: const Text('Nutrition Coach'),
                    value: coach.isNutritionCoach,
                    onChanged: _updatingCerts
                        ? null
                        : (val) => _toggleCert(
                            coach, 'isNutritionCoach', coach.isNutritionCoach),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Herbalife
              _SectionCard(
                title: 'Herbalife Details',
                icon: Icons.emoji_events,
                children: [
                  _InfoRow(label: 'Rank', value: _rankLabel(coach.rank)),
                  _InfoRow(
                    label: 'Volume Points',
                    value: coach.volumePoints.toStringAsFixed(0),
                  ),
                  if (coach.herbalifeSponsorId != null)
                    _InfoRow(
                      label: 'Sponsor ID',
                      value: coach.herbalifeSponsorId!,
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // App settings
              _SectionCard(
                title: 'App Settings',
                icon: Icons.settings,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_outlined,
                        color: AppColors.primary),
                    title: const Text('Notifications'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Notification settings coming soon')),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Danger Zone
              _SectionCard(
                title: 'Danger Zone',
                icon: Icons.warning_amber,
                children: [
                  const Text(
                    'Permanently delete ALL members, weight logs, attendance, body params, memberships and reminders. Use only to reset test data.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _clearAllData(context),
                      icon: const Icon(Icons.delete_forever, color: AppColors.error),
                      label: const Text('Clear All App Data', style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Logout
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  String _rankLabel(CoachRank rank) {
    switch (rank) {
      case CoachRank.member:
        return 'Member';
      case CoachRank.supervisor:
        return 'Supervisor';
      case CoachRank.worldTeam:
        return 'World Team';
      case CoachRank.globalExpansionTeam:
        return 'Global Expansion Team';
      case CoachRank.millionDollarTeam:
        return 'Million Dollar Team';
      case CoachRank.president:
        return 'President\'s Team';
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
