import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/theme.dart';
import 'av_button.dart';

class AvFilePicker extends StatelessWidget {
  final ValueChanged<XFile?> onFileSelected;
  final String cameraLabel;
  final String galleryLabel;

  const AvFilePicker({super.key, required this.onFileSelected, this.cameraLabel = 'Take Photo', this.galleryLabel = 'Choose from Gallery'});

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, imageQuality: 85);
    onFileSelected(file);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AvButton(label: cameraLabel, icon: Icons.camera_alt_rounded, onPressed: () => _pick(ImageSource.camera)),
        const SizedBox(height: 12),
        AvButton(label: galleryLabel, icon: Icons.photo_library_rounded, backgroundColor: AppTheme.primaryDark, onPressed: () => _pick(ImageSource.gallery)),
      ],
    );
  }
}
