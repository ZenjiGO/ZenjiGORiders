import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../theme/zenji_icons.dart';
import '../theme/zenji_theme.dart';

class LoadingButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final Color? backgroundColor;
  final Color? textColor;
  final double? width;
  final ZenjiIconData? icon;

  const LoadingButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.backgroundColor,
    this.textColor,
    this.width,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);
    final bg = backgroundColor ?? look.action;
    final fg = textColor ?? look.onAction;

    if (isOutlined) {
      return SizedBox(
        width: width ?? double.infinity,
        height: 54,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: bg, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusButton)),
          ),
          child: isLoading
              ? SpinKitThreeBounce(color: bg, size: 20)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      ZIcon(
                        icon!,
                        size: ZIcon.fieldSize,
                        color: bg,
                        strokeWidth: ZIcon.fieldStroke,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(text, style: TextStyle(color: bg, fontWeight: FontWeight.w600, fontSize: 16)),
                  ],
                ),
        ),
      );
    }

    return SizedBox(
      width: width ?? double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusButton)),
        ),
        child: isLoading
            ? SpinKitThreeBounce(color: fg, size: 20)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    ZIcon(
                      icon!,
                      size: ZIcon.fieldSize,
                      color: fg,
                      strokeWidth: ZIcon.fieldStroke,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ],
              ),
      ),
    );
  }
}
