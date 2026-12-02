import 'dart:ui';

import 'package:flutter/material.dart';

/// Clean seamless gradient backdrop rendered behind frosted glass surfaces
/// without floating radial spots/orbs.
class GlassAtmosphereBackground extends StatelessWidget {
  const GlassAtmosphereBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF0A101B),
                  Color(0xFF0D1526),
                ]
              : const [
                  Color(0xFFF3F8FD),
                  Color(0xFFEAF2FB),
                ],
        ),
      ),
    );
  }
}

/// Seamless water/sky backdrop rendered behind frosted glass surfaces.
/// Uses a dedicated [RepaintBoundary] so scrolling content over it does not
/// re-rasterize the background gradient.
class GlassAtmosphere extends StatelessWidget {
  final Widget child;

  const GlassAtmosphere({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: GlassAtmosphereBackground(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Frosted glass container with real backdrop blur, specular highlight gradient,
/// hairline rim border, and adaptive light/dark depth.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final bool enableBlur;
  final Color? tintColor;
  final Color? borderColor;
  final double borderWidth;
  final List<Color>? gradientColors;
  final double? width;
  final List<BoxShadow>? boxShadow;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 18,
    this.blurSigma = 12,
    this.enableBlur = false,
    this.tintColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.gradientColors,
    this.width,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final startColor = tintColor != null
        ? Color.lerp(
            isDark
                ? const Color(0xFF162235).withValues(alpha: 0.74)
                : Colors.white.withValues(alpha: 0.76),
            tintColor!.withValues(alpha: isDark ? 0.26 : 0.14),
            0.45,
          )!
        : (isDark
            ? const Color(0xFF172236).withValues(alpha: 0.74)
            : Colors.white.withValues(alpha: 0.74));

    final endColor = tintColor != null
        ? Color.lerp(
            isDark
                ? const Color(0xFF0E1728).withValues(alpha: 0.62)
                : const Color(0xFFF0F9FF).withValues(alpha: 0.60),
            tintColor!.withValues(alpha: isDark ? 0.14 : 0.08),
            0.40,
          )!
        : (isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.60)
            : const Color(0xFFF0F9FF).withValues(alpha: 0.58));

    final resolvedBorder = borderColor ??
        (tintColor != null
            ? tintColor!.withValues(alpha: isDark ? 0.34 : 0.26)
            : (isDark
                ? Colors.white.withValues(alpha: 0.15)
                : Color.alphaBlend(
                    const Color(0xFF0284C7).withValues(alpha: 0.14),
                    Colors.white.withValues(alpha: 0.90),
                  )));

    final resolvedShadow = boxShadow ??
        [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFF0D2C6E).withValues(alpha: 0.06),
            blurRadius: isDark ? 20 : 18,
            offset: const Offset(0, 6),
          ),
        ];

    final innerPanel = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors ?? [startColor, endColor],
        ),
        border: Border.all(color: resolvedBorder, width: borderWidth),
      ),
      child: child,
    );

    Widget surface = Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: resolvedShadow,
      ),
      child: enableBlur
          ? RepaintBoundary(
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: innerPanel,
                ),
              ),
            )
          : innerPanel,
    );

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }

    return surface;
  }
}

/// Frosted glass icon tile used across profile detail cards and sections.
class GlassIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double borderRadius;

  const GlassIconBox({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
    this.iconSize = 20,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.32 : 0.22),
          width: 1,
        ),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Compact frosted stat/bucket tile with high-contrast text in light and dark
/// themes.
class GlassMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final EdgeInsetsGeometry? padding;

  const GlassMetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding ??
          const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.28 : 0.20),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted segmented control bar for filtering tabs or toggles on subscreens.
class GlassSegmentedTabBar<T> extends StatelessWidget {
  final List<({T value, String label, IconData? icon})> items;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final Color activeColor;

  const GlassSegmentedTabBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    this.activeColor = const Color(0xFF0D2C6E),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      borderRadius: 14,
      blurSigma: 12,
      padding: const EdgeInsets.all(4),
      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.20)
              : const Color(0xFF0D2C6E).withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _SegmentItem(
                label: items[i].label,
                icon: items[i].icon,
                selected: items[i].value == selectedValue,
                activeColor: activeColor,
                onTap: () => onSelected(items[i].value),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? activeColor
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: selected
                ? Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  )
                : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : unselectedColor,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : unselectedColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Consistent uppercase section heading for lists inside [GlassAtmosphere].
class GlassSectionLabel extends StatelessWidget {
  final String text;

  const GlassSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF546881),
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Frosted accent gradient hero card used for primary financial summaries
/// (Payroll, THR, Insentif).
class GlassHeroBanner extends StatelessWidget {
  final String label;
  final String amountText;
  final String? subtitle;
  final Color startColor;
  final Color endColor;
  final VoidCallback? onTap;
  final bool showDownloadIcon;

  const GlassHeroBanner({
    super.key,
    required this.label,
    required this.amountText,
    required this.startColor,
    required this.endColor,
    this.subtitle,
    this.onTap,
    this.showDownloadIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);

    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [startColor, endColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.30),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: endColor.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (showDownloadIcon) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.file_download_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amountText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.90),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      ),
    );
  }
}

/// Responsive key-value row that pushes [trailing] flush to the right edge
/// on wide screens while capping trailing width on narrow screens so neither
/// side overflows.
class GlassTrailingRow extends StatelessWidget {
  final Widget leading;
  final Widget trailing;
  final double gap;
  final double maxTrailingFraction;
  final CrossAxisAlignment crossAxisAlignment;

  const GlassTrailingRow({
    super.key,
    required this.leading,
    required this.trailing,
    this.gap = 12,
    this.maxTrailingFraction = 0.45,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth =
            (constraints.maxWidth - gap).clamp(0.0, double.infinity);
        final maxTrailingWidth = constraints.hasBoundedWidth
            ? availableWidth * maxTrailingFraction
            : 220.0;
        return Row(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            Expanded(child: leading),
            SizedBox(width: gap),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTrailingWidth),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: trailing,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Translucent tinted highlight row for financial totals inside glass cards.
class GlassHighlightRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final String value;
  final Color accentColor;
  final double valueFontSize;

  const GlassHighlightRow({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.accentColor = const Color(0xFF0284C7),
    this.valueFontSize = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark
        ? Color.lerp(accentColor, Colors.white, 0.52)!
        : Color.lerp(accentColor, const Color(0xFF0F172A), 0.35)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.36 : 0.24),
          width: 1,
        ),
      ),
      child: GlassTrailingRow(
        gap: 8,
        leading: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 1),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 10.5,
                  color: fg.withValues(alpha: 0.85),
                ),
              ),
            ],
          ],
        ),
        trailing: Text(
          value,
          style: TextStyle(
            fontSize: valueFontSize,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Primary glass-accented CTA button with subtle white rim and gradient fill.
class GlassPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isLoading;
  final VoidCallback? onPressed;
  final Color startColor;
  final Color endColor;

  const GlassPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.onPressed,
    this.startColor = const Color(0xFF0D2C6E),
    this.endColor = const Color(0xFF1D4ED8),
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(15);

    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [startColor, endColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: startColor.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.black12,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
