import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/prism_colors.dart';
import '../engine/models.dart';
import '../engine/solver.dart';

class BoardLayout {
  final int rows;
  final int cols;
  final double cellSize;
  final double frameThickness;
  final Rect gridRect;
  final Rect frameRect;

  const BoardLayout({
    required this.rows,
    required this.cols,
    required this.cellSize,
    required this.frameThickness,
    required this.gridRect,
    required this.frameRect,
  });

  factory BoardLayout.compute(Size canvasSize, int rows, int cols) {
    final maxW = canvasSize.width;
    final maxH = canvasSize.height;
    // Reserve room for outer frame + glowing gates on all 4 sides (scales cleanly up to 10x9!)
    final rawCell = math.min(maxW / (cols + 0.85), maxH / (rows + 0.85));
    final cellSize = rawCell.clamp(20.0, 96.0);
    final frameThickness = (cellSize * 0.30).clamp(10.0, 26.0);

    final gridW = cellSize * cols;
    final gridH = cellSize * rows;
    final left = (maxW - gridW) / 2;
    final top = (maxH - gridH) / 2;

    final gridRect = Rect.fromLTWH(left, top, gridW, gridH);
    final frameRect = gridRect.inflate(frameThickness);

    return BoardLayout(
      rows: rows,
      cols: cols,
      cellSize: cellSize,
      frameThickness: frameThickness,
      gridRect: gridRect,
      frameRect: frameRect,
    );
  }

  Offset gridToPixel(double r, double c) {
    return Offset(
      gridRect.left + c * cellSize,
      gridRect.top + r * cellSize,
    );
  }

  /// Converts a local canvas pixel to continuous grid coordinates (dx = col, dy = row).
  Offset pixelToContinuousGrid(Offset p) {
    return Offset(
      (p.dx - gridRect.left) / cellSize,
      (p.dy - gridRect.top) / cellSize,
    );
  }

  GridPos? pixelToCell(Offset p) {
    if (!gridRect.contains(p)) return null;
    final c = ((p.dx - gridRect.left) / cellSize).floor();
    final r = ((p.dy - gridRect.top) / cellSize).floor();
    if (r < 0 || r >= rows || c < 0 || c >= cols) return null;
    return GridPos(r, c);
  }
}

class ExitingBlockAnim {
  final PrismBlock block;
  final ExitGate gate;
  final double startR;
  final double startC;
  double progress; // 0.0 -> 1.0

  ExitingBlockAnim({
    required this.block,
    required this.gate,
    required this.startR,
    required this.startC,
    this.progress = 0.0,
  });
}

class PrismParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double rotation;
  double vr;
  double life; // 1.0 -> 0.0
  final Color color;
  final int shapeType; // 0=square, 1=diamond, 2=circle

  PrismParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotation,
    required this.vr,
    required this.color,
    required this.shapeType,
    this.life = 1.0,
  });
}

class FloatingBanner {
  final String text;
  final Color color;
  double x;
  double y;
  double life; // 1.0 -> 0.0

  FloatingBanner({
    required this.text,
    required this.color,
    required this.x,
    required this.y,
    this.life = 1.0,
  });
}

class PrismBoardPainter extends CustomPainter {
  final BoardState state;
  final PrismThemeData theme;
  final bool showSymbols;
  final double animTime; // continuous seconds for gentle glow & chevron pulse

  // Interactive drag / snap overrides
  final String? draggingBlockId;
  final double? dragR;
  final double? dragC;
  final Map<String, Offset> snapOffsets; // blockId -> visual (c, r) in grid coords

  // Active animations
  final List<ExitingBlockAnim> exitingBlocks;
  final List<PrismParticle> particles;
  final List<FloatingBanner> banners;
  final SolverMove? activeHint;
  final bool hammerMode;
  final Offset shakeOffset;

  PrismBoardPainter({
    required this.state,
    required this.theme,
    required this.showSymbols,
    required this.animTime,
    required this.draggingBlockId,
    required this.dragR,
    required this.dragC,
    required this.snapOffsets,
    required this.exitingBlocks,
    required this.particles,
    required this.banners,
    required this.activeHint,
    required this.hammerMode,
    required this.shakeOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final layout = BoardLayout.compute(size, state.rows, state.cols);

    canvas.save();
    canvas.translate(shakeOffset.dx, shakeOffset.dy);

    _drawBoardFrameAndGrid(canvas, layout);
    _drawExitGates(canvas, layout);
    _drawInteriorWalls(canvas, layout);

    // Draw exiting blocks clipped to the frame edge for the portal-shredder feel!
    if (exitingBlocks.isNotEmpty) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(
        layout.gridRect.inflate(layout.frameThickness * 0.25),
        Radius.circular(layout.cellSize * 0.24),
      ));
      for (final anim in exitingBlocks) {
        final t = Curves.easeInCubic.transform(anim.progress.clamp(0.0, 1.0));
        double r = anim.startR;
        double c = anim.startC;
        final travel = math.max(anim.block.width, anim.block.height) + 0.6;
        switch (anim.gate.side) {
          case GateSide.top:
            r -= travel * t;
          case GateSide.bottom:
            r += travel * t;
          case GateSide.left:
            c -= travel * t;
          case GateSide.right:
            c += travel * t;
        }
        _drawBlock(
          canvas,
          layout,
          anim.block,
          r,
          c,
          isDragged: false,
          opacity: (1.0 - t * 0.35).clamp(0.0, 1.0),
        );
      }
      canvas.restore();
    }

    // Draw stationary blocks first, then dragged block on top
    PrismBlock? draggedBlock;
    for (final b in state.blocks) {
      if (b.id == draggingBlockId) {
        draggedBlock = b;
        continue;
      }
      final override = snapOffsets[b.id];
      final vr = override != null ? override.dy : b.anchor.r.toDouble();
      final vc = override != null ? override.dx : b.anchor.c.toDouble();
      _drawBlock(canvas, layout, b, vr, vc, isDragged: false);
    }

    // Smart Hint ghost guide (drawn above stationary blocks, below dragged block)
    if (activeHint != null) {
      _drawHintGuide(canvas, layout, activeHint!);
    }

    if (draggedBlock != null && dragR != null && dragC != null) {
      _drawBlock(
        canvas,
        layout,
        draggedBlock,
        dragR!,
        dragC!,
        isDragged: true,
      );
    }

    // Particles & floating combo banners on top of everything
    _drawParticles(canvas, particles);
    _drawBanners(canvas, banners);

    canvas.restore();
  }

  void _drawBoardFrameAndGrid(Canvas canvas, BoardLayout layout) {
    final outerRadius = Radius.circular(layout.cellSize * 0.42);
    final wellRadius = Radius.circular(layout.cellSize * 0.22);

    // Ambient board drop shadow
    final shadowRRect = RRect.fromRectAndRadius(
      layout.frameRect.shift(const Offset(0, 10)),
      outerRadius,
    );
    canvas.drawRRect(
      shadowRRect,
      Paint()
        ..color = Colors.black.withValues(alpha: theme.isDark ? 0.48 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // 3D bottom lip of outer frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        layout.frameRect.shift(const Offset(0, 5)),
        outerRadius,
      ),
      Paint()..color = theme.boardFrameEdge,
    );

    // Main outer frame body
    canvas.drawRRect(
      RRect.fromRectAndRadius(layout.frameRect, outerRadius),
      Paint()..color = theme.boardFrame,
    );

    // Subtle top specular frame bevel
    canvas.drawRRect(
      RRect.fromRectAndRadius(layout.frameRect.deflate(1.0), outerRadius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: theme.isDark ? 0.12 : 0.18),
    );

    // Inner recessed board well
    final wellRRect = RRect.fromRectAndRadius(layout.gridRect, wellRadius);
    canvas.drawRRect(wellRRect, Paint()..color = theme.boardWell);

    // Individual recessed tiles
    final pad = layout.cellSize * 0.065;
    final tileRadius = Radius.circular(layout.cellSize * 0.14);
    final cellPaint = Paint()..color = theme.gridCell;
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = theme.gridLine;

    for (int r = 0; r < state.rows; r++) {
      for (int c = 0; c < state.cols; c++) {
        if (state.walls.contains(GridPos(r, c))) continue;
        final rect = Rect.fromLTWH(
          layout.gridRect.left + c * layout.cellSize + pad,
          layout.gridRect.top + r * layout.cellSize + pad,
          layout.cellSize - pad * 2,
          layout.cellSize - pad * 2,
        );
        final rr = RRect.fromRectAndRadius(rect, tileRadius);
        canvas.drawRRect(rr, cellPaint);
        canvas.drawRRect(rr, linePaint);
      }
    }
  }

  void _drawExitGates(Canvas canvas, BoardLayout layout) {
    final activeColor = draggingBlockId != null
        ? state.blockById(draggingBlockId!)?.color
        : null;
    final pulse = 0.5 + 0.5 * math.sin(animTime * 4.2);

    for (final gate in state.gates) {
      final spec = kPrismColorSpecs[gate.color]!;
      final isHighlighted = activeColor == gate.color;
      final t = layout.frameThickness;
      final inset = layout.cellSize * 0.08;
      final thickness = t * (isHighlighted ? 0.88 : 0.76);

      late Rect gateRect;
      late Rect spillRect;
      late Alignment gradStart;
      late Alignment gradEnd;

      switch (gate.side) {
        case GateSide.top:
          final x = layout.gridRect.left + gate.start * layout.cellSize + inset;
          final w = gate.length * layout.cellSize - inset * 2;
          gateRect = Rect.fromLTWH(
            x,
            layout.gridRect.top - thickness - 1,
            w,
            thickness + 3,
          );
          spillRect = Rect.fromLTWH(x, layout.gridRect.top, w, layout.cellSize * 0.42);
          gradStart = Alignment.topCenter;
          gradEnd = Alignment.bottomCenter;
        case GateSide.bottom:
          final x = layout.gridRect.left + gate.start * layout.cellSize + inset;
          final w = gate.length * layout.cellSize - inset * 2;
          gateRect = Rect.fromLTWH(
            x,
            layout.gridRect.bottom - 2,
            w,
            thickness + 3,
          );
          spillRect = Rect.fromLTWH(
            x,
            layout.gridRect.bottom - layout.cellSize * 0.42,
            w,
            layout.cellSize * 0.42,
          );
          gradStart = Alignment.bottomCenter;
          gradEnd = Alignment.topCenter;
        case GateSide.left:
          final y = layout.gridRect.top + gate.start * layout.cellSize + inset;
          final h = gate.length * layout.cellSize - inset * 2;
          gateRect = Rect.fromLTWH(
            layout.gridRect.left - thickness - 1,
            y,
            thickness + 3,
            h,
          );
          spillRect = Rect.fromLTWH(layout.gridRect.left, y, layout.cellSize * 0.42, h);
          gradStart = Alignment.centerLeft;
          gradEnd = Alignment.centerRight;
        case GateSide.right:
          final y = layout.gridRect.top + gate.start * layout.cellSize + inset;
          final h = gate.length * layout.cellSize - inset * 2;
          gateRect = Rect.fromLTWH(
            layout.gridRect.right - 2,
            y,
            thickness + 3,
            h,
          );
          spillRect = Rect.fromLTWH(
            layout.gridRect.right - layout.cellSize * 0.42,
            y,
            layout.cellSize * 0.42,
            h,
          );
          gradStart = Alignment.centerRight;
          gradEnd = Alignment.centerLeft;
      }

      // Soft color light spill inside the grid edge
      canvas.drawRect(
        spillRect,
        Paint()
          ..shader = LinearGradient(
            begin: gradStart,
            end: gradEnd,
            colors: [
              spec.main.withValues(alpha: isHighlighted ? 0.34 : 0.16),
              spec.main.withValues(alpha: 0.0),
            ],
          ).createShader(spillRect),
      );

      // Outer gate glow when matching block is dragged
      final gateRRect =
          RRect.fromRectAndRadius(gateRect, Radius.circular(thickness * 0.42));
      if (isHighlighted) {
        canvas.drawRRect(
          gateRRect.inflate(2.5),
          Paint()
            ..color = spec.main.withValues(alpha: 0.45 + 0.25 * pulse)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }

      // Gate body gradient
      canvas.drawRRect(
        gateRRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [spec.light, spec.main, spec.dark],
          ).createShader(gateRect),
      );

      // Subtle glossy inner highlight
      canvas.drawRRect(
        gateRRect.deflate(1.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.45),
      );

      // Animated directional chevron indicator on gate
      _drawGateChevrons(canvas, gateRect, gate.side, pulse);

      // Tier 6 Shifting Gate: show next color dot badge!
      if (gate.cycleColors != null && gate.cycleColors!.length >= 2) {
        final nextColor =
            gate.cycleColors![(gate.cycleIndex + 1) % gate.cycleColors!.length];
        final nextSpec = kPrismColorSpecs[nextColor]!;
        final badgeCenter = Offset(gateRect.center.dx, gateRect.center.dy);
        canvas.drawCircle(
          badgeCenter,
          thickness * 0.42,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          badgeCenter,
          thickness * 0.30,
          Paint()..color = nextSpec.main,
        );
      }
    }
  }

  void _drawGateChevrons(
    Canvas canvas,
    Rect gateRect,
    GateSide side,
    double pulse,
  ) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65 + 0.30 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = gateRect.center.dx;
    final cy = gateRect.center.dy;
    final s = math.min(gateRect.width, gateRect.height) * 0.26;
    final drift = (pulse - 0.5) * 2.5;

    final path = Path();
    switch (side) {
      case GateSide.top:
        path.moveTo(cx - s, cy + s * 0.45 - drift);
        path.lineTo(cx, cy - s * 0.55 - drift);
        path.lineTo(cx + s, cy + s * 0.45 - drift);
      case GateSide.bottom:
        path.moveTo(cx - s, cy - s * 0.45 + drift);
        path.lineTo(cx, cy + s * 0.55 + drift);
        path.lineTo(cx + s, cy - s * 0.45 + drift);
      case GateSide.left:
        path.moveTo(cx + s * 0.45 - drift, cy - s);
        path.lineTo(cx - s * 0.55 - drift, cy);
        path.lineTo(cx + s * 0.45 - drift, cy + s);
      case GateSide.right:
        path.moveTo(cx - s * 0.45 + drift, cy - s);
        path.lineTo(cx + s * 0.55 + drift, cy);
        path.lineTo(cx - s * 0.45 + drift, cy + s);
    }
    canvas.drawPath(path, paint);
  }

  void _drawInteriorWalls(Canvas canvas, BoardLayout layout) {
    final pad = layout.cellSize * 0.05;
    final r = Radius.circular(layout.cellSize * 0.16);
    for (final w in state.walls) {
      final rect = Rect.fromLTWH(
        layout.gridRect.left + w.c * layout.cellSize + pad,
        layout.gridRect.top + w.r * layout.cellSize + pad,
        layout.cellSize - pad * 2,
        layout.cellSize - pad * 2,
      );
      final depth = layout.cellSize * 0.08;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, depth * 0.6)), r),
        Paint()..color = theme.wallDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, r),
        Paint()..color = theme.wallMain,
      );
      // Subtle diagonal architectural hatch
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(layout.cellSize * 0.22),
            Radius.circular(layout.cellSize * 0.08)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.14),
      );
    }
  }

  /// Builds a unified smooth connected Path for a polyomino block using true
  /// geometric PathOperation.union so multi-cell shapes have zero inner seams.
  Path _buildPolyominoPath(
    BoardLayout layout,
    PrismBlock block,
    double floatR,
    double floatC, {
    double inset = 3.0,
    double cornerRadius = 12.0,
    double yShift = 0.0,
  }) {
    final cellSet = block.shape.toSet();
    final cs = layout.cellSize;
    Path? unionPath;

    for (final o in block.shape) {
      final left = layout.gridRect.left + (floatC + o.c) * cs + inset;
      final top = layout.gridRect.top + (floatR + o.r) * cs + inset + yShift;
      final right = layout.gridRect.left + (floatC + o.c + 1) * cs - inset;
      final bottom =
          layout.gridRect.top + (floatR + o.r + 1) * cs - inset + yShift;

      final hasTop = cellSet.contains(GridPos(o.r - 1, o.c));
      final hasBottom = cellSet.contains(GridPos(o.r + 1, o.c));
      final hasLeft = cellSet.contains(GridPos(o.r, o.c - 1));
      final hasRight = cellSet.contains(GridPos(o.r, o.c + 1));

      final rTL =
          (!hasTop && !hasLeft) ? Radius.circular(cornerRadius) : Radius.zero;
      final rTR =
          (!hasTop && !hasRight) ? Radius.circular(cornerRadius) : Radius.zero;
      final rBL =
          (!hasBottom && !hasLeft) ? Radius.circular(cornerRadius) : Radius.zero;
      final rBR = (!hasBottom && !hasRight)
          ? Radius.circular(cornerRadius)
          : Radius.zero;

      final rect = Rect.fromLTRB(
        hasLeft ? left - inset - 1.0 : left,
        hasTop ? top - inset - 1.0 : top,
        hasRight ? right + inset + 1.0 : right,
        hasBottom ? bottom + inset + 1.0 : bottom,
      );

      final cellPath = Path()
        ..addRRect(RRect.fromRectAndCorners(
          rect,
          topLeft: rTL,
          topRight: rTR,
          bottomLeft: rBL,
          bottomRight: rBR,
        ));

      unionPath = unionPath == null
          ? cellPath
          : Path.combine(PathOperation.union, unionPath, cellPath);
    }
    return unionPath ?? Path();
  }

  void _drawBlock(
    Canvas canvas,
    BoardLayout layout,
    PrismBlock block,
    double floatR,
    double floatC, {
    required bool isDragged,
    double opacity = 1.0,
  }) {
    final spec = kPrismColorSpecs[block.color]!;
    final cs = layout.cellSize;
    final inset = cs * 0.055;
    final radius = cs * 0.22;
    final depth = cs * 0.095;
    final lift = isDragged ? -cs * 0.07 : 0.0;

    final bounds = Rect.fromLTWH(
      layout.gridRect.left + floatC * cs,
      layout.gridRect.top + floatR * cs + lift,
      block.width * cs,
      block.height * cs,
    );

    if (opacity < 0.99) {
      canvas.saveLayer(
        bounds.inflate(cs * 0.5),
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }

    // 1. Elevation shadow
    final shadowPath = _buildPolyominoPath(
      layout,
      block,
      floatR,
      floatC,
      inset: inset,
      cornerRadius: radius,
      yShift: isDragged ? depth * 1.9 : depth * 1.15,
    );
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = (isDragged ? spec.dark : Colors.black)
            .withValues(alpha: isDragged ? 0.38 : (theme.isDark ? 0.42 : 0.18))
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          isDragged ? 12.0 : 4.5,
        ),
    );

    // 2. 3D Extruded Bottom Lip
    final lipPath = _buildPolyominoPath(
      layout,
      block,
      floatR,
      floatC,
      inset: inset,
      cornerRadius: radius,
      yShift: lift + depth,
    );
    canvas.drawPath(lipPath, Paint()..color = spec.dark);

    // 3. Top Glossy Prism Face
    final facePath = _buildPolyominoPath(
      layout,
      block,
      floatR,
      floatC,
      inset: inset,
      cornerRadius: radius,
      yShift: lift,
    );
    canvas.drawPath(
      facePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.light, spec.main, spec.main],
          stops: const [0.0, 0.35, 1.0],
        ).createShader(bounds),
    );

    // Specular rim highlight
    canvas.drawPath(
      facePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isDragged ? 2.2 : 1.4
        ..color = Colors.white.withValues(alpha: isDragged ? 0.65 : 0.36),
    );

    // 4. Tier 4: Double-Layer Shell Inner Core
    if (block.innerColor != null) {
      final innerSpec = kPrismColorSpecs[block.innerColor!]!;
      final innerPath = _buildPolyominoPath(
        layout,
        block,
        floatR,
        floatC,
        inset: cs * 0.21,
        cornerRadius: cs * 0.12,
        yShift: lift,
      );
      canvas.drawPath(
        innerPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      canvas.drawPath(
        innerPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [innerSpec.light, innerSpec.main],
          ).createShader(bounds),
      );
    }

    // Center point for icons/overlays (pick actual occupied cell nearest centroid)
    final iconCenter = _blockBadgeCenter(layout, block, floatR, floatC, lift);

    // 5. Colorblind-friendly subtle geometric symbol
    if (showSymbols && block.iceCount == 0 && !block.isLocked && !block.isKey) {
      _drawColorGlyph(
        canvas,
        iconCenter,
        block.innerColor ?? block.color,
        cs * 0.17,
      );
    }

    // 6. Tier 2: Rail Axis Arrows (↔ / ↕)
    if (block.axis != AxisConstraint.free) {
      _drawRailArrows(canvas, iconCenter, block.axis, cs);
    }

    // 7. Tier 3: Frost / Ice Glaze & Counter Badge
    if (block.iceCount > 0) {
      canvas.drawPath(
        facePath,
        Paint()..color = const Color(0xCCBEE9FF),
      );
      canvas.drawPath(
        facePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0xFFFFFFFF),
      );
      _drawIceBadge(canvas, iconCenter, block.iceCount, cs);
    }

    // 8. Tier 5: Key & Lock Emblems
    if (block.isKey) {
      _drawKeyEmblem(canvas, iconCenter, cs * 0.24);
    } else if (block.isLocked) {
      canvas.drawPath(
        facePath,
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      _drawLockEmblem(canvas, iconCenter, cs * 0.24);
    }

    // 9. Hammer mode pulsing target outline
    if (hammerMode) {
      final p = 0.5 + 0.5 * math.sin(animTime * 8.0);
      canvas.drawPath(
        facePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..color = Colors.white.withValues(alpha: 0.55 + 0.45 * p),
      );
    }

    if (opacity < 0.99) {
      canvas.restore();
    }
  }

  Offset _blockBadgeCenter(
    BoardLayout layout,
    PrismBlock block,
    double floatR,
    double floatC,
    double lift,
  ) {
    // Average centroid; if it falls inside an occupied cell (like 1x2, 2x2), use true center!
    double avgR = 0;
    double avgC = 0;
    for (final o in block.shape) {
      avgR += o.r + 0.5;
      avgC += o.c + 0.5;
    }
    avgR /= block.shape.length;
    avgC /= block.shape.length;

    final testCell = GridPos(avgR.floor(), avgC.floor());
    if (block.shape.contains(testCell)) {
      return Offset(
        layout.gridRect.left + (floatC + avgC) * layout.cellSize,
        layout.gridRect.top + (floatR + avgR) * layout.cellSize + lift,
      );
    }
    // For L-shapes whose centroid is on the elbow, pick cell closest to centroid
    GridPos best = block.shape.first;
    double bestDist = double.infinity;
    for (final o in block.shape) {
      final d = math.pow(o.r + 0.5 - avgR, 2) + math.pow(o.c + 0.5 - avgC, 2);
      if (d < bestDist) {
        bestDist = d.toDouble();
        best = o;
      }
    }
    return Offset(
      layout.gridRect.left + (floatC + best.c + 0.5) * layout.cellSize,
      layout.gridRect.top + (floatR + best.r + 0.5) * layout.cellSize + lift,
    );
  }

  void _drawColorGlyph(
    Canvas canvas,
    Offset center,
    PrismColor color,
    double r,
  ) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    switch (color) {
      case PrismColor.coral: // Circle
        canvas.drawCircle(center, r * 0.85, paint);
      case PrismColor.azure: // Diamond
        final p = Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r, center.dy)
          ..lineTo(center.dx, center.dy + r)
          ..lineTo(center.dx - r, center.dy)
          ..close();
        canvas.drawPath(p, paint);
      case PrismColor.emerald: // Triangle
        final p = Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r * 0.95, center.dy + r * 0.78)
          ..lineTo(center.dx - r * 0.95, center.dy + r * 0.78)
          ..close();
        canvas.drawPath(p, paint);
      case PrismColor.amber: // Square
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: r * 1.55, height: r * 1.55),
            Radius.circular(r * 0.25),
          ),
          paint,
        );
      case PrismColor.violet: // 4-point star
        final p = Path();
        for (int i = 0; i < 8; i++) {
          final ang = i * math.pi / 4 - math.pi / 2;
          final rad = i.isEven ? r * 1.05 : r * 0.45;
          final pt = Offset(
            center.dx + math.cos(ang) * rad,
            center.dy + math.sin(ang) * rad,
          );
          if (i == 0) {
            p.moveTo(pt.dx, pt.dy);
          } else {
            p.lineTo(pt.dx, pt.dy);
          }
        }
        p.close();
        canvas.drawPath(p, paint);
      case PrismColor.teal: // Hexagon
        final p = Path();
        for (int i = 0; i < 6; i++) {
          final ang = i * math.pi / 3;
          final pt = Offset(
            center.dx + math.cos(ang) * r,
            center.dy + math.sin(ang) * r,
          );
          if (i == 0) {
            p.moveTo(pt.dx, pt.dy);
          } else {
            p.lineTo(pt.dx, pt.dy);
          }
        }
        p.close();
        canvas.drawPath(p, paint);
    }
  }

  void _drawRailArrows(
    Canvas canvas,
    Offset center,
    AxisConstraint axis,
    double cs,
  ) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final span = cs * 0.28;
    final head = cs * 0.11;

    if (axis == AxisConstraint.horizontalOnly) {
      canvas.drawLine(
        Offset(center.dx - span, center.dy),
        Offset(center.dx + span, center.dy),
        paint,
      );
      final left = Path()
        ..moveTo(center.dx - span + head, center.dy - head)
        ..lineTo(center.dx - span, center.dy)
        ..lineTo(center.dx - span + head, center.dy + head);
      final right = Path()
        ..moveTo(center.dx + span - head, center.dy - head)
        ..lineTo(center.dx + span, center.dy)
        ..lineTo(center.dx + span - head, center.dy + head);
      canvas.drawPath(left, paint);
      canvas.drawPath(right, paint);
    } else if (axis == AxisConstraint.verticalOnly) {
      canvas.drawLine(
        Offset(center.dx, center.dy - span),
        Offset(center.dx, center.dy + span),
        paint,
      );
      final up = Path()
        ..moveTo(center.dx - head, center.dy - span + head)
        ..lineTo(center.dx, center.dy - span)
        ..lineTo(center.dx + head, center.dy - span + head);
      final down = Path()
        ..moveTo(center.dx - head, center.dy + span - head)
        ..lineTo(center.dx, center.dy + span)
        ..lineTo(center.dx + head, center.dy + span - head);
      canvas.drawPath(up, paint);
      canvas.drawPath(down, paint);
    }
  }

  void _drawIceBadge(Canvas canvas, Offset center, int count, double cs) {
    final rad = cs * 0.25;
    canvas.drawCircle(
      center,
      rad,
      Paint()..color = const Color(0xFF0E3E66),
    );
    canvas.drawCircle(
      center,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF9EE4FF),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: '$count',
        style: TextStyle(
          fontFamily: 'Outfit',
          color: Colors.white,
          fontSize: cs * 0.26,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawKeyEmblem(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..color = const Color(0xFFFFF7D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(Offset(center.dx - r * 0.45, center.dy), r * 0.42, paint);
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + r * 0.95, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx + r * 0.55, center.dy),
      Offset(center.dx + r * 0.55, center.dy + r * 0.38),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx + r * 0.88, center.dy),
      Offset(center.dx + r * 0.88, center.dy + r * 0.38),
      paint,
    );
  }

  void _drawLockEmblem(Canvas canvas, Offset center, double r) {
    final bodyPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill;
    final shacklePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final shackleRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy - r * 0.25),
      width: r * 0.95,
      height: r * 1.05,
    );
    canvas.drawArc(shackleRect, math.pi, math.pi, false, shacklePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + r * 0.35),
          width: r * 1.35,
          height: r * 1.05,
        ),
        Radius.circular(r * 0.22),
      ),
      bodyPaint,
    );
  }

  void _drawHintGuide(Canvas canvas, BoardLayout layout, SolverMove hint) {
    final block = state.blockById(hint.blockId);
    if (block == null) return;
    final pulse = 0.5 + 0.5 * math.sin(animTime * 6.0);

    // Highlight source block with pulsing halo
    final srcPath = _buildPolyominoPath(
      layout,
      block,
      block.anchor.r.toDouble(),
      block.anchor.c.toDouble(),
      inset: layout.cellSize * 0.02,
      cornerRadius: layout.cellSize * 0.24,
    );
    canvas.drawPath(
      srcPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = Colors.white.withValues(alpha: 0.6 + 0.4 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Draw ghost destination outline
    double targetR = hint.targetAnchor.r.toDouble();
    double targetC = hint.targetAnchor.c.toDouble();
    if (hint.isExit) {
      switch (hint.exitGate!.side) {
        case GateSide.top:
          targetR -= 0.45;
        case GateSide.bottom:
          targetR += 0.45;
        case GateSide.left:
          targetC -= 0.45;
        case GateSide.right:
          targetC += 0.45;
      }
    }

    final dstPath = _buildPolyominoPath(
      layout,
      block,
      targetR,
      targetC,
      inset: layout.cellSize * 0.08,
      cornerRadius: layout.cellSize * 0.22,
    );
    final spec = kPrismColorSpecs[block.color]!;
    canvas.drawPath(
      dstPath,
      Paint()..color = spec.main.withValues(alpha: 0.22 + 0.16 * pulse),
    );
    canvas.drawPath(
      dstPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    // Animated directional arrow from source center to target center
    final from = _blockBadgeCenter(
      layout,
      block,
      block.anchor.r.toDouble(),
      block.anchor.c.toDouble(),
      0,
    );
    final to = _blockBadgeCenter(layout, block, targetR, targetC, 0);
    if ((to - from).distance > 6) {
      final arrowPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(from, to, arrowPaint);

      final ang = math.atan2(to.dy - from.dy, to.dx - from.dx);
      const headLen = 12.0;
      canvas.drawLine(
        to,
        Offset(
          to.dx - headLen * math.cos(ang - 0.55),
          to.dy - headLen * math.sin(ang - 0.55),
        ),
        arrowPaint,
      );
      canvas.drawLine(
        to,
        Offset(
          to.dx - headLen * math.cos(ang + 0.55),
          to.dy - headLen * math.sin(ang + 0.55),
        ),
        arrowPaint,
      );
    }
  }

  void _drawParticles(Canvas canvas, List<PrismParticle> particles) {
    for (final p in particles) {
      final alpha = p.life.clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: alpha);
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      final s = p.size * (0.4 + 0.6 * alpha);
      if (p.shapeType == 2) {
        canvas.drawCircle(Offset.zero, s * 0.55, paint);
      } else {
        if (p.shapeType == 1) canvas.rotate(math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: s, height: s),
            Radius.circular(s * 0.2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  void _drawBanners(Canvas canvas, List<FloatingBanner> banners) {
    for (final b in banners) {
      final alpha = b.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: b.text,
          style: TextStyle(
            fontFamily: 'Outfit',
            color: b.color.withValues(alpha: alpha),
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.35 * alpha),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(b.x - tp.width / 2, b.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant PrismBoardPainter oldDelegate) => true;
}
