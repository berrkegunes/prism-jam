import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/player_avatars.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import '../engine/level_generator.dart';
import '../engine/models.dart';
import '../levels/chapters.dart';
import 'tactile_widgets.dart';

/// Full-screen chapter-themed S-curve saga map transition played between levels!
/// Mirrors the winding progression road aesthetic: shows the chapter's signature
/// atmosphere (e.g., rising fiery sparks & ember lanterns for "Kıvılcım"),
/// hard/boss emblems on upcoming nodes, and a juicy hopping player token with
/// particle bursts from [completedLevel] -> [nextLevel].
class LevelJourneyTransitionScreen extends StatefulWidget {
  final int completedLevel;
  final int nextLevel;

  const LevelJourneyTransitionScreen({
    super.key,
    required this.completedLevel,
    required this.nextLevel,
  });

  @override
  State<LevelJourneyTransitionScreen> createState() =>
      _LevelJourneyTransitionScreenState();
}

class _JourneySpark {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double life;
  Color color;
  int kind; // 0=glow spark, 1=diamond prism, 2=soft snowflake/orb

  _JourneySpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.life,
    required this.color,
    required this.kind,
  });
}

class _LevelJourneyTransitionScreenState
    extends State<LevelJourneyTransitionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final List<_JourneySpark> _sparks = [];
  final math.Random _rng = math.Random();
  bool _landedTriggered = false;
  bool _closed = false;
  double _lastT = 0.0;

  late final CampaignChapter _chapter;
  late final bool _isNewChapter;

  @override
  void initState() {
    super.initState();
    _chapter = chapterForLevel(widget.nextLevel);
    _isNewChapter =
        chapterForLevel(widget.completedLevel).index != _chapter.index;

    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _isNewChapter ? 2350 : 1950),
    )
      ..addListener(_onTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _finish();
        }
      });

    _ctrl.forward();
  }

  void _onTick() {
    final t = _ctrl.value;
    final dt = ((t - _lastT) * (_isNewChapter ? 2.35 : 1.95)).clamp(0.0, 0.05);
    _lastT = t;

    final spec = kPrismColorSpecs[_chapter.accentColor]!;
    final kind = switch (_chapter.motif) {
      ChapterMotif.prismPortal || ChapterMotif.crystalMaze => 1,
      ChapterMotif.glacierFrost || ChapterMotif.oceanCurrent => 2,
      _ => 0,
    };

    // Emit trail sparks while hopping (t: 0.18 -> 0.66)
    if (t >= 0.18 && t <= 0.66 && _rng.nextDouble() < 0.72) {
      final hopP = ((t - 0.18) / 0.48).clamp(0.0, 1.0);
      final tokenNorm = _tokenNormalizedPos(t, hopP);
      _sparks.add(_JourneySpark(
        x: tokenNorm.dx + (_rng.nextDouble() - 0.5) * 0.03,
        y: tokenNorm.dy + (_rng.nextDouble() - 0.5) * 0.02,
        vx: (_rng.nextDouble() - 0.5) * 0.18,
        vy: -0.08 - _rng.nextDouble() * 0.16,
        size: 3.5 + _rng.nextDouble() * 5.0,
        life: 0.65 + _rng.nextDouble() * 0.35,
        color: _rng.nextBool() ? spec.light : const Color(0xFFFFE082),
        kind: kind,
      ));
    }

    // Trigger landing burst & chime at t == 0.66
    if (!_landedTriggered && t >= 0.66) {
      _landedTriggered = true;
      SoundService.instance.playSnap();
      final landNorm = _tokenNormalizedPos(0.66, 1.0);
      for (int i = 0; i < 28; i++) {
        final ang = (i / 28.0) * math.pi * 2.0 + _rng.nextDouble() * 0.25;
        final spd = 0.14 + _rng.nextDouble() * 0.34;
        _sparks.add(_JourneySpark(
          x: landNorm.dx,
          y: landNorm.dy,
          vx: math.cos(ang) * spd,
          vy: math.sin(ang) * spd * 0.65 - 0.05,
          size: 4.0 + _rng.nextDouble() * 6.5,
          life: 0.75 + _rng.nextDouble() * 0.35,
          color: i % 3 == 0
              ? Colors.white
              : (i % 3 == 1 ? spec.light : const Color(0xFFFFC94D)),
          kind: kind,
        ));
      }
    }

    // Ambient chapter-themed floating sparks (extra lush for Kıvılcım!)
    final ambientChance = _chapter.motif == ChapterMotif.sparks ? 0.55 : 0.30;
    if (_rng.nextDouble() < ambientChance) {
      final rises = _chapter.motif != ChapterMotif.glacierFrost;
      _sparks.add(_JourneySpark(
        x: 0.08 + _rng.nextDouble() * 0.84,
        y: rises ? 0.96 : 0.08,
        vx: (_rng.nextDouble() - 0.5) * 0.06,
        vy: rises
            ? (-0.18 - _rng.nextDouble() * 0.18)
            : (0.12 + _rng.nextDouble() * 0.12),
        size: 2.8 + _rng.nextDouble() * 4.5,
        life: 0.9 + _rng.nextDouble() * 0.4,
        color: _rng.nextInt(3) == 0 ? const Color(0xFFFFE082) : spec.light,
        kind: kind,
      ));
    }

    for (final s in _sparks) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt * 1.15;
    }
    _sparks.removeWhere((s) => s.life <= 0);
  }

  /// Normalized (0..1, 0..1) position along the perspective S-curve for step [slot]
  /// where slot 0 = bottom foreground, slot 5 = upper horizon.
  static Offset _roadPointForSlot(double slot) {
    // Perspective depth: steps compress gently toward horizon
    final norm = (slot / 5.2).clamp(-0.3, 1.15);
    final perspY = 0.80 - norm * 0.56 + math.pow(norm.clamp(0.0, 1.0), 1.65) * 0.05;
    final swayAmp = 0.19 * (1.0 - norm * 0.42);
    final x = 0.50 + math.sin(slot * 1.18 + 0.35) * swayAmp;
    return Offset(x, perspY);
  }

  Offset _tokenNormalizedPos(double t, double hopP) {
    final camScroll = Curves.easeInOutCubic.transform(
      ((t - 0.12) / 0.56).clamp(0.0, 1.0),
    );
    final fromSlot = 1.0 - camScroll;
    final toSlot = 2.0 - camScroll;
    final p0 = _roadPointForSlot(fromSlot);
    final p1 = _roadPointForSlot(toSlot);
    final easedHop = Curves.easeInOutQuad.transform(hopP);
    final x = p0.dx + (p1.dx - p0.dx) * easedHop;
    final y = p0.dy + (p1.dy - p0.dy) * easedHop - math.sin(hopP * math.pi) * 0.075;
    return Offset(x, y);
  }

  void _finish() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final spec = kPrismColorSpecs[_chapter.accentColor]!;
    final nextDiff = LevelRepository.difficultyForLevel(widget.nextLevel);

    return Scaffold(
      backgroundColor: theme.bgBottom,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: PrismBackdrop(
          theme: theme,
          chapter: _chapter,
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = _ctrl.value;
                final camScroll = Curves.easeInOutCubic.transform(
                  ((t - 0.12) / 0.56).clamp(0.0, 1.0),
                );
                final hopP = ((t - 0.18) / 0.48).clamp(0.0, 1.0);
                final landPop = t >= 0.66
                    ? Curves.elasticOut
                        .transform(((t - 0.66) / 0.28).clamp(0.0, 1.0))
                    : 0.0;

                return Stack(
                  children: [
                    // Full-screen perspective S-curve chapter journey canvas!
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _ChapterJourneyPainter(
                          chapter: _chapter,
                          theme: theme,
                          completedLevel: widget.completedLevel,
                          nextLevel: widget.nextLevel,
                          camScroll: camScroll,
                          hopP: hopP,
                          landPop: landPop,
                          animT: t,
                          sparks: _sparks,
                        ),
                      ),
                    ),

                    // Top Chapter Banner Pill
                    Positioned(
                      top: 18,
                      left: 20,
                      right: 20,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: theme.surfaceCard.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: spec.main.withValues(alpha: 0.70),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: spec.main.withValues(alpha: 0.28),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isNewChapter)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    s.isTr
                                        ? '✨ YENİ BÖLÜM AÇILDI!'
                                        : '✨ NEW CHAPTER UNLOCKED!',
                                    style: TextStyle(
                                      color: const Color(0xFFFFCF6E),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                              Text(
                                '${s.isTr ? "Bölüm" : "Chapter"} ${_chapter.index + 1} · ${_chapter.title(store.locale)}',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${s.isTr ? "Seviye" : "Level"} ${widget.nextLevel}',
                                    style: TextStyle(
                                      color: spec.light,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  if (nextDiff != LevelDifficulty.normal) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (nextDiff == LevelDifficulty.boss
                                                ? const Color(0xFFFF4D6D)
                                                : const Color(0xFFFF9F1C))
                                            .withValues(alpha: 0.22),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: nextDiff == LevelDifficulty.boss
                                              ? const Color(0xFFFF4D6D)
                                              : const Color(0xFFFF9F1C),
                                        ),
                                      ),
                                      child: Text(
                                        nextDiff == LevelDifficulty.boss
                                            ? (s.isTr ? '👑 USTA' : '👑 BOSS')
                                            : (s.isTr ? '🔥 ZOR' : '🔥 HARD'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Subtle bottom skip hint
                    Positioned(
                      bottom: 22,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Text(
                          s.isTr ? 'Devam etmek için dokun' : 'Tap to continue',
                          style: TextStyle(
                            color: theme.textSecondary.withValues(alpha: 0.72),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterJourneyPainter extends CustomPainter {
  final CampaignChapter chapter;
  final PrismThemeData theme;
  final int completedLevel;
  final int nextLevel;
  final double camScroll;
  final double hopP;
  final double landPop;
  final double animT;
  final List<_JourneySpark> sparks;

  const _ChapterJourneyPainter({
    required this.chapter,
    required this.theme,
    required this.completedLevel,
    required this.nextLevel,
    required this.camScroll,
    required this.hopP,
    required this.landPop,
    required this.animT,
    required this.sparks,
  });

  Offset _toPx(Offset norm, Size size) =>
      Offset(norm.dx * size.width, norm.dy * size.height);

  @override
  void paint(Canvas canvas, Size size) {
    final spec = kPrismColorSpecs[chapter.accentColor]!;
    final w = size.width;
    final h = size.height;

    // 1. Wide 3D Perspective Winding Road Ribbon (tapers smoothly toward horizon!)
    final leftEdge = <Offset>[];
    final rightEdge = <Offset>[];
    final centerPts = <Offset>[];

    const samples = 48;
    for (int i = 0; i <= samples; i++) {
      final slot = -0.35 + (i / samples) * 6.0;
      final n = _LevelJourneyTransitionScreenState._roadPointForSlot(slot);
      final pt = _toPx(n, size);
      centerPts.add(pt);
      final depthScale = (1.0 - ((slot + 0.35) / 6.5) * 0.48).clamp(0.38, 1.15);
      final halfRoadW = math.min(w * 0.25, 118.0) * depthScale;
      leftEdge.add(Offset(pt.dx - halfRoadW, pt.dy));
      rightEdge.add(Offset(pt.dx + halfRoadW, pt.dy));
    }

    final roadPoly = Path()..moveTo(leftEdge.first.dx, leftEdge.first.dy);
    for (final p in leftEdge.skip(1)) {
      roadPoly.lineTo(p.dx, p.dy);
    }
    for (final p in rightEdge.reversed) {
      roadPoly.lineTo(p.dx, p.dy);
    }
    roadPoly.close();

    // Outer glowing road aura
    canvas.drawPath(
      roadPoly,
      Paint()
        ..color = spec.main.withValues(alpha: theme.isDark ? 0.20 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Road surface fill
    canvas.drawPath(
      roadPoly,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Color.lerp(theme.surfaceCard, spec.dark, 0.38)!.withValues(alpha: 0.92),
            Color.lerp(theme.surfaceCard, spec.main, 0.28)!.withValues(alpha: 0.80),
            spec.light.withValues(alpha: 0.12),
          ],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(Rect.fromLTWH(0, h * 0.18, w, h * 0.78)),
    );

    // Crisp luminous curbs on left & right road borders
    final leftPath = Path()..moveTo(leftEdge.first.dx, leftEdge.first.dy);
    final rightPath = Path()..moveTo(rightEdge.first.dx, rightEdge.first.dy);
    for (int i = 1; i < leftEdge.length; i++) {
      leftPath.lineTo(leftEdge[i].dx, leftEdge[i].dy);
      rightPath.lineTo(rightEdge[i].dx, rightEdge[i].dy);
    }
    final curbPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          spec.light.withValues(alpha: 0.65),
          spec.main.withValues(alpha: 0.40),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.18, w, h * 0.78));
    canvas.drawPath(leftPath, curbPaint);
    canvas.drawPath(rightPath, curbPaint);

    // 2. Roadside Chapter-Themed Lanterns / Ornaments (like the lanterns in the screenshot!)
    for (int i = 0; i < 6; i++) {
      final slot = i.toDouble() + 0.45 - camScroll;
      if (slot < -0.2 || slot > 5.0) continue;
      final n = _LevelJourneyTransitionScreenState._roadPointForSlot(slot);
      final pt = _toPx(n, size);
      final depthScale = (1.0 - (slot / 6.0) * 0.48).clamp(0.42, 1.08);
      final roadOffset = math.min(w * 0.31, 146.0) * depthScale;
      final sideSign = i.isEven ? -1.0 : 1.0;
      final propPos = Offset(pt.dx + sideSign * roadOffset, pt.dy);
      _drawChapterLantern(canvas, propPos, depthScale, spec);
    }

    // 3. Center Striped Energy Connector Track
    final trackPath = Path()..moveTo(centerPts.first.dx, centerPts.first.dy);
    for (final p in centerPts.skip(1)) {
      trackPath.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      trackPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = theme.bgBottom.withValues(alpha: 0.45),
    );
    canvas.drawPath(
      trackPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.28),
    );

    // Highlighted illuminated path segment between completedLevel -> nextLevel
    final activeTrack = Path();
    final activeEndSlot = (1.0 - camScroll) + Curves.easeInOutQuad.transform(hopP);
    const activeSteps = 16;
    for (int i = 0; i <= activeSteps; i++) {
      final s = (1.0 - camScroll) + (activeEndSlot - (1.0 - camScroll)) * (i / activeSteps);
      final pt = _toPx(_LevelJourneyTransitionScreenState._roadPointForSlot(s), size);
      if (i == 0) {
        activeTrack.moveTo(pt.dx, pt.dy);
      } else {
        activeTrack.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      activeTrack,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = spec.main.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      activeTrack,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..color = spec.light,
    );

    // 4. Stepping-Stone Level Nodes (drawn back-to-front for proper 3D overlap!)
    for (int offset = 5; offset >= -1; offset--) {
      final lvNum = completedLevel + offset;
      if (lvNum < 1) continue;
      final slot = (1.0 + offset) - camScroll;
      if (slot < -0.3 || slot > 5.4) continue;

      final n = _LevelJourneyTransitionScreenState._roadPointForSlot(slot);
      final pt = _toPx(n, size);
      final depthScale = (1.0 - (slot / 6.2) * 0.44).clamp(0.46, 1.08);
      final isDone = lvNum <= completedLevel;
      final isTarget = lvNum == nextLevel;
      final diff = LevelRepository.difficultyForLevel(lvNum);

      _drawLevelNode(
        canvas,
        center: pt,
        levelNumber: lvNum,
        scale: depthScale * (isTarget ? (1.0 + landPop * 0.14) : 1.0),
        isDone: isDone,
        isTargetActive: isTarget && hopP >= 0.96,
        diff: diff,
        spec: spec,
      );
    }

    // 5. Shockwave Ring on Landing
    if (animT >= 0.66) {
      final waveP = ((animT - 0.66) / 0.30).clamp(0.0, 1.0);
      final landPt = _toPx(
        _LevelJourneyTransitionScreenState._roadPointForSlot(2.0 - camScroll),
        size,
      );
      canvas.drawCircle(
        landPt,
        24 + waveP * 82,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.0 - waveP) * 5.0
          ..color = spec.light.withValues(alpha: (1.0 - waveP) * 0.85),
      );
    }

    // 6. Hopping Hero Player Prism Token!
    final fromSlot = 1.0 - camScroll;
    final toSlot = 2.0 - camScroll;
    final p0 = _toPx(_LevelJourneyTransitionScreenState._roadPointForSlot(fromSlot), size);
    final p1 = _toPx(_LevelJourneyTransitionScreenState._roadPointForSlot(toSlot), size);
    final eased = Curves.easeInOutQuad.transform(hopP);
    final arcJump = math.sin(hopP * math.pi) * 68.0;
    final tokenPos = Offset(
      p0.dx + (p1.dx - p0.dx) * eased,
      p0.dy + (p1.dy - p0.dy) * eased - arcJump - 26.0,
    );
    // Ground shadow shrinks as token jumps higher
    final shadowScale = (1.0 - math.sin(hopP * math.pi) * 0.42).clamp(0.4, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tokenPos.dx, p0.dy + (p1.dy - p0.dy) * eased + 2),
        width: 40 * shadowScale,
        height: 14 * shadowScale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.36 * shadowScale),
    );
    _drawPlayerToken(canvas, tokenPos, hopP, landPop, spec);

    // 7. Live Chapter Particles (sparks / crystal shards / frost glow!)
    for (final sp in sparks) {
      final pos = Offset(sp.x * w, sp.y * h);
      final alpha = sp.life.clamp(0.0, 1.0);
      if (sp.kind == 1) {
        // Shimmering crystal diamond
        final r = sp.size;
        final d = Path()
          ..moveTo(pos.dx, pos.dy - r)
          ..lineTo(pos.dx + r * 0.7, pos.dy)
          ..lineTo(pos.dx, pos.dy + r)
          ..lineTo(pos.dx - r * 0.7, pos.dy)
          ..close();
        canvas.drawPath(d, Paint()..color = sp.color.withValues(alpha: alpha * 0.9));
      } else {
        // Soft glowing spark / ember orb
        canvas.drawCircle(
          pos,
          sp.size * 2.1,
          Paint()
            ..shader = RadialGradient(
              colors: [
                sp.color.withValues(alpha: alpha * 0.75),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: pos, radius: sp.size * 2.1)),
        );
        canvas.drawCircle(
          pos,
          sp.size * 0.55,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      }
    }
  }

  void _drawChapterLantern(
    Canvas canvas,
    Offset pos,
    double scale,
    PrismColorSpec spec,
  ) {
    final pulse = 0.85 + 0.15 * math.sin(animT * math.pi * 6.0 + pos.dy * 0.02);
    final orbR = 13.0 * scale;

    // Warm lantern ambient light pool
    canvas.drawCircle(
      Offset(pos.dx, pos.dy - 14 * scale),
      orbR * 3.2 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            spec.light.withValues(alpha: 0.38 * pulse),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(
            center: Offset(pos.dx, pos.dy - 14 * scale), radius: orbR * 3.2)),
    );

    // Pedestal post
    final postRect = Rect.fromCenter(
      center: Offset(pos.dx, pos.dy + 4 * scale),
      width: 9 * scale,
      height: 22 * scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(postRect, Radius.circular(3 * scale)),
      Paint()..color = Color.lerp(theme.surfaceCardLip, spec.dark, 0.35)!,
    );

    // Glowing lantern crystal / ember core
    canvas.drawCircle(
      Offset(pos.dx, pos.dy - 12 * scale),
      orbR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white,
            spec.light,
            spec.main,
          ],
        ).createShader(Rect.fromCircle(
            center: Offset(pos.dx, pos.dy - 12 * scale), radius: orbR)),
    );
  }

  void _drawLevelNode(
    Canvas canvas,
    {
    required Offset center,
    required int levelNumber,
    required double scale,
    required bool isDone,
    required bool isTargetActive,
    required LevelDifficulty diff,
    required PrismColorSpec spec,
  }) {
    final rx = 29.0 * scale;
    final ry = 18.5 * scale;
    final lip = 6.5 * scale;

    final Color topCol;
    final Color lipCol;
    final Color rimCol;

    if (isTargetActive) {
      topCol = spec.main;
      lipCol = spec.dark;
      rimCol = Colors.white;
    } else if (isDone) {
      topCol = kPrismColorSpecs[PrismColor.emerald]!.main;
      lipCol = kPrismColorSpecs[PrismColor.emerald]!.dark;
      rimCol = kPrismColorSpecs[PrismColor.emerald]!.light;
    } else if (diff == LevelDifficulty.boss) {
      topCol = const Color(0xFFFF4D6D);
      lipCol = const Color(0xFF9E1938);
      rimCol = const Color(0xFFFFCF6E);
    } else if (diff == LevelDifficulty.hard) {
      topCol = const Color(0xFFFF9F1C);
      lipCol = const Color(0xFFB35D00);
      rimCol = const Color(0xFFFFE082);
    } else {
      topCol = Color.lerp(theme.surfaceCard, spec.main, 0.25)!;
      lipCol = theme.surfaceCardLip;
      rimCol = Colors.white.withValues(alpha: 0.45);
    }

    // Grounded shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(center.dx, center.dy + lip + 3 * scale),
          width: rx * 2.15,
          height: ry * 2.0),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    // 3D extruded cylindrical lip
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(center.dx, center.dy + lip),
          width: rx * 2.0,
          height: ry * 2.0),
      Paint()..color = lipCol,
    );

    // Glossy top disc
    final topRect = Rect.fromCenter(center: center, width: rx * 2.0, height: ry * 2.0);
    canvas.drawOval(
      topRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(topCol, Colors.white, 0.25)!,
            topCol,
          ],
        ).createShader(topRect),
    );

    // Crisp rim ring
    canvas.drawOval(
      topRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isTargetActive ? 2.6 : 1.8) * scale
        ..color = rimCol,
    );

    // Level number text
    final tp = TextPainter(
      text: TextSpan(
        text: '$levelNumber',
        style: TextStyle(
          fontFamily: 'Outfit',
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 15.5 * scale,
          shadows: const [
            Shadow(color: Color(0x66000000), offset: Offset(0, 1.5), blurRadius: 3),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));

    // Boss crown / Hard flame badge sitting above special nodes!
    if (diff != LevelDifficulty.normal && !isDone) {
      final badgeTp = TextPainter(
        text: TextSpan(
          text: diff == LevelDifficulty.boss ? '👑' : '🔥',
          style: TextStyle(fontSize: 18.0 * scale),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      badgeTp.paint(
        canvas,
        Offset(center.dx - badgeTp.width / 2, center.dy - ry - badgeTp.height * 0.72),
      );
    }
  }

  void _drawPlayerToken(
    Canvas canvas,
    Offset center,
    double hopP,
    double landPop,
    PrismColorSpec spec,
  ) {
    final squash = 1.0 + math.sin(hopP * math.pi) * 0.12 - landPop * 0.05;
    final r = 24.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0 / squash, squash);

    // Glowing halo behind token
    canvas.drawCircle(
      Offset.zero,
      r * 1.75,
      Paint()
        ..shader = RadialGradient(
          colors: [
            spec.light.withValues(alpha: 0.55),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.75)),
    );

    // Golden-rimmed circular medal
    canvas.drawCircle(
      const Offset(0, 3),
      r,
      Paint()..color = spec.dark,
    );
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.light, spec.main],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = Colors.white,
    );

    // Mini player's chosen custom avatar inside the hopping hero token!
    final av = avatarSpecForId(ProgressStore.instance.avatarId);
    canvas.drawCircle(
      Offset.zero,
      r - 2.0,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [av.topColor, av.bottomColor],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r - 2.0)),
    );
    final avTp = TextPainter(
      text: TextSpan(
        text: av.emoji,
        style: const TextStyle(fontSize: 22.0, height: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    avTp.paint(canvas, Offset(-avTp.width / 2, -avTp.height / 2));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChapterJourneyPainter oldDelegate) => true;
}
