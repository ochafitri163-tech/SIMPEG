import 'dart:ui';

import 'package:flutter/material.dart';

class FloatingNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Bilah navigasi mengambang bergaya iOS Liquid Glass: kapsul kaca transparan
/// dengan tepian spekular, lensa aktif kaca yang meluncur mulus antar tab,
/// serta umpan balik sentuhan halus.
class FloatingNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FloatingNavItem> items;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar> {
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _skyActiveDark = Color(0xFF38BDF8);

  int? _pressedIndex;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNarrow = MediaQuery.of(context).size.width < 360;
    final double barHeight = isNarrow ? 58 : 62;
    final int itemCount = widget.items.length;
    final int safeIndex =
        itemCount > 0 ? widget.currentIndex.clamp(0, itemCount - 1) : 0;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          height: barHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.45)
                    : _navy.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.24)
                    : const Color(0xFF0284C7).withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: CustomPaint(
                foregroundPainter: _LiquidGlassRimPainter(isDark: isDark),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              const Color(0xFF1A2438).withValues(alpha: 0.64),
                              const Color(0xFF0F172A).withValues(alpha: 0.54),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.58),
                              const Color(0xFFF0F9FF).withValues(alpha: 0.38),
                              Colors.white.withValues(alpha: 0.48),
                            ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Pantulan kilau tipis pada separuh atas kapsul kaca
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: barHeight * 0.48,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white
                                      .withValues(alpha: isDark ? 0.10 : 0.38),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(5),
                        child: itemCount == 0
                            ? const SizedBox.shrink()
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final segmentWidth =
                                      constraints.maxWidth / itemCount;
                                  final isPressedActive =
                                      _pressedIndex == safeIndex;

                                  return Stack(
                                    children: [
                                      // Lensa Liquid Glass yang meluncur halus antar tab
                                      AnimatedPositioned(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        curve: Curves.easeOutCubic,
                                        left: safeIndex * segmentWidth,
                                        top: 0,
                                        bottom: 0,
                                        width: segmentWidth,
                                        child: AnimatedScale(
                                          scale: isPressedActive ? 0.95 : 1.0,
                                          duration:
                                              const Duration(milliseconds: 140),
                                          curve: Curves.easeOut,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: isDark
                                                    ? [
                                                        Colors.white.withValues(
                                                            alpha: 0.22),
                                                        Colors.white.withValues(
                                                            alpha: 0.10),
                                                      ]
                                                    : [
                                                        Colors.white.withValues(
                                                            alpha: 0.90),
                                                        const Color(0xFFE0F2FE)
                                                            .withValues(
                                                                alpha: 0.66),
                                                      ],
                                              ),
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: isDark ? 0.28 : 0.96,
                                                ),
                                                width: 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: isDark
                                                      ? Colors.black.withValues(
                                                          alpha: 0.28)
                                                      : _navy.withValues(
                                                          alpha: 0.10),
                                                  blurRadius: 12,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Baris item tab (ikon + label ringkas)
                                      Row(
                                        children:
                                            List.generate(itemCount, (index) {
                                          final item = widget.items[index];
                                          final isSelected = index == safeIndex;
                                          final isPressed =
                                              _pressedIndex == index;
                                          final Color activeColor = isDark
                                              ? _skyActiveDark
                                              : _navy;
                                          final Color inactiveColor = isDark
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF475569);
                                          final Color fgColor = isSelected
                                              ? activeColor
                                              : inactiveColor;

                                          return Expanded(
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => widget.onTap(index),
                                              onTapDown: (_) => setState(
                                                  () => _pressedIndex = index),
                                              onTapUp: (_) => setState(
                                                  () => _pressedIndex = null),
                                              onTapCancel: () => setState(
                                                  () => _pressedIndex = null),
                                              child: AnimatedScale(
                                                scale: isPressed
                                                    ? 0.93
                                                    : (isSelected ? 1.03 : 1.0),
                                                duration: const Duration(
                                                    milliseconds: 160),
                                                curve: Curves.easeOut,
                                                child: Center(
                                                  child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                    ),
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          isSelected
                                                              ? item
                                                                  .selectedIcon
                                                              : item.icon,
                                                          size: isNarrow
                                                              ? 19
                                                              : 21,
                                                          color: fgColor,
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                            item.label,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              color: fgColor,
                                                              fontSize: isNarrow
                                                                  ? 9.5
                                                                  : 10.5,
                                                              fontWeight:
                                                                  isSelected
                                                                      ? FontWeight
                                                                          .w700
                                                                      : FontWeight
                                                                          .w600,
                                                              letterSpacing:
                                                                  0.1,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Melukis tepian spekular prismatik khas permukaan Liquid Glass.
class _LiquidGlassRimPainter extends CustomPainter {
  final bool isDark;

  const _LiquidGlassRimPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = size.height / 2;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular((radius - 0.75).clamp(0.0, double.infinity)),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.36),
                const Color(0xFF7DD3FC).withValues(alpha: 0.16),
                Colors.white.withValues(alpha: 0.24),
              ]
            : [
                Colors.white.withValues(alpha: 0.98),
                const Color(0xFFBAE6FD).withValues(alpha: 0.52),
                Colors.white.withValues(alpha: 0.80),
              ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
