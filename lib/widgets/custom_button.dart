import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';

enum ButtonVariant {
  primary,
  secondary,
  outline,
}

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double height;
  final double? width;
  final double borderRadius;
  final bool isFullWidth;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.height = 52,
    this.width,
    this.borderRadius = 16,
    this.isFullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color fgColor;
    BorderSide borderSide = BorderSide.none;

    switch (variant) {
      case ButtonVariant.primary:
        bgColor = AppColors.warmTerracotta;
        fgColor = Colors.white;
        break;
      case ButtonVariant.secondary:
        bgColor = AppColors.darkCharcoal;
        fgColor = Colors.white;
        break;
      case ButtonVariant.outline:
        bgColor = Colors.transparent;
        fgColor = AppColors.warmTerracotta;
        borderSide = const BorderSide(color: AppColors.warmTerracotta, width: 1.5);
        break;
    }

    final double? resolvedWidth = width ?? (isFullWidth ? double.infinity : null);

    final buttonContent = Row(
      mainAxisSize: resolvedWidth == null ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          ),
          const SizedBox(width: 12),
        ] else if (icon != null) ...[
          Icon(icon, size: 20, color: fgColor),
          const SizedBox(width: 8),
        ],
        Text(
          text,
          style: TextStyle(
            color: fgColor,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: 'Roboto',
            letterSpacing: 0.3,
          ),
        ),
      ],
    );

    return SizedBox(
      height: height,
      width: resolvedWidth,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          elevation: 0,
          side: borderSide,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        child: buttonContent,
      ),
    );
  }
}
