import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';

class AppOtpField extends StatefulWidget {
  final int length;
  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;

  const AppOtpField({
    super.key,
    this.length = 4,
    required this.controller,
    this.onCompleted,
  });

  @override
  State<AppOtpField> createState() => _AppOtpFieldState();
}

class _AppOtpFieldState extends State<AppOtpField> {
  late List<FocusNode> _focusNodes;
  late List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _createFields();
  }

  void _createFields() {
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
    for (final node in _focusNodes) {
      node.addListener(_onFocusChanged);
    }
    _controllers = List.generate(widget.length, (_) => TextEditingController());
  }

  @override
  void didUpdateWidget(AppOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.length != widget.length) {
      _disposeFields();
      _createFields();
    }
  }

  void _disposeFields() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
  }

  @override
  void dispose() {
    _disposeFields();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onChanged(String value, int index) {
    if (value.isNotEmpty && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    _updateMainController();
  }

  void _updateMainController() {
    final value = StringBuffer();
    for (final controller in _controllers) {
      value.write(controller.text);
    }
    final otp = value.toString();
    widget.controller.text = otp;
    if (otp.length == widget.length) {
      widget.onCompleted?.call(otp);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < widget.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacingTokens.s8),
            SizedBox(
              width: 48,
              height: 56,
              child: Focus(
                onKeyEvent: (_, event) {
                  if (event is KeyDownEvent &&
                      event.logicalKey == LogicalKeyboardKey.backspace &&
                      _controllers[index].text.isEmpty &&
                      index > 0) {
                    _focusNodes[index - 1].requestFocus();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: Builder(
                  builder: (context) {
                    final focused = _focusNodes[index].hasFocus;
                    return AnimatedContainer(
                      duration: AppMotionTokens.resolveDuration(
                        context,
                        AppMotionTokens.fast,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadiusTokens.controlBorderRadius,
                        boxShadow: focused
                            ? AppElevationTokens.focusRing(tokens)
                            : null,
                      ),
                      child: TextFormField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        onChanged: (value) => _onChanged(value, index),
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: AppTypographyTokens.display(color: tokens.accent)
                            .copyWith(
                              fontSize: AppTypographyTokens.displaySize,
                              fontWeight: FontWeight.w700,
                              height: 36 / 28,
                            ),
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(1),
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: tokens.surface,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadiusTokens.controlBorderRadius,
                            borderSide: BorderSide(
                              color: _controllers[index].text.isEmpty
                                  ? tokens.borderControl
                                  : tokens.accent,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: AppRadiusTokens.controlBorderRadius,
                            borderSide: BorderSide(
                              color: tokens.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
