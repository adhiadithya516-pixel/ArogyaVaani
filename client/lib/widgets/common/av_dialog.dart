import 'package:flutter/material.dart';
import '../../config/theme.dart';
import 'av_button.dart';

class AvDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final VoidCallback onConfirm;

  const AvDialog({super.key, required this.title, required this.message, required this.confirmLabel, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.borderRadius)),
      title: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      content: Text(message, style: const TextStyle(fontSize: 18, height: 1.4)),
      actions: [
        AvButton(label: confirmLabel, onPressed: () { Navigator.of(context).pop(); onConfirm(); }),
      ],
    );
  }
}
