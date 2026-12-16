import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../api.dart';
import '../env.dart';
import '../theme.dart';

String fmtDate(DateTime? d) => d == null ? '' : DateFormat('d MMM yyyy, HH:mm').format(d);

String fmtAgo(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return DateFormat('d MMM').format(d);
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

String errorText(Object e) => e is ApiException ? e.message : 'Something went wrong. Please try again.';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      'published' => ('Published', const Color(0xFFE6F4EA), const Color(0xFF1E6B34)),
      'in_review' => ('In review', AppColors.navyTint, AppColors.navy),
      'changes_requested' => ('Changes requested', AppColors.orangeTint, AppColors.orangeText),
      'archived' => ('Archived', const Color(0xFFEEEEEE), AppColors.textMuted),
      _ => ('Draft', const Color(0xFFF1F2F5), AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 40, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(errorText(error), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => ListView(
        // ListView so pull-to-refresh still works on an empty list.
        children: [
          const SizedBox(height: 120),
          Icon(icon, size: 44, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      );
}

/// Image stored in the CMS, with a placeholder while loading or on error.
class CmsImage extends StatelessWidget {
  const CmsImage(this.id, {super.key, this.height = 180, this.width = 800});
  final String id;
  final double height;
  final int width;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          Env.asset(id, width: width),
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            height: height,
            color: AppColors.navyTint,
            alignment: Alignment.center,
            child: const Icon(Icons.image_not_supported_outlined, color: AppColors.textMuted),
          ),
        ),
      );
}

/// Lets the user take or choose a photo, then uploads it. Returns the file id.
Future<String?> pickAndUploadImage(BuildContext context, Api api) async {
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;
  XFile? file;
  try {
    file = await ImagePicker().pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
  } catch (_) {
    if (context.mounted) showMessage(context, 'Could not open the camera or gallery.');
    return null;
  }
  if (file == null) return null;

  final name = file.name.isEmpty ? 'photo.jpg' : file.name;
  final ext = name.toLowerCase().split('.').last;
  var mime = file.mimeType ?? '';
  if (mime.isEmpty) {
    mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => '',
    };
  }
  if (!const ['image/jpeg', 'image/png', 'image/webp'].contains(mime)) {
    if (context.mounted) showMessage(context, 'Please use a JPEG, PNG or WebP photo.');
    return null;
  }
  try {
    final bytes = await file.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      if (context.mounted) showMessage(context, 'That photo is too large (max 10 MB).');
      return null;
    }
    return await api.uploadImage(bytes, name, mime);
  } catch (e) {
    if (context.mounted) showMessage(context, errorText(e));
    return null;
  }
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'OK', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.live) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}
