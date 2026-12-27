import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Ambient OLED / Alabaster canvas with subtle top radial light fields so
/// frosted glass bars and cards refract depth cleanly.
class AmbientBackdrop extends StatelessWidget {
  final Widget child;
  const AmbientBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return DecoratedBox(
      decoration: BoxDecoration(color: ft.canvas),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: -90,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [ft.glowPrimary, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -80,
            right: -110,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [ft.glowSecondary, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Real frosted BackdropFilter glass surface with 1px specular rim.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? fillColor;
  final Color? borderColor;
  final List<BoxShadow>? shadows;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blur = 22,
    this.padding,
    this.fillColor,
    this.borderColor,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fillColor ?? ft.glassFill,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor ?? ft.specularRim,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Sleek Linear/Revolut hairline bento card with optional spotlight accent glow.
class FintechCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? accentColor;
  final Color? backgroundColor;
  final bool spotlight;

  const FintechCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 20,
    this.onTap,
    this.accentColor,
    this.backgroundColor,
    this.spotlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final isDark = context.isDark;
    final accent = accentColor ?? ft.emerald;
    final bg = backgroundColor ?? ft.surfaceCard;

    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      gradient: spotlight
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      Color.alphaBlend(accent.withValues(alpha: 0.14), bg),
                      bg,
                    ]
                  : [
                      Color.alphaBlend(accent.withValues(alpha: 0.08), bg),
                      bg,
                    ],
            )
          : null,
      color: spotlight ? null : bg,
      border: Border.all(
        color: spotlight ? accent.withValues(alpha: isDark ? 0.36 : 0.28) : ft.hairline,
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: const Color(0x0A0F172A),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
    );

    final inner = padding != null ? Padding(padding: padding!, child: child) : child;

    return Container(
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? inner
            : InkWell(
                borderRadius: BorderRadius.circular(borderRadius),
                onTap: onTap,
                child: inner,
              ),
      ),
    );
  }
}

/// Frosted floating glass bottom navigation dock (Linear / Revolut capsule).
class GlassDockItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const GlassDockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class FloatingGlassDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<GlassDockItem> items;

  const FloatingGlassDock({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, bottomInset > 0 ? bottomInset + 8 : 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: GlassSurface(
            borderRadius: 32,
            blur: 26,
            fillColor: ft.glassStrongFill,
            borderColor: isDark ? const Color(0x2EFFFFFF) : const Color(0xCCFFFFFF),
            padding: const EdgeInsets.all(6),
            shadows: [
              BoxShadow(
                color: ft.dockShadow,
                blurRadius: isDark ? 30 : 24,
                offset: const Offset(0, 10),
                spreadRadius: isDark ? -4 : -2,
              ),
            ],
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return SizedBox(
                  height: 54,
                  child: Stack(
                    children: [
                      // Animated sliding glass pill indicator
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        left: selectedIndex * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            color: isDark
                                ? ft.emerald.withValues(alpha: 0.18)
                                : ft.emerald.withValues(alpha: 0.12),
                            border: Border.all(
                              color: ft.emerald.withValues(alpha: isDark ? 0.35 : 0.24),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (int i = 0; i < items.length; i++)
                            Expanded(
                              child: _DockButton(
                                item: items[i],
                                selected: i == selectedIndex,
                                onTap: () {
                                  if (i != selectedIndex) {
                                    HapticFeedback.selectionClick();
                                    onSelected(i);
                                  }
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final GlassDockItem item;
  final bool selected;
  final VoidCallback onTap;

  const _DockButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final color = selected ? ft.emerald : ft.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? item.activeIcon : item.icon,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? ft.textPrimary : ft.textSecondary,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sleek circular frosted icon button for headers and actions.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget? child;
  final Color? accentColor;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.child,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: accentColor != null ? accentColor!.withValues(alpha: 0.14) : ft.surfaceElevated,
        shape: CircleBorder(
          side: BorderSide(
            color: accentColor != null ? accentColor!.withValues(alpha: 0.3) : ft.hairline,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: child ??
                  Icon(
                    icon,
                    size: 19,
                    color: accentColor ?? ft.textPrimary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill badge with crisp border & fintech micro-typography.
class FintechTag extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const FintechTag({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.16 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: context.isDark ? 0.32 : 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp Linear-style segmented pill switcher.
class FintechSegmented<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  const FintechSegmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ft.surfaceInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ft.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.map((entry) {
          final selected = entry.$1 == value;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(entry.$1);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? ft.surfaceCard : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                border: selected ? Border.all(color: ft.hairline) : null,
              ),
              child: Text(
                entry.$2,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? ft.textPrimary : ft.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Modal bottom sheet wrapped in frosted glass & specular hairline rim.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      final ft = ctx.ft;
      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(10, 0, 10, bottomInset + 10),
        child: GlassSurface(
          borderRadius: 28,
          blur: 28,
          fillColor: ft.glassStrongFill,
          borderColor: ft.specularRim,
          shadows: [
            BoxShadow(
              color: ft.dockShadow,
              blurRadius: 32,
              offset: const Offset(0, -4),
            ),
          ],
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ft.textTertiary.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      );
    },
  );
}
