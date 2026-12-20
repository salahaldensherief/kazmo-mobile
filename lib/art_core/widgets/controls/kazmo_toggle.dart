import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum KazmoToggleKind { checkbox, radio, switchToggle }

class KazmoToggle extends StatefulWidget {
  final KazmoToggleKind kind;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? helper;

  const KazmoToggle({
    super.key,
    required this.kind,
    required this.value,
    this.onChanged,
    this.label,
    this.helper,
  });

  @override
  State<KazmoToggle> createState() => _KazmoToggleState();
}

class _KazmoToggleState extends State<KazmoToggle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final enabled = widget.onChanged != null;
    final control = switch (widget.kind) {
      KazmoToggleKind.checkbox => _Checkbox(
        value: widget.value,
        focused: _focused,
      ),
      KazmoToggleKind.radio => _Radio(value: widget.value, focused: _focused),
      KazmoToggleKind.switchToggle => _Switch(
        value: widget.value,
        focused: _focused,
      ),
    };

    return FocusableActionDetector(
      enabled: enabled,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      child: Semantics(
        label: widget.label,
        checked: widget.value,
        enabled: enabled,
        child: InkWell(
          onTap: enabled ? () => widget.onChanged?.call(!widget.value) : null,
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
              minHeight: AppComponentTokens.minHitTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacingTokens.s4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  control,
                  if (widget.label != null) ...[
                    const SizedBox(width: AppSpacingTokens.s12),
                    Flexible(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: widget.helper == null
                              ? 2 *
                                    AppOpticalTokens.capCentreOffset(
                                      widget.label ?? '',
                                      AppTextVariant.label.fontSize,
                                    )
                              : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppText(
                              text: widget.label ?? '',
                              variant: AppTextVariant.label,
                              color: enabled ? tokens.ink : tokens.inkMuted,
                            ),
                            if (widget.helper != null)
                              AppText(
                                text: widget.helper ?? '',
                                variant: AppTextVariant.caption,
                                color: tokens.ink2,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Checkbox extends StatelessWidget {
  final bool value;
  final bool focused;

  const _Checkbox({required this.value, required this.focused});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: value ? tokens.accent : Colors.transparent,
        borderRadius: AppRadiusTokens.badgeBorderRadius,
        border: Border.all(
          color: value ? tokens.accent : tokens.borderControl,
          width: 2,
        ),
        boxShadow: focused ? AppElevationTokens.focusRing(tokens) : null,
      ),
      child: value ? Icon(Icons.check, size: 14, color: tokens.onAccent) : null,
    );
  }
}

class _Radio extends StatelessWidget {
  final bool value;
  final bool focused;

  const _Radio({required this.value, required this.focused});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: value ? tokens.accent : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: value ? tokens.accent : tokens.borderControl,
          width: 2,
        ),
        boxShadow: focused ? AppElevationTokens.focusRing(tokens) : null,
      ),
      child: value ? Icon(Icons.check, size: 10, color: tokens.onAccent) : null,
    );
  }
}

class _Switch extends StatelessWidget {
  final bool value;
  final bool focused;

  const _Switch({required this.value, required this.focused});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return AnimatedContainer(
      key: const ValueKey('kazmo-switch'),
      duration: Duration.zero,
      width: 38,
      height: 22,
      decoration: BoxDecoration(
        color: value ? tokens.accent : Colors.transparent,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: value ? tokens.accent : tokens.borderStrong),
        boxShadow: focused ? AppElevationTokens.focusRing(tokens) : null,
      ),
      child: AnimatedAlign(
        duration: Duration.zero,
        alignment: value
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Container(
          width: 16,
          height: 16,
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
