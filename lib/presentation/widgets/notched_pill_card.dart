import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../utils/theme_manager.dart';
import 'swipeable_tab_view.dart';

class NotchedPillCard extends StatelessWidget {
  final List<NotchedPillItem> items;
  final SwipeableTabController controller;
  final Widget? child;

  const NotchedPillCard({
    super.key,
    required this.items,
    required this.controller,
    this.child,
  }) : assert(items.length == 2);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    final bgColor = AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
    final borderColor =
        AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
    final scaffoldBg =
        AppColors.getBackground(isDark: isDark, isMonochrome: isMono);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Top Notch Visual (MyDuitGweh Signature)
          Positioned(
            top: -1,
            child: Container(
              width: 38,
              height: 7,
              decoration: BoxDecoration(
                color: scaffoldBg,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
                border: Border(
                  left: BorderSide(color: borderColor, width: 0.8),
                  right: BorderSide(color: borderColor, width: 0.8),
                  bottom: BorderSide(color: borderColor, width: 0.8),
                ),
              ),
            ),
          ),

          // Main Card Content with Pill Switcher
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Segmented Pill Container
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isMono
                        ? (isDark
                            ? const Color(0xFF27272A)
                            : const Color(0xFFF4F4F5))
                        : (isDark
                            ? AppColors.darkSurfaceVariantPastel
                            : AppColors.lightSurfaceVariantPastel),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity.abs() < 100) return;
                      final rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      controller.select(
                          context, (rtl ? velocity > 0 : velocity < 0) ? 1 : 0);
                    },
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final slot = constraints.maxWidth / items.length;
                        final activeFill = isMono
                            ? (isDark ? const Color(0xFF3F3F46) : Colors.white)
                            : (isDark ? AppColors.pastelLime : Colors.white);
                        final activeInk = isDark && isMono
                            ? Colors.white
                            : AppColors.textOnPastel;
                        final inactiveInk = isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary;

                        return AnimatedBuilder(
                          animation: controller,
                          builder: (context, _) {
                            final progress = controller.progress;
                            final reduceMotion =
                                MediaQuery.disableAnimationsOf(context);
                            final start = reduceMotion
                                ? progress
                                : Curves.easeInCubic.transform(progress);
                            final end = reduceMotion
                                ? progress
                                : Curves.easeOutCubic.transform(progress);
                            final selected = progress.round();

                            return Stack(
                              children: [
                                Positioned.directional(
                                  textDirection: Directionality.of(context),
                                  start: start * slot,
                                  end: (1 - end) * slot,
                                  top: 0,
                                  bottom: 0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: activeFill,
                                      borderRadius: BorderRadius.circular(100),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                              alpha: isDark ? .22 : .08),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    for (var index = 0;
                                        index < items.length;
                                        index++)
                                      Expanded(
                                        child: Semantics(
                                          button: true,
                                          selected: index == selected,
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              controller.select(context, index);
                                            },
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 9,
                                                      horizontal: 4),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  if (items[index].icon !=
                                                      null) ...[
                                                    Icon(
                                                      items[index].icon,
                                                      size: 15,
                                                      color: index == selected
                                                          ? (items[index]
                                                                  .iconColor ??
                                                              activeInk)
                                                          : inactiveInk,
                                                    ),
                                                    const SizedBox(width: 6),
                                                  ],
                                                  Flexible(
                                                    child: Text(
                                                      items[index].label,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                            fontSize: 13,
                                                            fontWeight: index ==
                                                                    selected
                                                                ? FontWeight
                                                                    .w700
                                                                : FontWeight
                                                                    .w500,
                                                            color: index ==
                                                                    selected
                                                                ? activeInk
                                                                : inactiveInk,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),

                if (child != null) ...[
                  const SizedBox(height: 14),
                  child!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NotchedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showTopNotch;
  final bool showBottomNotch;
  final Color? backgroundColor;
  final Color? borderColor;

  const NotchedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.showTopNotch = true,
    this.showBottomNotch = false,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    final effectiveBgColor = backgroundColor ??
        AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
    final effectiveBorderColor = borderColor ??
        AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;

    return Container(
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: effectiveBorderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Top Notch Visual (MyDuitGweh Signature)
          if (showTopNotch)
            Positioned(
              top: -1,
              child: Container(
                width: 38,
                height: 7,
                decoration: BoxDecoration(
                  color: scaffoldBg,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                  border: Border(
                    left: BorderSide(color: effectiveBorderColor, width: 0.8),
                    right: BorderSide(color: effectiveBorderColor, width: 0.8),
                    bottom: BorderSide(color: effectiveBorderColor, width: 0.8),
                  ),
                ),
              ),
            ),

          // Bottom Notch Visual (MyDuitGweh Signature)
          if (showBottomNotch)
            Positioned(
              bottom: -1,
              child: Container(
                width: 38,
                height: 7,
                decoration: BoxDecoration(
                  color: scaffoldBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10),
                  ),
                  border: Border(
                    left: BorderSide(color: effectiveBorderColor, width: 0.8),
                    right: BorderSide(color: effectiveBorderColor, width: 0.8),
                    top: BorderSide(color: effectiveBorderColor, width: 0.8),
                  ),
                ),
              ),
            ),

          Padding(
            padding: padding,
            child: child,
          ),
        ],
      ),
    );
  }
}

class NotchedPillItem {
  final String label;
  final IconData? icon;
  final Color? iconColor;

  const NotchedPillItem({
    required this.label,
    this.icon,
    this.iconColor,
  });
}
