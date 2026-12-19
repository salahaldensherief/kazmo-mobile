import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../assets_manager.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../svg_icon/svg_icon_widget.dart';
import '../text/app_text.dart';

class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialText;
  final Function(String)? onChanged;
  final String? errorText;
  final String? label;
  final String? hint;
  final String? helperText;
  final TextStyle? hintStyle, textInputStyle, textStyle, labelStyle;
  final bool isSelectable;
  final bool readOnly;
  final bool enabled;
  final int? maxLines, maxLength, minLines;
  final String? Function(String?)? validator;
  final bool isPassword, isRequired;
  final TextInputType? textInputType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final IconData? prefixIcon;
  final VoidCallback? onTap;
  final Color? fillColor;
  final bool filled;
  final bool enableBorder;
  final EdgeInsetsGeometry? contentPadding;
  final EdgeInsetsGeometry? margin;
  final List<BoxShadow>? boxShadow;
  final List<TextInputFormatter>? inputFormatters;
  final String? hintIcon;
  final double? borderRadius;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    this.readOnly = false,
    this.enabled = true,
    this.boxShadow,
    this.minLines = 1,
    this.maxLines = 1,
    this.onTap,
    this.hint,
    this.helperText,
    this.label,
    this.textInputType,
    this.textInputAction,
    this.suffixIcon,
    this.prefixIcon,
    this.isPassword = false,
    this.isRequired = false,
    this.validator,
    this.onChanged,
    this.errorText,
    this.initialText,
    this.borderRadius,
    this.hintStyle,
    this.isSelectable = false,
    this.controller,
    this.maxLength,
    this.fillColor,
    this.filled = true,
    this.enableBorder = true,
    this.contentPadding,
    this.textInputStyle,
    this.textStyle,
    this.labelStyle,
    this.margin,
    this.inputFormatters,
    this.hintIcon,
    this.focusNode,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool obscureText;
  late FocusNode _focusNode;
  bool _focused = false;

  bool get _isDisabled => !widget.enabled || widget.readOnly;

  @override
  void initState() {
    super.initState();
    obscureText = widget.isPassword;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocus);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_handleFocus);
      if (oldWidget.focusNode == null) _focusNode.dispose();
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_handleFocus);
      _focused = _focusNode.hasFocus;
    }
    if (oldWidget.isPassword != widget.isPassword) {
      obscureText = widget.isPassword;
    }
  }

  void _handleFocus() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final hasError = widget.errorText != null;
    final labelText = widget.label;
    final hintIconPath = widget.hintIcon;
    final customRadius = widget.borderRadius;
    final borderRadius = customRadius == null
        ? AppRadiusTokens.controlBorderRadius
        : BorderRadius.circular(customRadius);
    final minHeight = (widget.maxLines ?? 1) > 1
        ? AppComponentTokens.fieldMultilineMinHeight
        : AppComponentTokens.fieldHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: AppText(
                  text: labelText,
                  variant: AppTextVariant.label,
                  color: hasError ? tokens.danger : tokens.ink,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: widget.labelStyle,
                ),
              ),
              if (widget.isRequired) ...[
                const SizedBox(width: AppSpacingTokens.s4),
                AppText(
                  text: '*',
                  variant: AppTextVariant.label,
                  color: tokens.danger,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
        ],
        FormField<String>(
          validator: widget.validator,
          autovalidateMode: widget.validator == null
              ? AutovalidateMode.disabled
              : AutovalidateMode.onUserInteraction,
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: AppMotionTokens.resolveDuration(
                    context,
                    AppMotionTokens.standard,
                  ),
                  margin: widget.margin ?? EdgeInsets.zero,
                  decoration: BoxDecoration(
                    borderRadius: borderRadius,
                    boxShadow: _focused
                        ? [
                            BoxShadow(
                              color: tokens.accentSoft,
                              spreadRadius: 3,
                              blurRadius: 0,
                            ),
                          ]
                        : const [],
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: TextFormField(
                      inputFormatters: widget.inputFormatters,
                      controller: widget.controller,
                      initialValue: widget.initialText,
                      focusNode: _focusNode,
                      textAlign: TextAlign.start,
                      readOnly: widget.readOnly,
                      enabled: widget.enabled,
                      minLines: widget.minLines,
                      maxLines: widget.maxLines,
                      maxLength: widget.maxLength,
                      obscureText: obscureText,
                      keyboardType: widget.textInputType,
                      textInputAction: widget.textInputAction,
                      onChanged: (value) {
                        field.didChange(value);
                        widget.onChanged?.call(value);
                      },
                      onTap: widget.onTap,
                      scrollPadding: EdgeInsets.zero,
                      onTapOutside: (event) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      style:
                          widget.textInputStyle ??
                          widget.textStyle ??
                          AppTypographyTokens.body(
                            color: _isDisabled ? tokens.inkMuted : tokens.ink,
                          ),
                      cursorColor: tokens.accent,
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: hintIconPath != null
                            ? Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: AppSpacingTokens.s12,
                                  end: AppSpacingTokens.s8,
                                ),
                                child: SvgIconWidget(
                                  path: hintIconPath,
                                  color: tokens.ink2,
                                ),
                              )
                            : widget.prefixIcon != null
                            ? Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: AppSpacingTokens.s12,
                                  end: AppSpacingTokens.s8,
                                ),
                                child: Icon(
                                  widget.prefixIcon,
                                  size: 18,
                                  color: tokens.ink2,
                                ),
                              )
                            : null,
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 0,
                          minHeight: 0,
                        ),
                        suffixIcon: widget.isPassword
                            ? IconButton(
                                onPressed: _isDisabled
                                    ? null
                                    : () => setState(
                                        () => obscureText = !obscureText,
                                      ),
                                icon: SvgIconWidget(
                                  path: obscureText
                                      ? AssetsManager.eyeOff
                                      : AssetsManager.eye,
                                  color: tokens.ink2,
                                ),
                              )
                            : widget.suffixIcon,
                        hintText: widget.hint,
                        hintStyle:
                            widget.hintStyle ??
                            AppTypographyTokens.body(color: tokens.inkMuted),
                        fillColor: !widget.filled
                            ? null
                            : _isDisabled
                            ? tokens.surfaceSubtle
                            : hasError
                            ? tokens.dangerSoft
                            : (widget.fillColor ?? tokens.surface),
                        filled: widget.filled,
                        border: _outlineBorder(
                          hasError ? tokens.danger : tokens.borderControl,
                          borderRadius,
                        ),
                        enabledBorder: _outlineBorder(
                          hasError ? tokens.danger : tokens.borderControl,
                          borderRadius,
                        ),
                        focusedBorder: _outlineBorder(
                          hasError ? tokens.danger : tokens.accent,
                          borderRadius,
                        ),
                        errorBorder: _outlineBorder(
                          tokens.danger,
                          borderRadius,
                        ),
                        focusedErrorBorder: _outlineBorder(
                          tokens.danger,
                          borderRadius,
                        ),
                        disabledBorder: _outlineBorder(
                          tokens.border,
                          borderRadius,
                        ),
                        contentPadding:
                            widget.contentPadding ??
                            const EdgeInsets.symmetric(
                              vertical: AppSpacingTokens.s16,
                              horizontal: AppSpacingTokens.s16,
                            ),
                      ),
                    ),
                  ),
                ),
                if (widget.errorText != null || field.errorText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacingTokens.s4),
                    child: AppText(
                      text: widget.errorText ?? field.errorText ?? '',
                      variant: AppTextVariant.overline,
                      color: tokens.danger,
                    ),
                  )
                else if (widget.helperText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacingTokens.s4),
                    child: AppText(
                      text: widget.helperText ?? '',
                      variant: AppTextVariant.overline,
                      color: tokens.inkMuted,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  InputBorder _outlineBorder(Color color, BorderRadius radius) {
    if (!widget.enableBorder) return InputBorder.none;
    return OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color),
    );
  }
}
