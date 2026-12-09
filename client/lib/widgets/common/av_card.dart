import 'package:flutter/material.dart';
import '../../config/theme.dart';

class AvCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;

  const AvCard({super.key, required this.child, this.onTap, this.backgroundColor, this.borderColor, this.padding});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        child: Container(
          padding: padding ?? const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppTheme.borderRadius), border: Border.all(color: borderColor ?? Colors.grey.shade300, width: 1.5)),
          child: child,
        ),
      ),
    );
  }
}
