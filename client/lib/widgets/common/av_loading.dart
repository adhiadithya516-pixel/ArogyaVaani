import 'package:flutter/material.dart';
import '../../config/theme.dart';

class AvLoading extends StatelessWidget {
  final String message;
  const AvLoading({super.key, this.message = 'Please wait...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 52, height: 52, child: CircularProgressIndicator(strokeWidth: 5, color: AppTheme.primaryColor)),
            const SizedBox(height: 16),
            Text(message, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
