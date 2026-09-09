import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'theme_palette.dart';

class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

/// The nav bar's signature look: a floating rounded pill, lifted off
/// the screen edge, with a soft violet indicator that slides behind
/// the active icon instead of just swapping color instantly. Shared
/// between the patient and admin shells so both feel like one product
/// on mobile.
///
/// When [palette] is null (Admin's usage), behavior is unchanged from
/// before — same opaque surface driven by [darkMode]. When [palette] is
/// provided (patient-side usage), the bar switches to a frosted glass
/// treatment driven by the selected theme.
class FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  final bool darkMode;
  final AppPalette? palette;

  /// Tabs that currently need attention — drawn with a small dot on the
  /// icon. In a fall-detection app an active emergency has to be visible
  /// from whatever tab you happen to be on, not only once you navigate to
  /// Alerts and find it.
  final Set<int> attentionIndexes;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.darkMode = false,
    this.palette,
    this.attentionIndexes = const {},
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final Color indicatorColor = p != null ? p.primary : AppColors.violet;
    final Color activeIconColor = p != null ? p.primary : AppColors.violet;
    final Color inactiveIconColor = p != null ? p.slateLight : (darkMode ? AppColors.adminTextMuted : AppColors.slateLight);
    final Color indicatorFill = p != null ? p.primarySoft : (darkMode ? AppColors.violet.withValues(alpha: 0.18) : AppColors.violetSoft);
    // Ring around the attention dot, matched to the bar it sits on so the
    // dot reads as punched out of the surface rather than stuck on top.
    final Color dotRingColor = p != null
        ? (p.isDark ? p.bgMid : Colors.white)
        : (darkMode ? AppColors.adminSurface : Colors.white);

    final barContent = LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / items.length;
        return Stack(
          alignment: Alignment.center,
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: slotWidth * currentIndex + 6,
              top: 6,
              width: slotWidth - 12,
              height: 52,
              child: Container(
                decoration: BoxDecoration(
                  color: indicatorFill,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isSelected = index == currentIndex;
                final needsAttention = attentionIndexes.contains(index);
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onTap(index),
                    // Every tab keeps its label at all times. Hiding the
                    // labels of unselected tabs (the previous behavior)
                    // left four of five destinations as icon guesswork —
                    // the exact thing a first-time or older user can't do.
                    child: Semantics(
                      selected: isSelected,
                      button: true,
                      label: needsAttention ? '${item.label}, needs attention' : item.label,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedScale(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutBack,
                            scale: isSelected ? 1.08 : 1.0,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  item.icon,
                                  size: 21,
                                  color: isSelected ? activeIconColor : inactiveIconColor,
                                ),
                                if (needsAttention)
                                  Positioned(
                                    top: -2,
                                    right: -3,
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: AppColors.danger,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: dotRingColor, width: 1.5),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.1,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? indicatorColor : inactiveIconColor,
                            ),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );

    // Patient-side (palette provided): frosted glass pill.
    if (p != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 66,
              decoration: BoxDecoration(
                color: p.navSurface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: p.glassBorder, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: p.shadow(lightAlpha: 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: barContent,
            ),
          ),
        ),
      );
    }

    // Admin usage (no palette): unchanged opaque surface.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 66,
        decoration: BoxDecoration(
          color: darkMode ? AppColors.adminSurface : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: darkMode ? Border.all(color: AppColors.adminBorder) : null,
          boxShadow: [
            BoxShadow(
              color: (darkMode ? Colors.black : AppColors.midnight).withValues(alpha: darkMode ? 0.25 : 0.10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: barContent,
      ),
    );
  }
}
