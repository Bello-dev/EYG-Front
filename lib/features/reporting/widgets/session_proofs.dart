import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../model/report_model.dart';

class SessionProofPicker extends StatelessWidget {
  const SessionProofPicker({
    super.key,
    required this.files,
    required this.onAdd,
    required this.onRemove,
  });

  final List<XFile> files;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr('reporting.proofs_label'),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: 4),
      Text(
        tr('reporting.proofs_optional'),
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var index = 0; index < files.length; index++)
            _LocalProofThumb(
              file: files[index],
              onRemove: () => onRemove(index),
            ),
          if (files.length < 6)
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(tr('reporting.proofs_add')),
            ),
        ],
      ),
    ],
  );
}

class _LocalProofThumb extends StatelessWidget {
  const _LocalProofThumb({required this.file, required this.onRemove});

  final XFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 72,
          height: 72,
          child: FutureBuilder<Uint8List>(
            future: file.readAsBytes(),
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) {
                return const ColoredBox(color: AppColors.surfaceVariant);
              }
              return Image.memory(bytes, fit: BoxFit.cover);
            },
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onRemove,
          icon: const Icon(Icons.close, size: 16),
        ),
      ),
    ],
  );
}

class SessionProofGallery extends StatelessWidget {
  const SessionProofGallery({super.key, required this.proofs});

  final List<ReportProofModel> proofs;

  @override
  Widget build(BuildContext context) {
    if (proofs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('reporting.proofs_title'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final proof in proofs)
              GestureDetector(
                onTap: () => _openProof(context, proof.imageUrl),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    proof.imageUrl,
                    width: 112,
                    height: 112,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 112,
                      height: 112,
                      child: ColoredBox(
                        color: AppColors.surfaceVariant,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

void _openProof(BuildContext context, String imageUrl) {
  final size = MediaQuery.sizeOf(context);
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: AppColors.black,
      child: SizedBox(
        width: size.width,
        height: size.height * 0.72,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close, color: AppColors.white),
                tooltip: MaterialLocalizations.of(
                  dialogContext,
                ).closeButtonTooltip,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String sessionProofMimeType(String filename) {
  final lower = filename.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
