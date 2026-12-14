import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';

class KazmoHeroOverlayButton extends StatefulWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  const KazmoHeroOverlayButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onTap,
  });

  @override
  State<KazmoHeroOverlayButton> createState() => _KazmoHeroOverlayButtonState();
}

class _KazmoHeroOverlayButtonState extends State<KazmoHeroOverlayButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return FocusableActionDetector(
      enabled: widget.onTap != null,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        child: InkResponse(
          onTap: widget.onTap,
          radius: AppComponentTokens.minHitTarget / 2,
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: AppComponentTokens.iconButtonLarge,
                height: AppComponentTokens.iconButtonLarge,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  boxShadow: _focused
                      ? AppElevationTokens.focusRing(tokens)
                      : null,
                ),
                child: Icon(widget.icon, color: Colors.white, size: 18),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
