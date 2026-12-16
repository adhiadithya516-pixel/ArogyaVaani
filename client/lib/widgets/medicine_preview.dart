import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Displays picker images on native and web Flutter targets.
class MedicinePreview extends StatefulWidget {
  const MedicinePreview({super.key, required this.image, required this.height});

  final XFile image;
  final double height;

  @override
  State<MedicinePreview> createState() => _MedicinePreviewState();
}

class _MedicinePreviewState extends State<MedicinePreview> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.image.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant MedicinePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _bytes = widget.image.readAsBytes();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return SizedBox(
          height: widget.height,
          child: const Center(child: Icon(Icons.image_not_supported_outlined, size: 64)),
        );
      }
      if (!snapshot.hasData) {
        return SizedBox(
          height: widget.height,
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      return Image.memory(
        snapshot.data!,
        height: widget.height,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => SizedBox(
          height: widget.height,
          child: const Center(child: Icon(Icons.image_not_supported_outlined, size: 64)),
        ),
      );
    },
  );
}
