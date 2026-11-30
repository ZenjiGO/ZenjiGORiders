import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import '../theme/zenji_theme.dart';

/// 6-digit OTP with number pad, paste, and iOS/Android SMS autofill.
///
/// Built on [Pinput], which registers a proper `oneTimeCode` text input so iOS
/// can show the SMS code above the number pad.
class OtpCodeField extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final Color? textColor;
  final Color? borderColor;
  final Color? activeBorderColor;
  final Color? fillColor;
  final Color? selectedFillColor;

  const OtpCodeField({
    super.key,
    required this.controller,
    this.length = 6,
    this.enabled = true,
    this.autofocus = true,
    this.onChanged,
    this.onCompleted,
    this.textColor,
    this.borderColor,
    this.activeBorderColor,
    this.fillColor,
    this.selectedFillColor,
  });

  @override
  State<OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<OtpCodeField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.enabled && widget.autofocus) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  PinTheme _baseTheme({
    required Color textColor,
    required Color borderColor,
    required Color fillColor,
    double borderWidth = 1,
  }) {
    return PinTheme(
      width: 48,
      height: 52,
      textStyle: ZenjiType.text(
        size: 20,
        weight: FontWeight.w700,
        color: textColor,
      ),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);
    final textColor = widget.textColor ?? look.ink;
    final borderColor = widget.borderColor ?? const Color(0xFFE8E8E8);
    final activeBorder = widget.activeBorderColor ?? look.action;
    final fill = widget.fillColor ?? Colors.white;
    final selectedFill = widget.selectedFillColor ?? look.actionWash;

    final defaultTheme = _baseTheme(
      textColor: textColor,
      borderColor: borderColor,
      fillColor: fill,
    );
    final focusedTheme = _baseTheme(
      textColor: textColor,
      borderColor: activeBorder,
      fillColor: selectedFill,
      borderWidth: 1.5,
    );
    final submittedTheme = _baseTheme(
      textColor: textColor,
      borderColor: activeBorder,
      fillColor: fill,
    );

    return AutofillGroup(
      child: Pinput(
        length: widget.length,
        controller: widget.controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.oneTimeCode],
        enableSuggestions: true,
        toolbarEnabled: true,
        hapticFeedbackType: HapticFeedbackType.lightImpact,
        defaultPinTheme: defaultTheme,
        focusedPinTheme: focusedTheme,
        submittedPinTheme: submittedTheme,
        separatorBuilder: (index) => const SizedBox(width: 8),
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: widget.onChanged,
        onCompleted: widget.onCompleted,
        onClipboardFound: (value) {
          final digits = value.replaceAll(RegExp(r'\D'), '');
          if (digits.isEmpty) return;
          final clipped = digits.length > widget.length
              ? digits.substring(0, widget.length)
              : digits;
          widget.controller.text = clipped;
          widget.controller.selection = TextSelection.collapsed(offset: clipped.length);
          if (clipped.length == widget.length) {
            widget.onCompleted?.call(clipped);
          }
        },
      ),
    );
  }
}
