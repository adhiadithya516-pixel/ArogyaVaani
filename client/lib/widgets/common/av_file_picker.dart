import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/theme.dart';
import 'av_button.dart';

class AvFilePicker extends StatelessWidget {
  final ValueChanged<XFile?> onFileSelected;
  final VoidCallback? onError;
  final bool enabled;
  final Future<XFile?> Function(ImageSource source)? imagePicker;
  final String cameraLabel;
  final String galleryLabel;

  const AvFilePicker({super.key, required this.onFileSelected, this.onError, this.enabled = true, this.imagePicker, this.cameraLabel = 'Take Photo', this.galleryLabel = 'Choose from Gallery'});

  Future<void> _pick(ImageSource source) async {
    if (!enabled) return;
    XFile? file;
    try {
      file = await (imagePicker ??
          (selectedSource) => ImagePicker().pickImage(
            source: selectedSource,
            imageQuality: 85,
          ))(source);
    } catch (_) {
      onError?.call();
      return;
    }
    onFileSelected(file);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AvButton(label: cameraLabel, icon: Icons.camera_alt_rounded, onPressed: enabled ? () => _pick(ImageSource.camera) : null),
        const SizedBox(height: 12),
        AvButton(label: galleryLabel, icon: Icons.photo_library_rounded, backgroundColor: AppTheme.primaryDark, onPressed: enabled ? () => _pick(ImageSource.gallery) : null),
      ],
    );
  }
}
