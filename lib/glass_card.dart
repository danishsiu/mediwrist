import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_palette.dart';

/// The "liquid glass" surface: a blurred, translucent, thin-bordered card
/// that reads as frosted glass sitting over the ambient background — used
/// throughout the patient-facing screens in place of the old flat opaque
/// white containers.
class GlassCard extends StatelessWidget {
  final Widget child;
  final AppPalette palette;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color? tint;
  final Color? borderColor;
  final double blur;

  const GlassCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.tint,
    this.borderColor,
    this.blur = 16,
  });

  @override
  Widget build(BuildContext context) {
    final surface = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: tint ?? palette.glassSurface,
        borderRadius: borderRadius,
        // A hairline in dark mode. The 1.2px translucent-white edge that
        // reads as a glass rim over a light background reads as a glow
        // over a dark one.
        border: Border.all(
          color: borderColor ?? palette.glassBorder,
          width: palette.isDark ? 1 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.shadow(lightAlpha: 0.06),
            blurRadius: palette.isDark ? 14 : 24,
            offset: Offset(0, palette.isDark ? 4 : 10),
          ),
        ],
      ),
      child: child,
    );

    // The surface is opaque in dark mode, so there is nothing behind it to
    // blur — the BackdropFilter would cost a full offscreen pass per card
    // and show nothing for it.
    if (!palette.usesBlur) {
      return ClipRRect(borderRadius: borderRadius, child: surface);
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      ),
    );
  }
}

/// Frosted-glass shell for dialogs (confirmations, forms, the fall
/// countdown alert) — same visual language as [GlassCard] but with a
/// higher-opacity fill, since dialog content (form fields, critical
/// safety copy) needs to stay clearly readable regardless of whatever
/// screen sits behind the modal barrier.
class GlassDialog extends StatelessWidget {
  final Widget child;
  final AppPalette palette;
  final EdgeInsetsGeometry padding;

  const GlassDialog({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlassCard(
          palette: palette,
          padding: padding,
          borderRadius: BorderRadius.circular(24),
          blur: 24,
          tint: palette.isDark ? palette.raisedSurface : Colors.white.withValues(alpha: 0.88),
          child: child,
        ),
      ),
    );
  }
}
