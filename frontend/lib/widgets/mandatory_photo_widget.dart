import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/local_photo.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class MandatoryPhotoWidget extends StatelessWidget {
  final bool isMandatory;
  final List<LocalPhoto> currentPhotos;
  final VoidCallback onAddPhoto;
  final void Function(int index) onRemovePhoto;

  const MandatoryPhotoWidget({
    super.key,
    required this.isMandatory,
    required this.currentPhotos,
    required this.onAddPhoto,
    required this.onRemovePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = isMandatory && currentPhotos.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            onAddPhoto();
          },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            foregroundColor: hasError ? AppColors.danger : AppColors.primary,
            side: BorderSide(
              color: hasError ? AppColors.danger : AppColors.primary,
              width: hasError ? 2 : 1,
            ),
          ),
          icon: const Icon(Icons.camera_alt),
          label: Text(
            isMandatory
                ? 'Evidência * (${currentPhotos.length})'
                : 'Evidência (${currentPhotos.length})',
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'Foto obrigatória',
              style: AppTypography.captionSmall.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (currentPhotos.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              currentPhotos.length,
              (index) =>
                  _buildPhotoThumbnail(currentPhotos[index], index, isDark),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoThumbnail(LocalPhoto photo, int index, bool isDark) {
    final isVideo = photo.mimeType.startsWith('video');

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (isVideo)
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate800 : AppColors.slate100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? AppColors.slate700 : AppColors.slate200,
              ),
            ),
            child: const Icon(
              Icons.videocam,
              size: 22,
              color: AppColors.primary,
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              Uint8List.fromList(photo.bytes),
              width: 72,
              height: 72,
              fit: BoxFit.cover,
            ),
          ),
        Positioned(
          top: -12,
          right: -12,
          child: Semantics(
            button: true,
            label: 'Remover foto',
            child: GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                onRemovePhoto(index);
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(16.0), // Ensure >= 44dp hit area
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
