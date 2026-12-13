import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/prism_colors.dart';
import '../levels/chapters.dart';

/// Handcrafted 3D tactile arcade button with physical extruded bottom lip,
/// glossy top bevel highlight, and mechanical press-down feel.
class TactileButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color topColor;
  final Color bottomColor;
  final Color lipColor;
  final Color? borderColor;
  final double borderRadius;
  final double lipHeight;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final bool enabled;
  final bool glowing;

  const TactileButton({
    super.key,
    required this.child,
    required this.topColor,
    required this.bottomColor,
    required this.lipColor,
    this.onTap,
    this.borderColor,
    this.borderRadius = 18,
    this.lipHeight = 5.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.width,
    this.height,
    this.enabled = true,
    this.glowing = false,
  });

  /// Vibrant colored CTA button built directly from a PrismColor spec.
  factory TactileButton.prism({
    Key? key,
    required PrismColor color,
    required Widget child,
    VoidCallback? onTap,
    double borderRadius = 20,
    double lipHeight = 5.5,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    double? width,
    double? height,
    bool enabled = true,
    bool glowing = true,
  }) {
    final spec = kPrismColorSpecs[color]!;
    return TactileButton(
      key: key,
      onTap: onTap,
      topColor: spec.light,
      bottomColor: spec.main,
      lipColor: spec.dark,
      borderColor: Colors.white.withValues(alpha: 0.32),
      borderRadius: borderRadius,
      lipHeight: lipHeight,
      padding: padding,
      width: width,
      height: height,
      enabled: enabled,
      glowing: glowing,
      child: child,
    );
  }

  /// High-contrast surface game button that never blends into its background.
  factory TactileButton.surface({
    Key? key,
    required PrismThemeData theme,
    required Widget child,
    VoidCallback? onTap,
    double borderRadius = 18,
    double lipHeight = 4.5,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    double? width,
    double? height,
    bool enabled = true,
    Color? highlightBorder,
  }) {
    final top = theme.isDark
        ? Color.lerp(theme.surfaceCard, Colors.white, 0.06)!
        : Color.lerp(theme.surfaceCard, Colors.white, 0.35)!;
    return TactileButton(
      key: key,
      onTap: onTap,
      topColor: top,
      bottomColor: theme.surfaceCard,
      lipColor: theme.surfaceCardLip,
      borderColor: highlightBorder ?? theme.surfaceBorder,
      borderRadius: borderRadius,
      lipHeight: lipHeight,
      padding: padding,
      width: width,
      height: height,
      enabled: enabled,
      glowing: false,
      child: child,
    );
  }

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final pressOffset = (_pressed && _interactive) ? widget.lipHeight - 1.0 : 0.0;

    return Opacity(
      opacity: widget.enabled ? 1.0 : 0.45,
      child: MouseRegion(
        cursor:
            _interactive ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _interactive ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _interactive
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onTap?.call();
                }
              : null,
          onTapCancel:
              _interactive ? () => setState(() => _pressed = false) : null,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: Stack(
              clipBehavior: Clip.none,
              fit: (widget.width != null && widget.height != null)
                  ? StackFit.expand
                  : StackFit.loose,
              children: [
                // Extruded 3D bottom lip + grounded shadow
                Positioned.fill(
                  top: widget.lipHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.lipColor,
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      boxShadow: [
                        BoxShadow(
                          color: (widget.glowing
                                  ? widget.bottomColor
                                  : Colors.black)
                              .withValues(alpha: widget.glowing ? 0.38 : 0.24),
                          blurRadius: widget.glowing ? 16 : 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
                // Pressable top face
                AnimatedContainer(
                  duration: const Duration(milliseconds: 70),
                  curve: Curves.easeOut,
                  width: widget.width,
                  transform: Matrix4.translationValues(0, pressOffset, 0),
                  margin: EdgeInsets.only(bottom: widget.lipHeight),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [widget.topColor, widget.bottomColor],
                      stops: const [0.0, 0.55],
                    ),
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    border: Border.all(
                      color: widget.borderColor ??
                          Colors.white.withValues(alpha: 0.22),
                      width: 1.5,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Crisp top rim glass highlight (flush at top edge, never overlapping content)
                      Positioned(
                        top: 2,
                        left: 12,
                        right: 12,
                        child: Container(
                          height: 2.0,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Padding(
                        padding: widget.padding,
                        child: widget.child,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chunky square 3D icon button for top HUD controls.
class TactileIconButton extends StatelessWidget {
  final IconData icon;
  final PrismThemeData theme;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;
  final PrismColor? prismColor;

  const TactileIconButton({
    super.key,
    required this.icon,
    required this.theme,
    required this.onTap,
    this.tooltip,
    this.iconColor,
    this.prismColor,
  });

  @override
  Widget build(BuildContext context) {
    final btn = prismColor != null
        ? TactileButton.prism(
            color: prismColor!,
            onTap: onTap,
            width: 44,
            height: 46,
            borderRadius: 14,
            lipHeight: 4.0,
            padding: EdgeInsets.zero,
            glowing: false,
            child: Center(
              child: Icon(icon, color: Colors.white, size: 21),
            ),
          )
        : TactileButton.surface(
            theme: theme,
            onTap: onTap,
            width: 44,
            height: 46,
            borderRadius: 14,
            lipHeight: 4.0,
            padding: EdgeInsets.zero,
            child: Center(
              child: Icon(
                icon,
                color: iconColor ?? theme.textPrimary,
                size: 21,
              ),
            ),
          );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Grounded arcade stat capsule (Coins / Stars) with crisp contrast.
class GameStatBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final PrismThemeData theme;

  const GameStatBadge({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 13, 5),
      decoration: BoxDecoration(
        color: theme.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.surfaceBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: theme.surfaceCardLip,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: theme.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 14.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Studio-grade LIVE ANIMATED atmospheric backdrop combining volumetric lighting,
/// smooth layered silhouettes, drifting bokeh, flowing waves/auroras, and
/// vignette-masked textures for every Shop Theme and Campaign Chapter.
class PrismBackdrop extends StatefulWidget {
  final PrismThemeData theme;
  final CampaignChapter? chapter;
  final bool compactCard;
  final bool animate;
  final Widget child;

  const PrismBackdrop({
    super.key,
    required this.theme,
    required this.child,
    this.chapter,
    this.compactCard = false,
    this.animate = true,
  });

  @override
  State<PrismBackdrop> createState() => _PrismBackdropState();
}

class _PrismBackdropState extends State<PrismBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PrismBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDefaultTheme = widget.theme.id == PrismThemeId.midnightNeon ||
        widget.theme.id == PrismThemeId.nordicLight;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [widget.theme.bgTop, widget.theme.bgBottom],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final phase = _controller.value;
                  return CustomPaint(
                    painter: _BackdropPatternPainter(
                      theme: widget.theme,
                      compactCard: widget.compactCard,
                      phase: phase,
                    ),
                    foregroundPainter: widget.chapter != null
                        ? ChapterMotifPainter(
                            chapter: widget.chapter!,
                            isDark: widget.theme.isDark,
                            intensity: isDefaultTheme ? 0.95 : 0.35,
                            phase: phase,
                          )
                        : null,
                  );
                },
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Shared volumetric painting helpers for lush, soft, non-distracting studio art.
void _paintSoftOrb(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  double alpha,
) {
  if (radius <= 0.5 || alpha <= 0.001) return;
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.35),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

void _paintLuminousSpark(
  Canvas canvas,
  Offset center,
  double coreRadius,
  Color color,
  double alpha,
) {
  // Soft warm outer bloom + bright pinpoint core (NO sticks or hard outlines!)
  _paintSoftOrb(canvas, center, coreRadius * 4.8, color, alpha * 0.55);
  canvas.drawCircle(
    center,
    coreRadius,
    Paint()..color = Colors.white.withValues(alpha: (alpha * 0.92).clamp(0.0, 1.0)),
  );
}

void _paintSoftMountainRidge(
  Canvas canvas,
  Size size, {
  required double baseHeightFrac,
  required List<double> peaks,
  required Color topColor,
  required Color bottomColor,
}) {
  final path = Path()..moveTo(0, size.height);
  final n = peaks.length;
  final segW = size.width / (n - 1);
  final pts = List.generate(
    n,
    (i) => Offset(i * segW, size.height * (baseHeightFrac - peaks[i])),
  );
  path.lineTo(pts.first.dx, pts.first.dy);
  for (int i = 0; i < n - 1; i++) {
    final p0 = pts[i];
    final p1 = pts[i + 1];
    final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
    path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  path.lineTo(size.width, size.height);
  path.close();

  final minY = pts.map((p) => p.dy).reduce(math.min);
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromLTRB(0, minY, size.width, size.height)),
  );
}

class _BackdropPatternPainter extends CustomPainter {
  final PrismThemeData theme;
  final bool compactCard;
  final double phase; // 0.0 -> 1.0 seamless loop
  const _BackdropPatternPainter({
    required this.theme,
    this.compactCard = false,
    this.phase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final minDim = math.min(w, h);
    final sc = compactCard ? 0.52 : 1.0;
    final tau = phase * math.pi * 2.0;

    // Universal gently breathing & drifting volumetric ambient lighting
    final orb1 = Offset(
      w * (0.83 + 0.06 * math.cos(tau)),
      h * (0.15 + 0.05 * math.sin(tau)),
    );
    final orb2 = Offset(
      w * (0.14 - 0.05 * math.sin(tau)),
      h * (0.86 + 0.05 * math.cos(tau)),
    );
    _paintSoftOrb(
      canvas,
      orb1,
      minDim * (0.72 + 0.06 * math.sin(tau)),
      theme.accent,
      (theme.isDark ? 0.22 : 0.14) * (0.90 + 0.14 * math.sin(tau)),
    );
    _paintSoftOrb(
      canvas,
      orb2,
      minDim * (0.65 + 0.05 * math.cos(tau)),
      theme.isDark ? kPrismColorSpecs[PrismColor.violet]!.main : theme.accent,
      (theme.isDark ? 0.15 : 0.08) * (0.90 + 0.14 * math.cos(tau)),
    );

    switch (theme.pattern) {
      case BackdropPattern.dots:
        // MIDNIGHT PRISM / NORDIC SLATE: Floating frosted glass prism panes + shimmering micro dot wave
        for (int i = 0; i < 3; i++) {
          final driftY = math.sin(tau + i * 2.1) * 14.0 * sc;
          final driftX = math.cos(tau + i * 1.4) * 10.0 * sc;
          final rx = w * (0.15 + i * 0.36) + driftX;
          final ry = h * (0.22 + (i % 2) * 0.45) + driftY;
          canvas.save();
          canvas.translate(rx, ry);
          canvas.rotate(-0.42 + i * 0.25 + math.sin(tau + i) * 0.05);
          final paneW = minDim * (0.36 + i * 0.06);
          final paneH = paneW * 0.52;
          final rect =
              Rect.fromCenter(center: Offset.zero, width: paneW, height: paneH);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(18 * sc)),
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (theme.isDark ? Colors.white : theme.accent)
                      .withValues(alpha: theme.isDark ? 0.055 : 0.075),
                  Colors.transparent,
                ],
              ).createShader(rect),
          );
          canvas.restore();
        }
        // Subtle sweeping diagonal shimmer across micro dot grid
        final dotColor = theme.isDark ? Colors.white : theme.boardFrame;
        final step = (compactCard ? 22.0 : 28.0) * sc;
        final baseDotAlpha = theme.isDark ? 0.035 : 0.045;
        final dotPaint = Paint();
        for (double y = step; y < h; y += step) {
          for (double x = step; x < w; x += step) {
            final wave = math.sin((x / w) * 4.0 + (y / h) * 3.0 - tau * 2.0);
            final boost = wave > 0 ? math.pow(wave, 3).toDouble() * 0.08 : 0.0;
            dotPaint.color = dotColor.withValues(alpha: baseDotAlpha + boost);
            canvas.drawCircle(
              Offset(x, y),
              (1.0 + boost * 6.0) * sc,
              dotPaint,
            );
          }
        }

      case BackdropPattern.prismWaves:
        // OKYANUS DALGASI: Smoothly rolling multi-layered turquoise ocean swells, breathing moon & rising bokeh pearls!
        final moonCenter = Offset(
          w * 0.72,
          h * 0.24 + math.sin(tau) * 4.0 * sc,
        );
        _paintSoftOrb(
          canvas,
          moonCenter,
          minDim * (0.34 + 0.04 * math.sin(tau)),
          const Color(0xFF9EF5FF),
          0.25 + 0.05 * math.sin(tau),
        );
        final moonR = minDim * (compactCard ? 0.14 : 0.075);
        canvas.drawCircle(
          moonCenter,
          moonR,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFE6FDFF).withValues(alpha: 0.78),
                const Color(0xFF66E6F5).withValues(alpha: 0.26),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: moonCenter, radius: moonR)),
        );
        // 5 continuously rolling ocean wave layers with integer parallax speeds (100% seamless loop!)
        final waveSpecs = [
          (0.48, 0.045, 2.0, 0.4, 1.0, const Color(0xFF1985A1), 0.22),
          (0.58, 0.055, 2.0, 1.7, -1.0, const Color(0xFF00B8D4), 0.28),
          (0.69, 0.050, 2.0, 3.0, 2.0, const Color(0xFF0A6C8F), 0.36),
          (0.80, 0.045, 2.0, 4.3, -2.0, const Color(0xFF074966), 0.48),
          (0.90, 0.035, 2.0, 5.5, 3.0, const Color(0xFF042B40), 0.65),
        ];
        final stepX = compactCard ? 8.0 : 10.0;
        for (final (yFrac, ampFrac, freq, initPhase, speed, col, alpha)
            in waveSpecs) {
          final baseY = h * yFrac + math.sin(tau + initPhase) * (h * 0.012);
          final amp = h * ampFrac;
          final animPhase = initPhase + tau * speed;
          final fill = Path()..moveTo(0, h);
          final crest = Path();
          for (double x = 0; x <= w + stepX; x += stepX) {
            final y = baseY +
                math.sin((x / w) * math.pi * freq + animPhase) * amp +
                math.cos((x / w) * math.pi * (freq * 0.5) - animPhase * 0.5) *
                    (amp * 0.32);
            fill.lineTo(x, y);
            if (x == 0) {
              crest.moveTo(x, y);
            } else {
              crest.lineTo(x, y);
            }
          }
          fill.lineTo(w, h);
          fill.close();
          canvas.drawPath(
            fill,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  col.withValues(alpha: alpha),
                  theme.bgBottom.withValues(alpha: alpha * 0.5),
                ],
              ).createShader(Rect.fromLTRB(0, baseY - amp, w, h)),
          );
          canvas.drawPath(
            crest,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6 * sc
              ..color = const Color(0xFFB8F8FF).withValues(alpha: alpha * 0.55),
          );
        }
        // Gently rising underwater bokeh light pearls (seamless modulo wrap + edge fade)
        final rng = math.Random(404);
        final pearlCount = compactCard ? 8 : 22;
        for (int i = 0; i < pearlCount; i++) {
          final bx = rng.nextDouble() * w;
          final baseProg = rng.nextDouble();
          final speedInt = (i % 2) + 1;
          final prog = (baseProg - phase * speedInt) % 1.0;
          final normProg = prog < 0 ? prog + 1.0 : prog;
          final py = h * (0.44 + normProg * 0.56);
          final px = bx + math.sin(tau * 2.0 + i * 1.3) * (10.0 * sc);
          final edgeFade = math.sin(normProg * math.pi).clamp(0.0, 1.0);
          _paintSoftOrb(
            canvas,
            Offset(px, py),
            (4.0 + rng.nextDouble() * 9.0) * sc,
            const Color(0xFF9EF5FF),
            (0.24 + rng.nextDouble() * 0.16) * edgeFade,
          );
        }

      case BackdropPattern.sakuraPetals:
        // SAKURA VELVET: Breathing blush sunlight + softly drifting, swaying & tumbling cherry blossom petals!
        _paintSoftOrb(
          canvas,
          Offset(w * (0.84 + 0.03 * math.sin(tau)), h * 0.20),
          minDim * (0.50 + 0.04 * math.sin(tau)),
          Colors.white,
          0.44,
        );
        _paintSoftOrb(
          canvas,
          Offset(w * 0.18, h * (0.78 + 0.03 * math.cos(tau))),
          minDim * 0.46,
          theme.accent,
          0.18,
        );
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.90,
          peaks: const [0.05, 0.12, 0.08, 0.16, 0.09],
          topColor: const Color(0xFFD68AA5).withValues(alpha: 0.30),
          bottomColor: const Color(0xFFC26F8D).withValues(alpha: 0.08),
        );
        // Drifting, swaying, rotating sakura petals (seamless full-wrap across viewport!)
        final rng = math.Random(99);
        final petalCount = compactCard ? 12 : 30;
        final spanX = w + 48.0 * sc;
        final spanY = h + 48.0 * sc;
        for (int i = 0; i < petalCount; i++) {
          final bx = rng.nextDouble() * spanX;
          final by = rng.nextDouble() * spanY;
          final pr = (5.0 + rng.nextDouble() * 9.5) * sc;
          final baseAng = rng.nextDouble() * math.pi;
          final isFar = i % 3 == 0;
          final speedY = isFar ? 1.0 : 2.0;
          final speedX = 1.0;

          final px = ((bx + phase * spanX * speedX) % spanX) -
              24.0 * sc +
              math.sin(tau * 2.0 + i * 1.1) * (14.0 * sc);
          final py = ((by + phase * spanY * speedY) % spanY) - 24.0 * sc;
          final ang = baseAng +
              tau * (i.isEven ? 1.0 : -1.0) +
              math.sin(tau * 2.0 + i) * 0.45;
          // Gentle flutter scale simulating 3D leaf tumble
          final flutter = 0.65 + 0.35 * math.cos(tau * 2.0 + i * 1.7);

          canvas.save();
          canvas.translate(px, py);
          canvas.rotate(ang);
          canvas.scale(1.0, flutter);
          final p = Path()
            ..moveTo(-pr, 0)
            ..quadraticBezierTo(0, -pr * 0.85, pr, 0)
            ..quadraticBezierTo(0, pr * 0.65, -pr, 0)
            ..close();
          canvas.drawPath(
            p,
            Paint()
              ..color = (i.isEven ? Colors.white : theme.accent)
                  .withValues(alpha: isFar ? 0.22 : 0.40),
          );
          canvas.restore();
        }

      case BackdropPattern.hexGrid:
        // ZÜMRÜT PETEK: Expanding bioluminescent emerald pulse ripple across honeycomb lattice!
        final center = Offset(
          w * (0.52 + 0.06 * math.cos(tau)),
          h * (0.45 + 0.05 * math.sin(tau)),
        );
        _paintSoftOrb(
          canvas,
          center,
          minDim * (0.65 + 0.08 * math.sin(tau)),
          theme.accent,
          0.22,
        );
        final r = 28.0 * sc;
        final hw = math.sqrt(3) * r;
        final hh = r * 1.5;
        final maxDist = math.max(w, h) * 0.72;
        final pulseWave = (phase * 2.0) % 1.0;
        int idx = 0;
        for (int row = -1; row * hh < h + r; row++) {
          final xOff = row.isOdd ? hw / 2 : 0.0;
          for (int col = -1; col * hw < w + hw; col++) {
            idx++;
            final cx = col * hw + xOff;
            final cy = row * hh;
            final distRatio =
                ((Offset(cx, cy) - center).distance / maxDist).clamp(0.0, 1.0);
            final fade = (1.0 - distRatio * distRatio).clamp(0.0, 1.0);
            if (fade < 0.07) continue;

            // Smooth expanding emerald energy ring
            double ringDelta = (distRatio - pulseWave).abs();
            if (ringDelta > 0.5) ringDelta = 1.0 - ringDelta;
            final ringGlow =
                (1.0 - (ringDelta / 0.20)).clamp(0.0, 1.0);
            final ringBoost = ringGlow * ringGlow;

            final path = Path();
            for (int i = 0; i < 6; i++) {
              final ang = (math.pi / 3) * i - math.pi / 6;
              final px = cx + r * 0.94 * math.cos(ang);
              final py = cy + r * 0.94 * math.sin(ang);
              if (i == 0) {
                path.moveTo(px, py);
              } else {
                path.lineTo(px, py);
              }
            }
            path.close();

            final shimmer =
                0.5 + 0.5 * math.sin(tau * 2.0 + idx * 0.85);
            if (idx % 5 == 0 || ringBoost > 0.25) {
              canvas.drawPath(
                path,
                Paint()
                  ..color = theme.accent.withValues(
                    alpha: ((idx % 5 == 0 ? 0.14 * shimmer : 0.0) +
                            ringBoost * 0.14) *
                        fade,
                  ),
              );
            }
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = (1.05 + ringBoost * 0.7) * sc
                ..color = const Color(0xFF7AF2CA)
                    .withValues(alpha: (0.18 + ringBoost * 0.26) * fade),
            );
          }
        }

      case BackdropPattern.diagonalStripes:
        // GÜN BATIMI: Breathing golden sun corona, drifting atmospheric dusk mist & rising golden dust motes!
        final sunCenter = Offset(
          w * 0.50,
          h * (compactCard ? 0.48 : 0.34) + math.sin(tau) * 5.0 * sc,
        );
        final sunR = minDim * (compactCard ? 0.26 : 0.16);
        _paintSoftOrb(
          canvas,
          sunCenter,
          sunR * (2.9 + 0.32 * math.sin(tau)),
          const Color(0xFFFF9A44),
          0.32 + 0.06 * math.sin(tau),
        );
        // Subtle expanding sun halo ring
        final haloFrac = (phase * 2.0) % 1.0;
        final haloR = sunR * (1.05 + haloFrac * 1.4);
        canvas.drawCircle(
          sunCenter,
          haloR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0 * sc
            ..color = const Color(0xFFFFD67A)
                .withValues(alpha: (1.0 - haloFrac) * 0.20),
        );
        canvas.drawCircle(
          sunCenter,
          sunR,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFFE08A).withValues(alpha: 0.84),
                const Color(0xFFFF6B57).withValues(alpha: 0.50),
              ],
            ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR)),
        );
        // Drifting twilight haze ribbon behind ridges
        _paintSoftOrb(
          canvas,
          Offset(w * (0.25 + 0.50 * (0.5 + 0.5 * math.sin(tau))), h * 0.62),
          minDim * 0.55,
          const Color(0xFFFF7A59),
          0.18,
        );
        // 3 layered smooth sunset mountain/dune ridges
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.72,
          peaks: const [0.04, 0.14, 0.08, 0.18, 0.11, 0.06],
          topColor: const Color(0xFF8C3550).withValues(alpha: 0.42),
          bottomColor: const Color(0xFF3D1A2B).withValues(alpha: 0.65),
        );
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.84,
          peaks: const [0.10, 0.05, 0.13, 0.07, 0.14],
          topColor: const Color(0xFF521E36).withValues(alpha: 0.65),
          bottomColor: const Color(0xFF220E1D).withValues(alpha: 0.88),
        );
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.94,
          peaks: const [0.03, 0.09, 0.04, 0.08],
          topColor: const Color(0xFF2B1021).withValues(alpha: 0.85),
          bottomColor: const Color(0xFF170812).withValues(alpha: 0.95),
        );
        // Warm floating golden dusk motes
        final duskRng = math.Random(505);
        final moteCount = compactCard ? 7 : 18;
        for (int i = 0; i < moteCount; i++) {
          final mx = duskRng.nextDouble() * w;
          final baseP = duskRng.nextDouble();
          final p = (baseP - phase * ((i % 2) + 1)) % 1.0;
          final np = p < 0 ? p + 1.0 : p;
          final fade = math.sin(np * math.pi).clamp(0.0, 1.0);
          _paintLuminousSpark(
            canvas,
            Offset(mx + math.sin(tau * 2.0 + i) * 12.0 * sc, h * (0.15 + np * 0.78)),
            (0.9 + duskRng.nextDouble() * 1.4) * sc,
            const Color(0xFFFFD479),
            0.45 * fade,
          );
        }

      case BackdropPattern.auroraRibbons:
        // KUZEY IŞIKLARI: Genuinely rippling, billowing emerald-cyan-violet aurora curtains + twinkling arctic stars!
        final stepX = compactCard ? 14.0 : 18.0;
        for (int i = 0; i < 4; i++) {
          final baseY = h * (0.16 + i * 0.12);
          final dir = i.isEven ? 1.0 : -1.0;
          final p = Path();
          for (double x = -20; x <= w + 20; x += stepX) {
            final y = baseY +
                math.sin((x / w) * math.pi * 2.0 + i * 1.2 + tau * dir) *
                    (36 * sc) +
                math.cos((x / w) * math.pi * 1.0 - tau * dir) * (16 * sc);
            if (x == -20) {
              p.moveTo(x, y);
            } else {
              p.lineTo(x, y);
            }
          }
          final pulse = 0.80 + 0.25 * math.sin(tau * 2.0 + i * 1.4);
          canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (36.0 - i * 4.5) * sc
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 18 * sc)
              ..shader = LinearGradient(
                colors: [
                  const Color(0xFF00F5A0).withValues(alpha: 0.25 * pulse),
                  const Color(0xFF00D9F5).withValues(alpha: 0.28 * pulse),
                  const Color(0xFF9354F5).withValues(alpha: 0.23 * pulse),
                ],
              ).createShader(Rect.fromLTWH(0, baseY - 55, w, 110)),
          );
        }
        // Twinkling arctic stars
        final rng = math.Random(77);
        final starCount = compactCard ? 16 : 55;
        for (int s = 0; s < starCount; s++) {
          final sx = rng.nextDouble() * w;
          final sy = rng.nextDouble() * h * 0.62;
          final sr = (0.7 + rng.nextDouble() * 1.1) * sc;
          final twinkle =
              0.35 + 0.65 * (0.5 + 0.5 * math.sin(tau * 3.0 + s * 1.7));
          canvas.drawCircle(
            Offset(sx, sy),
            sr,
            Paint()..color = Colors.white.withValues(alpha: 0.65 * twinkle),
          );
        }
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.86,
          peaks: const [0.06, 0.16, 0.08, 0.20, 0.09, 0.13],
          topColor: const Color(0xFF132F47).withValues(alpha: 0.72),
          bottomColor: const Color(0xFF081424).withValues(alpha: 0.92),
        );

      case BackdropPattern.neonCircuit:
        // SİBER DEVRE: Infinite scrolling synthwave perspective grid + gliding neon data pulses!
        final horizonY = h * (compactCard ? 0.58 : 0.64);
        _paintSoftOrb(
          canvas,
          Offset(w * 0.5, horizonY),
          minDim * (0.55 + 0.06 * math.sin(tau * 2.0)),
          theme.accent,
          0.24 + 0.05 * math.sin(tau * 2.0),
        );
        // Smooth infinite forward-scrolling horizontal grid lines!
        final gridPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.05 * sc;
        const hLines = 8;
        final scrollOffset = (phase * 4.0) % 1.0;
        for (int i = 0; i < hLines; i++) {
          final u = (i + scrollOffset) / hLines; // 0.0 (horizon) -> 1.0 (bottom)
          final frac = math.pow(u, 1.85).toDouble();
          final y = horizonY + (h - horizonY) * frac;
          final fadeIn = (u * 4.0).clamp(0.0, 1.0);
          gridPaint.color =
              theme.accent.withValues(alpha: (0.04 + frac * 0.24) * fadeIn);
          canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
        }
        final vp = Offset(w * 0.5, horizonY - h * 0.10);
        for (int i = -6; i <= 6; i++) {
          final bx = w * 0.5 + i * (w * 0.18);
          final topX = vp.dx + (bx - vp.dx) * 0.22;
          canvas.drawLine(
            Offset(topX, horizonY),
            Offset(bx, h),
            Paint()
              ..strokeWidth = 1.0 * sc
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.accent.withValues(alpha: 0.03),
                  theme.accent.withValues(alpha: 0.24),
                ],
              ).createShader(Rect.fromLTRB(0, horizonY, w, h)),
          );
          // Neon light pulses zipping down perspective lanes
          if (i == -2 || i == 0 || i == 2) {
            final pu = (phase * 3.0 + (i + 2) * 0.27) % 1.0;
            final pFrac = math.pow(pu, 1.85).toDouble();
            final px = topX + (bx - topX) * pFrac;
            final py = horizonY + (h - horizonY) * pFrac;
            _paintLuminousSpark(
              canvas,
              Offset(px, py),
              (1.4 + pFrac * 1.6) * sc,
              i == 0 ? const Color(0xFFC165FF) : theme.accent,
              0.85 * math.sin(pu * math.pi).clamp(0.0, 1.0),
            );
          }
        }
        // Pulsing neon horizon hairline
        canvas.drawLine(
          Offset(0, horizonY),
          Offset(w, horizonY),
          Paint()
            ..strokeWidth = (1.8 + 0.5 * math.sin(tau * 2.0)) * sc
            ..shader = LinearGradient(
              colors: [
                Colors.transparent,
                theme.accent.withValues(alpha: 0.62),
                const Color(0xFFC165FF).withValues(alpha: 0.62),
                Colors.transparent,
              ],
            ).createShader(Rect.fromLTWH(0, horizonY, w, 2)),
        );

      case BackdropPattern.starfield:
        // KOZMİK GALAKSİ: Drifting nebula clouds, gently floating ringed planet, twinkling starfield & shooting stars!
        _paintSoftOrb(
          canvas,
          Offset(w * (0.24 + 0.04 * math.sin(tau)), h * 0.30),
          minDim * (0.62 + 0.05 * math.cos(tau)),
          const Color(0xFF9354F5),
          0.26,
        );
        _paintSoftOrb(
          canvas,
          Offset(w * 0.78, h * (0.68 + 0.04 * math.sin(tau))),
          minDim * 0.58,
          const Color(0xFFFF4D8D),
          0.18,
        );
        _paintSoftOrb(
          canvas,
          Offset(w * 0.68, h * (0.25 - 0.03 * math.cos(tau))),
          minDim * 0.42,
          const Color(0xFF2B84FF),
          0.20,
        );

        // Gently floating crescent-lit planet
        final pCenter = Offset(
          w * 0.76,
          h * 0.32 + math.sin(tau) * (7.0 * sc),
        );
        final pR = minDim * (compactCard ? 0.22 : 0.125);
        canvas.drawCircle(
          pCenter,
          pR,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.45, -0.45),
              colors: [
                const Color(0xFFE3B8FF).withValues(alpha: 0.58),
                const Color(0xFF5D2E9E).withValues(alpha: 0.48),
                const Color(0xFF120824).withValues(alpha: 0.85),
              ],
            ).createShader(Rect.fromCircle(center: pCenter, radius: pR)),
        );
        // Subtle tilted Saturn ring with gently shimmering sweep
        canvas.save();
        canvas.translate(pCenter.dx, pCenter.dy);
        canvas.rotate(-0.30 + math.sin(tau) * 0.03);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: pR * 2.9, height: pR * 0.68),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2 * sc
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.06),
                const Color(0xFFE9CCFF)
                    .withValues(alpha: 0.36 + 0.14 * math.sin(tau * 2.0)),
                Colors.white.withValues(alpha: 0.06),
              ],
            ).createShader(Rect.fromCenter(
                center: Offset.zero, width: pR * 2.9, height: pR * 0.68)),
        );
        canvas.restore();

        // Twinkling cosmic starfield
        final rng = math.Random(2026);
        final starCount = compactCard ? 28 : 110;
        for (int i = 0; i < starCount; i++) {
          final sx = rng.nextDouble() * w;
          final sy = rng.nextDouble() * h;
          final sr = (0.55 + rng.nextDouble() * 1.4) * sc;
          final baseA = 0.20 + rng.nextDouble() * 0.52;
          final harmonic = (i % 3) + 2;
          final twinkle =
              0.38 + 0.62 * (0.5 + 0.5 * math.sin(tau * harmonic + i * 1.4));
          final a = baseA * twinkle;
          if (i % 14 == 0) {
            _paintLuminousSpark(
                canvas, Offset(sx, sy), sr * 1.2, const Color(0xFFE3B8FF), a);
          } else {
            canvas.drawCircle(
              Offset(sx, sy),
              sr,
              Paint()..color = Colors.white.withValues(alpha: a),
            );
          }
        }

        // Occasional silky shooting star streaking smoothly across upper sky
        for (int s = 0; s < (compactCard ? 1 : 2); s++) {
          final windowStart = s == 0 ? 0.12 : 0.62;
          final local = (phase - windowStart) / 0.12;
          if (local > 0.0 && local < 1.0) {
            final fade = math.sin(local * math.pi);
            final startX = w * (s == 0 ? 0.12 : 0.52);
            final startY = h * (s == 0 ? 0.10 : 0.18);
            final dx = w * 0.34;
            final dy = h * 0.16;
            final head = Offset(startX + dx * local, startY + dy * local);
            final tail = Offset(
              startX + dx * (local - 0.18).clamp(0.0, 1.0),
              startY + dy * (local - 0.18).clamp(0.0, 1.0),
            );
            canvas.drawLine(
              tail,
              head,
              Paint()
                ..strokeWidth = 2.0 * sc
                ..strokeCap = StrokeCap.round
                ..shader = LinearGradient(
                  colors: [
                    Colors.transparent,
                    const Color(0xFFE9CCFF).withValues(alpha: 0.78 * fade),
                  ],
                ).createShader(Rect.fromPoints(tail, head)),
            );
            _paintLuminousSpark(
                canvas, head, 1.6 * sc, const Color(0xFFE9CCFF), 0.85 * fade);
          }
        }

      case BackdropPattern.geometricDiamonds:
        // OBSİDYEN ALTIN: Moving brushed-gold champagne spotlight gliding over art-deco diamond lattice!
        final c = Offset(
          w * (0.50 + 0.24 * math.cos(tau)),
          h * (0.38 + 0.16 * math.sin(tau * 2.0)),
        );
        _paintSoftOrb(canvas, c, minDim * 0.74, const Color(0xFFFFB020), 0.22);
        final step = 44.0 * sc;
        final maxDist = math.max(w, h) * 0.68;
        for (double y = 0; y < h + step; y += step) {
          for (double x = 0; x < w + step; x += step) {
            final distRatio =
                ((Offset(x, y) - c).distance / maxDist).clamp(0.0, 1.0);
            final fade = (1.0 - distRatio * distRatio).clamp(0.0, 1.0);
            if (fade < 0.06) continue;
            final path = Path()
              ..moveTo(x, y - step * 0.45)
              ..lineTo(x + step * 0.45, y)
              ..lineTo(x, y + step * 0.45)
              ..lineTo(x - step * 0.45, y)
              ..close();
            if (fade > 0.68) {
              canvas.drawPath(
                path,
                Paint()
                  ..color = const Color(0xFFFFCF6E)
                      .withValues(alpha: (fade - 0.68) * 0.25),
              );
            }
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = (0.95 + fade * 0.45) * sc
                ..color = const Color(0xFFFFCF6E).withValues(alpha: 0.28 * fade),
            );
          }
        }

      case BackdropPattern.volcanicEmbers:
        // VOLKANİK LAV: Glowing molten magma waves at base + rising volcanic fire embers!
        _paintSoftOrb(
          canvas,
          Offset(w * 0.50, h * 0.96),
          minDim * (0.85 + 0.08 * math.sin(tau * 2.0)),
          const Color(0xFFFF4D1A),
          0.36,
        );
        // 3 rolling molten lava heat waves at bottom
        for (int i = 0; i < 3; i++) {
          final baseY = h * (0.76 + i * 0.08);
          final dir = i.isEven ? 1.0 : -1.0;
          final p = Path()..moveTo(0, h);
          for (double x = 0; x <= w + 12; x += 12) {
            final y = baseY +
                math.sin((x / w) * math.pi * 2.0 + i * 1.5 + tau * dir) *
                    (14.0 * sc);
            p.lineTo(x, y);
          }
          p.lineTo(w, h);
          p.close();
          canvas.drawPath(
            p,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  (i == 0
                          ? const Color(0xFFFF6A1A)
                          : (i == 1
                              ? const Color(0xFFD92B04)
                              : const Color(0xFF6B0F08)))
                      .withValues(alpha: 0.28 + i * 0.14),
                  theme.bgBottom.withValues(alpha: 0.85),
                ],
              ).createShader(Rect.fromLTRB(0, baseY - 20, w, h)),
          );
        }
        // Rising hot amber/gold volcanic embers
        final emberRng = math.Random(666);
        final emberCount = compactCard ? 12 : 34;
        for (int i = 0; i < emberCount; i++) {
          final bx = emberRng.nextDouble() * w;
          final baseP = emberRng.nextDouble();
          final speedInt = (i % 2) + 1;
          final rawP = (baseP - phase * speedInt) % 1.0;
          final np = rawP < 0 ? rawP + 1.0 : rawP;
          final px = bx + math.sin(tau * 2.0 + i * 1.6) * (16.0 * sc);
          final py = h * (0.06 + np * 0.92);
          final edgeFade = math.sin(np * math.pi).clamp(0.0, 1.0);
          final flicker = 0.72 + 0.28 * math.sin(tau * 4.0 + i * 2.3);
          _paintLuminousSpark(
            canvas,
            Offset(px, py),
            (1.0 + emberRng.nextDouble() * 1.8) * sc,
            i % 3 == 0 ? const Color(0xFFFFE066) : const Color(0xFFFF5A26),
            0.78 * edgeFade * flicker,
          );
        }

      case BackdropPattern.glacierCrystals:
        // BUZUL KRİSTAL: Layered crystalline ice ridges, floating glass facets & soft drifting snowfall!
        _paintSoftOrb(
          canvas,
          Offset(w * 0.50, h * 0.22),
          minDim * (0.68 + 0.05 * math.sin(tau)),
          const Color(0xFF7BE8FF),
          0.22,
        );
        // Floating translucent diamond ice facets
        for (int i = 0; i < (compactCard ? 4 : 7); i++) {
          final cx = w * (0.12 + (i * 0.14) % 0.82);
          final cy = h * (0.20 + (i % 3) * 0.24) +
              math.sin(tau + i * 1.3) * 12.0 * sc;
          final r = (24.0 + (i % 3) * 16.0) * sc;
          final facet = Path()
            ..moveTo(cx, cy - r)
            ..lineTo(cx + r * 0.68, cy)
            ..lineTo(cx, cy + r)
            ..lineTo(cx - r * 0.68, cy)
            ..close();
          canvas.drawPath(
            facet,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFC8F7FF).withValues(alpha: 0.16),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
          );
        }
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.84,
          peaks: const [0.05, 0.16, 0.08, 0.21, 0.10, 0.14],
          topColor: const Color(0xFF3DA6D9).withValues(alpha: 0.34),
          bottomColor: const Color(0xFF0A243D).withValues(alpha: 0.78),
        );
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.93,
          peaks: const [0.10, 0.04, 0.13, 0.06, 0.11],
          topColor: const Color(0xFF8BE8FF).withValues(alpha: 0.22),
          bottomColor: const Color(0xFF07192B).withValues(alpha: 0.92),
        );
        // Drifting soft snow bokeh
        final snowRng = math.Random(1225);
        final flakeCount = compactCard ? 14 : 38;
        for (int i = 0; i < flakeCount; i++) {
          final bx = snowRng.nextDouble() * w;
          final baseP = snowRng.nextDouble();
          final np = (baseP + phase * ((i % 2) + 1)) % 1.0;
          final sx = (bx + math.sin(tau * 2.0 + i * 1.1) * 18.0 * sc) % w;
          final sy = np * h;
          final fade = math.sin(np * math.pi).clamp(0.0, 1.0);
          _paintSoftOrb(
            canvas,
            Offset(sx, sy),
            (2.5 + snowRng.nextDouble() * 5.0) * sc,
            const Color(0xFFE0FAFF),
            0.42 * fade,
          );
        }

      case BackdropPattern.royalSilk:
        // KRALİYET MORU: Flowing violet & champagne-gold silk light ribbons + golden crown dust!
        final stepX = compactCard ? 14.0 : 18.0;
        for (int i = 0; i < 3; i++) {
          final baseY = h * (0.28 + i * 0.22);
          final dir = i.isEven ? 1.0 : -1.0;
          final p = Path();
          for (double x = -20; x <= w + 20; x += stepX) {
            final y = baseY +
                math.sin((x / w) * math.pi * 1.8 + i * 1.5 + tau * dir) *
                    (32.0 * sc);
            if (x == -20) {
              p.moveTo(x, y);
            } else {
              p.lineTo(x, y);
            }
          }
          canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (28.0 - i * 4.0) * sc
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 16 * sc)
              ..shader = LinearGradient(
                colors: [
                  const Color(0xFFB366FF).withValues(alpha: 0.22),
                  const Color(0xFFFFD57A).withValues(alpha: 0.24),
                  const Color(0xFF913BF5).withValues(alpha: 0.20),
                ],
              ).createShader(Rect.fromLTWH(0, baseY - 40, w, 80)),
          );
        }
        // Floating champagne-gold royal sparkles
        final royalRng = math.Random(777);
        final sparkCount = compactCard ? 12 : 30;
        for (int i = 0; i < sparkCount; i++) {
          final sx = royalRng.nextDouble() * w;
          final sy = royalRng.nextDouble() * h;
          final twinkle =
              0.30 + 0.70 * (0.5 + 0.5 * math.sin(tau * 3.0 + i * 1.9));
          _paintLuminousSpark(
            canvas,
            Offset(sx + math.sin(tau + i) * 6.0 * sc, sy),
            (0.9 + royalRng.nextDouble() * 1.5) * sc,
            i.isEven ? const Color(0xFFFFD87D) : const Color(0xFFE0A8FF),
            0.55 * twinkle,
          );
        }

      case BackdropPattern.supernovaBurst:
        // SÜPERNOVA (MİTİK): Prismatic multi-spectrum rotating light beams + orbiting luminous star rings!
        final c = Offset(w * 0.50, h * (compactCard ? 0.45 : 0.36));
        _paintSoftOrb(
          canvas,
          c,
          minDim * (0.65 + 0.08 * math.sin(tau * 2.0)),
          const Color(0xFFFF4D9E),
          0.26,
        );
        _paintSoftOrb(
          canvas,
          c,
          minDim * 0.40,
          const Color(0xFF00E5FF),
          0.22,
        );
        // Rotating prismatic conic rays
        final rayColors = [
          const Color(0xFFFF4D9E),
          const Color(0xFF00E5FF),
          const Color(0xFFFFCF6E),
          const Color(0xFFB366FF),
          const Color(0xFF10C98F),
          const Color(0xFF2B84FF),
        ];
        final rayLen = math.max(w, h) * 0.85;
        for (int i = 0; i < rayColors.length; i++) {
          final a0 = (i / rayColors.length) * math.pi * 2.0 + tau;
          final a1 = a0 + 0.24;
          final ray = Path()
            ..moveTo(c.dx, c.dy)
            ..lineTo(c.dx + math.cos(a0) * rayLen, c.dy + math.sin(a0) * rayLen)
            ..lineTo(c.dx + math.cos(a1) * rayLen, c.dy + math.sin(a1) * rayLen)
            ..close();
          canvas.drawPath(
            ray,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  rayColors[i].withValues(alpha: 0.16),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: c, radius: rayLen)),
          );
        }
        // Orbiting glowing stardust particles
        final orbCount = compactCard ? 14 : 36;
        for (int i = 0; i < orbCount; i++) {
          final ringR = minDim * (0.14 + (i % 5) * 0.11);
          final dir = i.isEven ? 1.0 : -1.0;
          final ang = (i * 0.9) + tau * dir;
          final ox = c.dx + math.cos(ang) * ringR;
          final oy = c.dy + math.sin(ang) * ringR * 0.62;
          _paintLuminousSpark(
            canvas,
            Offset(ox, oy),
            (0.9 + (i % 3) * 0.55) * sc,
            rayColors[i % rayColors.length],
            0.65,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPatternPainter oldDelegate) =>
      oldDelegate.theme.id != theme.id ||
      oldDelegate.compactCard != compactCard ||
      oldDelegate.phase != phase;
}

/// Atmospheric, subtle, AAA studio-grade chapter world renderer matched to all 60 chapter names.
/// Uses ONLY soft volumetric glows, smooth glass planes, translucent silhouettes, and fine bokeh
/// (never harsh clipart or distracting lines behind the puzzle board!).
class ChapterMotifPainter extends CustomPainter {
  final CampaignChapter chapter;
  final bool isDark;
  final double intensity;
  final double phase; // 0.0 -> 1.0 seamless loop

  const ChapterMotifPainter({
    required this.chapter,
    required this.isDark,
    this.intensity = 1.0,
    this.phase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final spec = kPrismColorSpecs[chapter.accentColor]!;
    final accent = spec.main;
    final light = spec.light;
    final k = intensity.clamp(0.0, 1.0);
    final w = size.width;
    final h = size.height;
    final minDim = math.min(w, h);
    final isCompact = h < 150;
    final sc = isCompact ? 0.60 : 1.0;
    final tau = phase * math.pi * 2.0;

    // Soft chapter-tinted breathing atmospheric wash
    _paintSoftOrb(
      canvas,
      Offset(w * (0.80 + 0.04 * math.sin(tau)), h * 0.18),
      minDim * (0.78 + 0.05 * math.cos(tau)),
      accent,
      (isDark ? 0.18 : 0.12) * k,
    );

    final rng = math.Random(chapter.index * 97 + 13);

    switch (chapter.motif) {
      case ChapterMotif.sparks:
        // KIVILCIM / ALEV / LAV: Breathing bottom ember glow + gently rising bokeh firefly sparks!
        _paintSoftOrb(
          canvas,
          Offset(w * 0.50, h * 0.98),
          minDim * (0.85 + 0.07 * math.sin(tau * 2.0)),
          const Color(0xFFFF7A2F),
          (isDark ? 0.26 : 0.14) * k,
        );
        final count = isCompact ? 12 : 26;
        for (int i = 0; i < count; i++) {
          final bx = rng.nextDouble() * w;
          final baseP = rng.nextDouble();
          final speedInt = (i % 2) + 1;
          final p = (baseP - phase * speedInt) % 1.0;
          final np = p < 0 ? p + 1.0 : p;
          final x = bx + math.sin(tau * 2.0 + i * 1.4) * (14.0 * sc);
          final y = h * (0.10 + np * 0.88);
          final edgeFade = math.sin(np * math.pi).clamp(0.0, 1.0);
          final flicker =
              0.72 + 0.28 * math.sin(tau * 3.0 + i * 2.1);
          final coreR = (1.1 + rng.nextDouble() * 2.2) * sc;
          final col = i % 3 == 0 ? const Color(0xFFFFE184) : accent;
          _paintLuminousSpark(
            canvas,
            Offset(x, y),
            coreR,
            col,
            (0.45 + np * 0.35) * edgeFade * flicker * k,
          );
        }

      case ChapterMotif.prismPortal:
        // PRİZMA GEÇİDİ / KUANTUM KAPI: Gently swaying volumetric diagonal light shafts + breathing portal halos!
        final beamColors = [
          kPrismColorSpecs[PrismColor.azure]!.main,
          kPrismColorSpecs[PrismColor.violet]!.main,
          kPrismColorSpecs[PrismColor.teal]!.main,
        ];
        for (int i = 0; i < beamColors.length; i++) {
          final sway = math.sin(tau + i * 1.8) * (w * 0.045);
          final bx = w * (0.15 + i * 0.32) + sway;
          final beamPath = Path()
            ..moveTo(bx, 0)
            ..lineTo(bx + w * 0.18, 0)
            ..lineTo(bx - w * 0.14, h)
            ..lineTo(bx - w * 0.34, h)
            ..close();
          final pulse = 0.80 + 0.28 * math.sin(tau * 2.0 + i);
          canvas.drawPath(
            beamPath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  beamColors[i].withValues(alpha: 0.12 * pulse * k),
                  beamColors[i].withValues(alpha: 0.02 * k),
                ],
              ).createShader(Offset.zero & size),
          );
        }
        final pc = Offset(w * 0.82, h * (0.48 + 0.03 * math.sin(tau)));
        for (int i = 1; i <= 3; i++) {
          final rPulse = (36.0 + i * 38.0 + math.sin(tau * 2.0 + i) * 6.0) * sc;
          _paintSoftOrb(canvas, pc, rPulse, light, (0.10 - i * 0.02) * k);
        }

      case ChapterMotif.glacierFrost:
        // BUZUL VADİSİ / DERİN DON: Layered glacier silhouettes + gently drifting snowfall bokeh!
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.86,
          peaks: const [0.04, 0.15, 0.07, 0.18, 0.09, 0.05],
          topColor: light.withValues(alpha: 0.16 * k),
          bottomColor: accent.withValues(alpha: 0.04 * k),
        );
        _paintSoftMountainRidge(
          canvas,
          size,
          baseHeightFrac: 0.94,
          peaks: const [0.09, 0.04, 0.12, 0.06, 0.11],
          topColor: Colors.white.withValues(alpha: 0.11 * k),
          bottomColor: Colors.transparent,
        );
        final flakes = isCompact ? 10 : 24;
        for (int i = 0; i < flakes; i++) {
          final bx = rng.nextDouble() * w;
          final baseP = rng.nextDouble();
          final speedInt = (i % 2) + 1;
          final np = (baseP + phase * speedInt) % 1.0;
          final fx = (bx + math.sin(tau * 2.0 + i * 1.2) * 16.0 * sc) % w;
          final fy = np * h * 0.90;
          final fade = math.sin(np * math.pi).clamp(0.0, 1.0);
          _paintSoftOrb(
            canvas,
            Offset(fx, fy),
            (3.0 + rng.nextDouble() * 6.5) * sc,
            const Color(0xFFC8F6FF),
            (0.26 + rng.nextDouble() * 0.22) * fade * k,
          );
        }

      case ChapterMotif.twinShells:
        // ÇİFT KABUK / KATMAN USTASI: Gently expanding translucent glass ripples!
        final c1 = Offset(w * 0.84, h * 0.26);
        final c2 = Offset(w * 0.14, h * 0.78);
        for (final c in isCompact ? [c1] : [c1, c2]) {
          for (int i = 0; i < 3; i++) {
            final p = (phase * 2.0 + i / 3.0) % 1.0;
            final rad = (24.0 + p * 125.0) * sc;
            final alpha = math.sin(p * math.pi).clamp(0.0, 1.0) * 0.13 * k;
            canvas.drawCircle(
              c,
              rad,
              Paint()
                ..shader = RadialGradient(
                  colors: [
                    Colors.transparent,
                    accent.withValues(alpha: alpha),
                    Colors.transparent,
                  ],
                  stops: const [0.75, 0.92, 1.0],
                ).createShader(Rect.fromCircle(center: c, radius: rad)),
            );
          }
        }

      case ChapterMotif.lockedSpire:
        // KİLİTLİ KULE / HİSAR: Architectural skyline silhouettes with softly breathing mist!
        final count = isCompact ? 5 : 7;
        for (int i = 0; i < count; i++) {
          final px = w * (0.06 + i * (0.88 / count));
          final pw = (w / count) * 0.62;
          final ph = h * (0.14 + (i % 3) * 0.09);
          final shimmer = 0.82 + 0.22 * math.sin(tau + i * 0.9);
          final rect = Rect.fromLTWH(px, h - ph, pw, ph);
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: Radius.circular(10 * sc),
              topRight: Radius.circular(10 * sc),
            ),
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.14 * shimmer * k),
                  Colors.transparent,
                ],
              ).createShader(rect),
          );
        }

      case ChapterMotif.clockworkGears:
        // DÖNEN ÇARK / KEHRİBAR SAAT: Smoothly rotating counter-spinning kinetic orbital arcs!
        final c = Offset(w * 0.82, h * 0.45);
        for (int i = 0; i < 4; i++) {
          final r = (34.0 + i * 32.0) * sc;
          final dir = i.isEven ? 1.0 : -1.0;
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: r),
            i * 0.9 + tau * dir,
            math.pi * 1.1,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (3.0 - i * 0.4) * sc
              ..strokeCap = StrokeCap.round
              ..color = light.withValues(alpha: (0.20 - i * 0.035) * k),
          );
        }

      case ChapterMotif.crystalMaze:
        // KRİSTAL LABİRENT / ARENA: Gently floating & shimmering translucent crystal facets!
        for (int i = 0; i < (isCompact ? 3 : 5); i++) {
          final cx = w * (0.15 + i * 0.20);
          final cy = h * (0.25 + (i % 2) * 0.45) +
              math.sin(tau + i * 1.4) * 10.0 * sc;
          final rad = (44.0 + (i % 3) * 24.0) * sc;
          final shimmer = 0.72 + 0.35 * math.sin(tau * 2.0 + i * 1.1);
          final poly = Path()
            ..moveTo(cx, cy - rad)
            ..lineTo(cx + rad * 0.72, cy)
            ..lineTo(cx, cy + rad)
            ..lineTo(cx - rad * 0.72, cy)
            ..close();
          canvas.drawPath(
            poly,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  light.withValues(alpha: 0.11 * shimmer * k),
                  Colors.transparent,
                ],
              ).createShader(
                  Rect.fromCircle(center: Offset(cx, cy), radius: rad)),
          );
        }

      case ChapterMotif.shadowVortex:
        // GÖLGE ODASI / MOR GİRDAP: Smoothly swirling velvet vortex arcs!
        final c = Offset(w * 0.50, h * 0.50);
        _paintSoftOrb(
          canvas,
          c,
          minDim * (0.60 + 0.05 * math.sin(tau)),
          accent,
          0.16 * k,
        );
        for (int i = 0; i < 3; i++) {
          final r = minDim * (0.24 + i * 0.15);
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: r),
            i * 1.3 + tau * (i.isEven ? 1.0 : -1.0),
            math.pi * 0.9,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.0 * sc
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * sc)
              ..color = light.withValues(alpha: (0.18 - i * 0.04) * k),
          );
        }

      case ChapterMotif.oceanCurrent:
        // DERİN AKINTI: Smoothly flowing bioluminescent wave ribbons!
        for (int i = 0; i < 3; i++) {
          final baseY = h * (0.68 + i * 0.12);
          final dir = i.isEven ? 1.0 : -1.0;
          final p = Path()..moveTo(0, h);
          for (double x = 0; x <= w + 12; x += 12) {
            p.lineTo(
              x,
              baseY +
                  math.sin((x / w) * math.pi * 2.0 + i * 1.4 + tau * dir) *
                      (18 * sc),
            );
          }
          p.lineTo(w, h);
          p.close();
          canvas.drawPath(
            p,
            Paint()..color = accent.withValues(alpha: (0.09 + i * 0.03) * k),
          );
        }

      case ChapterMotif.cosmicStars:
        // KOZMİK KALE / DERİN UZAY: Soft nebula mist + gently twinkling pinpoint starlight!
        _paintSoftOrb(
          canvas,
          Offset(w * (0.22 + 0.04 * math.sin(tau)), h * 0.72),
          minDim * 0.55,
          light,
          0.14 * k,
        );
        final count = isCompact ? 14 : 38;
        for (int i = 0; i < count; i++) {
          final pos = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
          final r = (0.7 + rng.nextDouble() * 1.3) * sc;
          final twinkle =
              0.40 + 0.60 * (0.5 + 0.5 * math.sin(tau * 3.0 + i * 1.7));
          if (i % 7 == 0) {
            _paintLuminousSpark(canvas, pos, r, light, 0.48 * twinkle * k);
          } else {
            canvas.drawCircle(
              pos,
              r,
              Paint()
                ..color = Colors.white
                    .withValues(alpha: (0.22 + rng.nextDouble() * 0.30) * twinkle * k),
            );
          }
        }

      case ChapterMotif.crownApex:
        // BÜYÜK ÜSTAT / EFSANE ZİRVE: Gently swaying radiant golden spotlight rays!
        final c = Offset(w * 0.50, 0);
        _paintSoftOrb(
          canvas,
          c,
          minDim * (0.75 + 0.06 * math.sin(tau)),
          const Color(0xFFFFCF6E),
          0.18 * k,
        );
        for (int i = -2; i <= 2; i++) {
          final spread = w * 0.14;
          final sway = math.sin(tau + i * 0.7) * 26.0 * sc;
          final ray = Path()
            ..moveTo(c.dx + i * 18 * sc, 0)
            ..lineTo(c.dx + i * 18 * sc + 32 * sc, 0)
            ..lineTo(c.dx + i * spread + 90 * sc + sway, h)
            ..lineTo(c.dx + i * spread - 30 * sc + sway, h)
            ..close();
          canvas.drawPath(
            ray,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  light.withValues(alpha: (0.08 + 0.03 * math.sin(tau * 2.0 + i)) * k),
                  Colors.transparent,
                ],
              ).createShader(Offset.zero & size),
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant ChapterMotifPainter oldDelegate) =>
      oldDelegate.chapter.index != chapter.index ||
      oldDelegate.isDark != isDark ||
      oldDelegate.intensity != intensity ||
      oldDelegate.phase != phase;
}
