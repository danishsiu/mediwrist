import 'package:flutter/material.dart';
import 'app_theme.dart';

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
class FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  final bool darkMode;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.darkMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 64,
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / items.length;
            return Stack(
              alignment: Alignment.center,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: slotWidth * currentIndex + 8,
                  top: 8,
                  width: slotWidth - 16,
                  height: 48,
                  child: Container(
                    decoration: BoxDecoration(
                      color: darkMode ? AppColors.violet.withValues(alpha: 0.18) : AppColors.violetSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(items.length, (index) {
                    final item = items[index];
                    final isSelected = index == currentIndex;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => onTap(index),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: isSelected ? 10.5 : 0,
                            height: isSelected ? 1.2 : 0.01,
                            fontWeight: FontWeight.w600,
                            color: AppColors.violet,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutBack,
                                scale: isSelected ? 1.08 : 1.0,
                                child: Icon(
                                  item.icon,
                                  size: 22,
                                  color: isSelected ? AppColors.violet : (darkMode ? AppColors.adminTextMuted : AppColors.slateLight),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(item.label, maxLines: 1, overflow: TextOverflow.clip),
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
        ),
      ),
    );
  }
}
