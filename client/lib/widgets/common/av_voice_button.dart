import 'package:flutter/material.dart';
import '../../config/theme.dart';

class AvVoiceButton extends StatelessWidget {
  final bool isListening;
  final String label;
  final VoidCallback onPressed;

  const AvVoiceButton({super.key, required this.isListening, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: isListening ? AppTheme.errorColor : AppTheme.primaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(34))),
        icon: Icon(isListening ? Icons.stop_circle_rounded : Icons.mic_rounded, size: 34),
        label: Text(label, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
