import 'package:flutter/material.dart';
import '../../config/theme.dart';

class AvButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AvButton({super.key, required this.label, required this.onPressed, this.icon, this.backgroundColor, this.foregroundColor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppTheme.minTouchTargetLarge,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: backgroundColor ?? AppTheme.primaryColor, foregroundColor: foregroundColor ?? Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.borderRadius))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 26), const SizedBox(width: 10)],
            Flexible(child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
