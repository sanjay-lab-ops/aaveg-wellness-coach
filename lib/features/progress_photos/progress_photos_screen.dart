import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class ProgressPhotosScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  const ProgressPhotosScreen({super.key, required this.memberId, required this.memberName});

  @override
  State<ProgressPhotosScreen> createState() => _ProgressPhotosScreenState();
}

class _ProgressPhotosScreenState extends State<ProgressPhotosScreen> {
  bool _uploading = false;
  String _selectedTag = 'front';

  final _tags = ['front', 'side', 'back'];

  Future<void> _uploadPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 75, maxWidth: 1080);
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
      final file = File(picked.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$_selectedTag.jpg';
      final ref = FirebaseStorage.instance
          .ref()
          .child('progress_photos/${widget.memberId}/$fileName');

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('progress_photos').add({
        'memberId': widget.memberId,
        'coachId': uid,
        'url': url,
        'tag': _selectedTag,
        'takenAt': Timestamp.now(),
        'storagePath': ref.fullPath,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Progress photo saved!'),
          backgroundColor: AppColors.success,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    setState(() => _uploading = false);
  }

  void _showAddPhoto() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Progress Photo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              const Text('Photo type:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: _tags.map((tag) {
                  final sel = tag == _selectedTag;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () { setState(() => _selectedTag = tag); setSheet(() {}); },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.primary : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(tag.toUpperCase(),
                            style: TextStyle(
                              color: sel ? Colors.white : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            )),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () { Navigator.pop(ctx); _uploadPhoto(ImageSource.camera); },
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: const Text('Camera'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () { Navigator.pop(ctx); _uploadPhoto(ImageSource.gallery); },
                      icon: const Icon(Icons.photo_library_rounded),
                      label: const Text('Gallery'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName} — Progress Photos'),
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploading ? null : _showAddPhoto,
        backgroundColor: AppColors.primary,
        icon: _uploading
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.add_a_photo_rounded, color: Colors.white),
        label: Text(_uploading ? 'Uploading...' : 'Add Photo',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('progress_photos')
            .where('memberId', isEqualTo: widget.memberId)
            .snapshots(),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? [];
          docs.sort((a, b) {
            final at = (a['takenAt'] as Timestamp).toDate();
            final bt = (b['takenAt'] as Timestamp).toDate();
            return bt.compareTo(at);
          });

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20)],
                    ),
                    child: const Icon(Icons.photo_camera_rounded, size: 44, color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  const Text('No progress photos yet',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  const Text('Capture front, side & back photos\nto track visual progress over time',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
                ],
              ),
            );
          }

          // Group by month for timeline view
          final grouped = <String, List<QueryDocumentSnapshot>>{};
          for (final doc in docs) {
            final date = (doc['takenAt'] as Timestamp).toDate();
            final key = DateFormat('MMMM yyyy').format(date);
            grouped.putIfAbsent(key, () => []).add(doc);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Before/After compare banner
              if (docs.length >= 2) _buildCompareCard(docs.last, docs.first),
              if (docs.length >= 2) const SizedBox(height: 20),

              // Timeline
              ...grouped.entries.map((e) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(width: 4, height: 16,
                            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.gold, AppColors.primary], begin: Alignment.topCenter, end: Alignment.bottomCenter), borderRadius: BorderRadius.circular(2))),
                        const SizedBox(width: 8),
                        Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: e.value.length,
                    itemBuilder: (_, i) => _PhotoTile(doc: e.value[i]),
                  ),
                  const SizedBox(height: 20),
                ],
              )),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompareCard(QueryDocumentSnapshot first, QueryDocumentSnapshot last) {
    final firstDate = (first['takenAt'] as Timestamp).toDate();
    final lastDate = (last['takenAt'] as Timestamp).toDate();
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.darkBg, AppColors.darkSurface]),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.compare_rounded, color: AppColors.gold, size: 18),
              SizedBox(width: 8),
              Text('Before & After', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _comparePhoto(first['url'], 'BEFORE\n${DateFormat('dd MMM yy').format(firstDate)}')),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.gold, size: 24),
              const SizedBox(width: 8),
              Expanded(child: _comparePhoto(last['url'], 'AFTER\n${DateFormat('dd MMM yy').format(lastDate)}')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _comparePhoto(String url, String label) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: url,
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(height: 160, color: AppColors.darkCard,
                child: const Center(child: CircularProgressIndicator(color: AppColors.gold))),
            errorWidget: (_, __, ___) => Container(height: 160, color: AppColors.darkCard,
                child: const Icon(Icons.broken_image, color: Colors.white38)),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600, height: 1.3)),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _PhotoTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final date = (doc['takenAt'] as Timestamp).toDate();
    final tag = (doc['tag'] ?? 'front') as String;

    return GestureDetector(
      onTap: () => _viewFull(context),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: doc['url'],
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.surfaceVariant,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
              errorWidget: (_, __, ___) => Container(color: AppColors.surfaceVariant,
                  child: const Icon(Icons.broken_image, color: AppColors.textHint)),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(tag.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 2),
                  Text(DateFormat('dd MMM').format(date),
                      style: const TextStyle(color: Colors.white70, fontSize: 9)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _viewFull(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white,
              title: Text(DateFormat('dd MMM yyyy').format((doc['takenAt'] as Timestamp).toDate()))),
          body: Center(
            child: CachedNetworkImage(
              imageUrl: doc['url'],
              fit: BoxFit.contain,
              placeholder: (_, __) => const CircularProgressIndicator(color: AppColors.gold),
            ),
          ),
        ),
      ),
    );
  }
}
