import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// High-contrast full-pill primary action button with loading state,
/// double-tap protection, and subtle tap-scale motion respecting reduce-motion.
class AppPrimaryButton extends StatefulWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    this.isDestructive = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool expand;
  final bool isDestructive;
  final String? semanticLabel;

  @override
  State<AppPrimaryButton> createState() => _AppPrimaryButtonState();
}

class _AppPrimaryButtonState extends State<AppPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = !widget.isLoading && widget.onPressed != null;

    final effectiveOnPressed = enabled
        ? () {
            HapticFeedback.selectionClick();
            widget.onPressed!();
          }
        : null;

    final style = widget.isDestructive
        ? FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          )
        : null;

    final content = _AppButtonContent(
      label: widget.label,
      isLoading: widget.isLoading,
      icon: widget.icon,
      spinnerColor: widget.isDestructive
          ? colorScheme.onError
          : colorScheme.onPrimary,
    );

    final button = Listener(
      onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: (!reduceMotion && _pressed) ? 0.98 : 1.0,
        duration: reduceMotion ? Duration.zero : AppDurations.fast,
        curve: Curves.easeOut,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: widget.semanticLabel ??
              (widget.isLoading ? '${widget.label}, loading' : widget.label),
          child: FilledButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: content,
          ),
        ),
      ),
    );

    if (!widget.expand) {
      return button;
    }
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Secondary tonal/outlined pill button with loading state and double-tap protection.
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final effectiveOnPressed = (isLoading || onPressed == null)
        ? null
        : () {
            HapticFeedback.selectionClick();
            onPressed!();
          };

    final button = Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: semanticLabel ?? (isLoading ? '$label, loading' : label),
      child: OutlinedButton(
        onPressed: effectiveOnPressed,
        child: _AppButtonContent(
          label: label,
          isLoading: isLoading,
          icon: icon,
          spinnerColor: colorScheme.onSurface,
        ),
      ),
    );

    if (!expand) {
      return button;
    }
    return SizedBox(width: double.infinity, child: button);
  }
}

class _AppButtonContent extends StatelessWidget {
  const _AppButtonContent({
    required this.label,
    required this.isLoading,
    required this.spinnerColor,
    this.icon,
  });

  final String label;
  final bool isLoading;
  final Color spinnerColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ] else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
          ),
        ),
      ],
    );
  }
}
