import 'dart:collection';
import 'dart:math' as math;
import 'models.dart';

class ExitResult {
  final BoardState newState;
  final PrismBlock exitedBlock;
  final ExitGate gate;
  final bool peeledShellOnly;
  final List<String> crackedIceBlockIds;
  final List<String> unlockedBlockIds;

  const ExitResult({
    required this.newState,
    required this.exitedBlock,
    required this.gate,
    required this.peeledShellOnly,
    required this.crackedIceBlockIds,
    required this.unlockedBlockIds,
  });
}

class DragStepResult {
  final double floatR;
  final double floatC;
  final ExitGate? triggeredExitGate;
  final bool bumped;

  const DragStepResult({
    required this.floatR,
    required this.floatC,
    this.triggeredExitGate,
    this.bumped = false,
  });
}

/// Result of discrete Tetris-style cell-by-cell stepping along the integer grid.
class CellStepResult {
  final GridPos anchor;
  final int stepsMoved;
  final ExitGate? triggeredExitGate;
  final bool bumped;

  const CellStepResult({
    required this.anchor,
    this.stepsMoved = 0,
    this.triggeredExitGate,
    this.bumped = false,
  });
}

class BoardLogic {
  /// Builds an occupancy map from cell -> blockId, excluding [ignoreBlockId].
  static Map<GridPos, String> buildOccupancy(
    BoardState state, {
    String? ignoreBlockId,
  }) {
    final map = <GridPos, String>{};
    for (final b in state.blocks) {
      if (b.id == ignoreBlockId) continue;
      for (final cell in b.cells) {
        map[cell] = b.id;
      }
    }
    return map;
  }

  /// Checks whether [block] can legally sit at integer anchor ([r], [c]).
  static bool canPlaceAt(
    BoardState state,
    PrismBlock block,
    int r,
    int c, {
    Map<GridPos, String>? occupancy,
  }) {
    final occ = occupancy ?? buildOccupancy(state, ignoreBlockId: block.id);
    for (final offset in block.shape) {
      final nr = r + offset.r;
      final nc = c + offset.c;
      if (nr < 0 || nr >= state.rows || nc < 0 || nc >= state.cols) {
        return false;
      }
      final pos = GridPos(nr, nc);
      if (state.walls.contains(pos)) return false;
      if (occ.containsKey(pos)) return false;
    }
    return true;
  }

  /// Checks whether [block] at floating coordinates ([fr], [fc]) collides with
  /// walls, board bounds, or other blocks using continuous AABB overlap on each cell.
  static bool canPlaceContinuous(
    BoardState state,
    PrismBlock block,
    double fr,
    double fc, {
    Map<GridPos, String>? occupancy,
  }) {
    const eps = 1e-3;
    final occ = occupancy ?? buildOccupancy(state, ignoreBlockId: block.id);

    for (final offset in block.shape) {
      final cellR = fr + offset.r;
      final cellC = fc + offset.c;

      if (cellR < -eps ||
          cellC < -eps ||
          cellR + 1.0 > state.rows + eps ||
          cellC + 1.0 > state.cols + eps) {
        return false;
      }

      final minR = (cellR + eps).floor();
      final maxR = (cellR + 1.0 - eps).floor();
      final minC = (cellC + eps).floor();
      final maxC = (cellC + 1.0 - eps).floor();

      for (int rr = minR; rr <= maxR; rr++) {
        for (int cc = minC; cc <= maxC; cc++) {
          if (rr < 0 || rr >= state.rows || cc < 0 || cc >= state.cols) {
            return false;
          }
          final pos = GridPos(rr, cc);
          if (state.walls.contains(pos) || occ.containsKey(pos)) {
            return false;
          }
        }
      }
    }
    return true;
  }

  /// Checks if [block] at integer anchor [anchor] can slide straight out through
  /// a matching gate on [side] with no obstacles in its exit corridor.
  static ExitGate? findMatchingExitGate(
    BoardState state,
    PrismBlock block,
    GridPos anchor,
    GateSide side, {
    Map<GridPos, String>? occupancy,
  }) {
    if (!block.canMove) return null;
    if (block.axis == AxisConstraint.horizontalOnly &&
        (side == GateSide.top || side == GateSide.bottom)) {
      return null;
    }
    if (block.axis == AxisConstraint.verticalOnly &&
        (side == GateSide.left || side == GateSide.right)) {
      return null;
    }

    final occ = occupancy ?? buildOccupancy(state, ignoreBlockId: block.id);
    final blockCells = <GridPos>{
      for (final o in block.shape) GridPos(anchor.r + o.r, anchor.c + o.c),
    };

    for (final gate in state.gates) {
      if (gate.side != side || gate.color != block.color) continue;

      bool fitsAndClear = true;
      for (final cell in blockCells) {
        switch (side) {
          case GateSide.top:
            if (cell.c < gate.start || cell.c >= gate.endExclusive) {
              fitsAndClear = false;
            } else {
              for (int rr = cell.r - 1; rr >= 0; rr--) {
                final p = GridPos(rr, cell.c);
                if (!blockCells.contains(p) &&
                    (state.walls.contains(p) || occ.containsKey(p))) {
                  fitsAndClear = false;
                  break;
                }
              }
            }
          case GateSide.bottom:
            if (cell.c < gate.start || cell.c >= gate.endExclusive) {
              fitsAndClear = false;
            } else {
              for (int rr = cell.r + 1; rr < state.rows; rr++) {
                final p = GridPos(rr, cell.c);
                if (!blockCells.contains(p) &&
                    (state.walls.contains(p) || occ.containsKey(p))) {
                  fitsAndClear = false;
                  break;
                }
              }
            }
          case GateSide.left:
            if (cell.r < gate.start || cell.r >= gate.endExclusive) {
              fitsAndClear = false;
            } else {
              for (int cc = cell.c - 1; cc >= 0; cc--) {
                final p = GridPos(cell.r, cc);
                if (!blockCells.contains(p) &&
                    (state.walls.contains(p) || occ.containsKey(p))) {
                  fitsAndClear = false;
                  break;
                }
              }
            }
          case GateSide.right:
            if (cell.r < gate.start || cell.r >= gate.endExclusive) {
              fitsAndClear = false;
            } else {
              for (int cc = cell.c + 1; cc < state.cols; cc++) {
                final p = GridPos(cell.r, cc);
                if (!blockCells.contains(p) &&
                    (state.walls.contains(p) || occ.containsKey(p))) {
                  fitsAndClear = false;
                  break;
                }
              }
            }
        }
        if (!fitsAndClear) break;
      }

      if (fitsAndClear) return gate;
    }

    return null;
  }

  /// Checks if [block] is directly flush against [side] border at [anchor].
  static bool isFlushAgainstSide(
    BoardState state,
    PrismBlock block,
    GridPos anchor,
    GateSide side,
  ) {
    switch (side) {
      case GateSide.top:
        return anchor.r == 0;
      case GateSide.bottom:
        return anchor.r + block.height == state.rows;
      case GateSide.left:
        return anchor.c == 0;
      case GateSide.right:
        return anchor.c + block.width == state.cols;
    }
  }

  /// Advances a continuous drag smoothly with fine sub-stepping, flush wall
  /// clamping, monotonic BFS corner-path steering around tight 1-cell bends
  /// (never ping-ponging at inside corners), and magnetic gate exit detection.
  static DragStepResult stepDrag({
    required BoardState state,
    required PrismBlock block,
    required double currentR,
    required double currentC,
    required double deltaR,
    required double deltaC,
  }) {
    if (!block.canMove) {
      return DragStepResult(floatR: currentR, floatC: currentC, bumped: true);
    }

    final dr = block.axis == AxisConstraint.horizontalOnly ? 0.0 : deltaR;
    final dc = block.axis == AxisConstraint.verticalOnly ? 0.0 : deltaC;

    final targetR = currentR + dr;
    final targetC = currentC + dc;

    final occ = buildOccupancy(state, ignoreBlockId: block.id);
    final dist = math.max(dr.abs(), dc.abs());
    if (dist < 1e-6) {
      return DragStepResult(floatR: currentR, floatC: currentC);
    }

    const maxStep = 0.08;
    // Allow extra budget when gliding around a corner so diagonal drags feel instant
    final steps = math.max(1, ((dr.abs() + dc.abs()) / maxStep).ceil() + 8);

    double r = currentR;
    double c = currentC;
    bool bumped = false;

    // Lazily computed shortest integer path when a corner/obstacle is encountered.
    // Following a single monotonic path eliminates inside-corner ping-pong forever!
    List<GridPos>? bfsPath;
    int bfsIndex = 0;
    bool bfsComputed = false;

    void ensureBfsPath() {
      if (bfsComputed) return;
      bfsComputed = true;
      bfsPath = _computeGuidedPath(
        state: state,
        block: block,
        r: r,
        c: c,
        targetR: targetR,
        targetC: targetC,
        occ: occ,
      );
      bfsIndex = 0;
    }

    for (int i = 0; i < steps; i++) {
      final remR = targetR - r;
      final remC = targetC - c;
      if (remR.abs() < 1e-5 && remC.abs() < 1e-5) break;

      // If we are actively steering along a verified BFS corridor path, follow it
      // smoothly waypoint-by-waypoint until we reach its goal!
      if (bfsPath != null && bfsIndex < bfsPath!.length) {
        final advanced = _advanceAlongPath(
          state: state,
          block: block,
          r: r,
          c: c,
          path: bfsPath!,
          index: bfsIndex,
          maxStep: maxStep,
          occ: occ,
        );
        if (advanced != null) {
          r = advanced.$1;
          c = advanced.$2;
          bfsIndex = advanced.$3;
          bumped = false;

          final midExit = _tryEdgeTargetGateExit(
            state: state,
            block: block,
            r: r,
            c: c,
            targetR: targetR,
            targetC: targetC,
            occ: occ,
          );
          if (midExit != null) return midExit;
          continue;
        } else {
          bfsPath = null;
        }
      }

      final stepR = remR.clamp(-maxStep, maxStep);
      final stepC = remC.clamp(-maxStep, maxStep);

      // Fast path: if full diagonal/direct step is clear, take it smoothly!
      if (canPlaceContinuous(state, block, r + stepR, c + stepC,
          occupancy: occ)) {
        r += stepR;
        c += stepC;
        continue;
      }

      // Obstacle hit! First check if we are pressing directly into a matching gate!
      if (stepC.abs() > 1e-6) {
        final gateHit = _tryHorizontalGateExit(
          state: state,
          block: block,
          r: r,
          c: c,
          dirC: stepC,
          occ: occ,
        );
        if (gateHit != null) return gateHit;
      }
      if (stepR.abs() > 1e-6) {
        final gateHit = _tryVerticalGateExit(
          state: state,
          block: block,
          r: r,
          c: c,
          dirR: stepR,
          occ: occ,
        );
        if (gateHit != null) return gateHit;
      }

      // Compute BFS corridor path around corners BEFORE attempting local axis slides
      // that could accidentally slip into dead-end pockets or ping-pong at corners!
      ensureBfsPath();
      if (bfsPath != null && bfsIndex < bfsPath!.length) {
        final advanced = _advanceAlongPath(
          state: state,
          block: block,
          r: r,
          c: c,
          path: bfsPath!,
          index: bfsIndex,
          maxStep: maxStep,
          occ: occ,
        );
        if (advanced != null) {
          r = advanced.$1;
          c = advanced.$2;
          bfsIndex = advanced.$3;
          bumped = false;

          final midExit = _tryEdgeTargetGateExit(
            state: state,
            block: block,
            r: r,
            c: c,
            targetR: targetR,
            targetC: targetC,
            occ: occ,
          );
          if (midExit != null) return midExit;
          continue;
        }
      }

      // Fallback: slide along whichever single axis is clear (sliding along a flat wall)
      final prevR = r;
      final prevC = c;
      final verticalFirst = remR.abs() > remC.abs();

      void tryH() {
        if (stepC.abs() <= 1e-6) return;
        if (canPlaceContinuous(state, block, r, c + stepC, occupancy: occ)) {
          c += stepC;
        } else {
          final flushC = stepC > 0 ? c.ceilToDouble() : c.floorToDouble();
          if ((flushC - c).abs() > 1e-5 &&
              (flushC - c).abs() <= stepC.abs() + 0.15 &&
              canPlaceContinuous(state, block, r, flushC, occupancy: occ)) {
            c = flushC;
          } else {
            bumped = true;
          }
        }
      }

      void tryV() {
        if (stepR.abs() <= 1e-6) return;
        if (canPlaceContinuous(state, block, r + stepR, c, occupancy: occ)) {
          r += stepR;
        } else {
          final flushR = stepR > 0 ? r.ceilToDouble() : r.floorToDouble();
          if ((flushR - r).abs() > 1e-5 &&
              (flushR - r).abs() <= stepR.abs() + 0.15 &&
              canPlaceContinuous(state, block, flushR, c, occupancy: occ)) {
            r = flushR;
          } else {
            bumped = true;
          }
        }
      }

      if (verticalFirst) {
        tryV();
        tryH();
      } else {
        tryH();
        tryV();
      }

      if ((r - prevR).abs() + (c - prevC).abs() < 1e-5) {
        final edgeExit = _tryEdgeTargetGateExit(
          state: state,
          block: block,
          r: r,
          c: c,
          targetR: targetR,
          targetC: targetC,
          occ: occ,
        );
        if (edgeExit != null) return edgeExit;
        break;
      }
    }

    // Final magnetic gate check if block reached flush against a gate and target pulls through
    final finalExit = _tryEdgeTargetGateExit(
      state: state,
      block: block,
      r: r,
      c: c,
      targetR: targetR,
      targetC: targetC,
      occ: occ,
    );
    if (finalExit != null) return finalExit;

    return DragStepResult(floatR: r, floatC: c, bumped: bumped);
  }

  static List<double> _sortedLaneCandidates(double pos, double target) {
    final fl = pos.floorToDouble();
    final ce = pos.ceilToDouble();
    if (fl == ce) return [fl];
    final dFl = (pos - fl).abs();
    final dCe = (pos - ce).abs();
    if ((dFl - dCe).abs() < 0.05) {
      return (target - fl).abs() <= (target - ce).abs() ? [fl, ce] : [ce, fl];
    }
    return dFl < dCe ? [fl, ce] : [ce, fl];
  }

  static DragStepResult? _tryHorizontalGateExit({
    required BoardState state,
    required PrismBlock block,
    required double r,
    required double c,
    required double dirC,
    required Map<GridPos, String> occ,
  }) {
    if (dirC < 0 && c <= 0.25) {
      for (final candR in _sortedLaneCandidates(r, r)) {
        if ((candR - r).abs() > 0.48) continue;
        final ri = candR.round();
        final gate = findMatchingExitGate(
          state,
          block,
          GridPos(ri, 0),
          GateSide.left,
          occupancy: occ,
        );
        if (gate != null && canPlaceAt(state, block, ri, 0, occupancy: occ)) {
          return DragStepResult(
            floatR: ri.toDouble(),
            floatC: -0.25,
            triggeredExitGate: gate,
          );
        }
      }
    } else if (dirC > 0 && c + block.width >= state.cols - 0.25) {
      final edgeC = state.cols - block.width;
      for (final candR in _sortedLaneCandidates(r, r)) {
        if ((candR - r).abs() > 0.48) continue;
        final ri = candR.round();
        final gate = findMatchingExitGate(
          state,
          block,
          GridPos(ri, edgeC),
          GateSide.right,
          occupancy: occ,
        );
        if (gate != null &&
            canPlaceAt(state, block, ri, edgeC, occupancy: occ)) {
          return DragStepResult(
            floatR: ri.toDouble(),
            floatC: edgeC + 0.25,
            triggeredExitGate: gate,
          );
        }
      }
    }
    return null;
  }

  static DragStepResult? _tryVerticalGateExit({
    required BoardState state,
    required PrismBlock block,
    required double r,
    required double c,
    required double dirR,
    required Map<GridPos, String> occ,
  }) {
    if (dirR < 0 && r <= 0.25) {
      for (final candC in _sortedLaneCandidates(c, c)) {
        if ((candC - c).abs() > 0.48) continue;
        final ci = candC.round();
        final gate = findMatchingExitGate(
          state,
          block,
          GridPos(0, ci),
          GateSide.top,
          occupancy: occ,
        );
        if (gate != null && canPlaceAt(state, block, 0, ci, occupancy: occ)) {
          return DragStepResult(
            floatR: -0.25,
            floatC: ci.toDouble(),
            triggeredExitGate: gate,
          );
        }
      }
    } else if (dirR > 0 && r + block.height >= state.rows - 0.25) {
      final edgeR = state.rows - block.height;
      for (final candC in _sortedLaneCandidates(c, c)) {
        if ((candC - c).abs() > 0.48) continue;
        final ci = candC.round();
        final gate = findMatchingExitGate(
          state,
          block,
          GridPos(edgeR, ci),
          GateSide.bottom,
          occupancy: occ,
        );
        if (gate != null &&
            canPlaceAt(state, block, edgeR, ci, occupancy: occ)) {
          return DragStepResult(
            floatR: edgeR + 0.25,
            floatC: ci.toDouble(),
            triggeredExitGate: gate,
          );
        }
      }
    }
    return null;
  }

  static DragStepResult? _tryEdgeTargetGateExit({
    required BoardState state,
    required PrismBlock block,
    required double r,
    required double c,
    required double targetR,
    required double targetC,
    required Map<GridPos, String> occ,
  }) {
    if (targetC < -0.15 && c <= 0.20) {
      final hit = _tryHorizontalGateExit(
        state: state,
        block: block,
        r: r,
        c: c,
        dirC: -1,
        occ: occ,
      );
      if (hit != null) return hit;
    }
    if (targetC + block.width > state.cols + 0.15 &&
        c + block.width >= state.cols - 0.20) {
      final hit = _tryHorizontalGateExit(
        state: state,
        block: block,
        r: r,
        c: c,
        dirC: 1,
        occ: occ,
      );
      if (hit != null) return hit;
    }
    if (targetR < -0.15 && r <= 0.20) {
      final hit = _tryVerticalGateExit(
        state: state,
        block: block,
        r: r,
        c: c,
        dirR: -1,
        occ: occ,
      );
      if (hit != null) return hit;
    }
    if (targetR + block.height > state.rows + 0.15 &&
        r + block.height >= state.rows - 0.20) {
      final hit = _tryVerticalGateExit(
        state: state,
        block: block,
        r: r,
        c: c,
        dirR: 1,
        occ: occ,
      );
      if (hit != null) return hit;
    }
    return null;
  }

  /// Computes the shortest integer waypoint path [startAnchor, ..., bestGoal]
  /// when a block encounters a corner/obstacle while heading toward (targetR, targetC).
  static List<GridPos>? _computeGuidedPath({
    required BoardState state,
    required PrismBlock block,
    required double r,
    required double c,
    required double targetR,
    required double targetC,
    required Map<GridPos, String> occ,
  }) {
    // Pick the nearest valid integer anchor reachable cleanly from (r, c)
    final rawCandidates = <GridPos>{
      GridPos(r.round(), c.round()),
      GridPos(r.floor(), c.floor()),
      GridPos(r.floor(), c.ceil()),
      GridPos(r.ceil(), c.floor()),
      GridPos(r.ceil(), c.ceil()),
    };
    GridPos? startAnchor;
    double bestStartDist = double.infinity;
    for (final cand in rawCandidates) {
      if (!canPlaceAt(state, block, cand.r, cand.c, occupancy: occ)) continue;
      final d = math.sqrt(
        (cand.r - r) * (cand.r - r) + (cand.c - c) * (cand.c - c),
      );
      if (d < bestStartDist) {
        bestStartDist = d;
        startAnchor = cand;
      }
    }
    if (startAnchor == null) return null;

    final dirs = <GridPos>[
      if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, -1),
      if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, 1),
      if (block.axis != AxisConstraint.horizontalOnly) const GridPos(-1, 0),
      if (block.axis != AxisConstraint.horizontalOnly) const GridPos(1, 0),
    ];

    final parent = <GridPos, GridPos?>{startAnchor: null};
    final depth = <GridPos, int>{startAnchor: 0};
    final queue = Queue<GridPos>()..add(startAnchor);

    final clampedTargetR =
        targetR.clamp(0.0, (state.rows - block.height).toDouble());
    final clampedTargetC =
        targetC.clamp(0.0, (state.cols - block.width).toDouble());

    double distToTarget(double pr, double pc) {
      final dr = pr - clampedTargetR;
      final dc = pc - clampedTargetC;
      return math.sqrt(dr * dr + dc * dc);
    }

    final currDist = distToTarget(r, c);
    final startDist = distToTarget(
      startAnchor.r.toDouble(),
      startAnchor.c.toDouble(),
    );

    GridPos bestGoal = startAnchor;
    double bestGoalDist = startDist;
    int bestGoalDepth = 0;

    while (queue.isNotEmpty) {
      final curr = queue.removeFirst();
      final currDepth = depth[curr]!;
      if (currDepth >= 12) continue;

      for (final d in dirs) {
        final next = curr + d;
        if (parent.containsKey(next)) continue;
        if (!canPlaceAt(state, block, next.r, next.c, occupancy: occ)) continue;
        parent[next] = curr;
        depth[next] = currDepth + 1;
        queue.add(next);

        final nd = distToTarget(next.r.toDouble(), next.c.toDouble());
        if (nd < bestGoalDist - 1e-4 ||
            ((nd - bestGoalDist).abs() <= 1e-4 &&
                currDepth + 1 < bestGoalDepth)) {
          bestGoalDist = nd;
          bestGoal = next;
          bestGoalDepth = currDepth + 1;
        }
      }
    }

    // Require genuine progress toward target so solid dead-end walls still feel solid
    if (bestGoal == startAnchor || bestGoalDist > currDist - 0.08) {
      return null;
    }

    // Reconstruct path [startAnchor, ..., bestGoal]
    final rev = <GridPos>[];
    GridPos? cur = bestGoal;
    while (cur != null) {
      rev.add(cur);
      cur = parent[cur];
    }
    final path = rev.reversed.toList(growable: false);
    if (path.length < 2) return null;

    // Guard against wild full-board reverse detours when pushing straight into a wall
    final firstStep = path[1];
    if (distToTarget(firstStep.r.toDouble(), firstStep.c.toDouble()) >
        currDist + 1.35) {
      return null;
    }

    return path;
  }

  /// Smoothly advances floating (r, c) along the integer corridor [path].
  static (double, double, int)? _advanceAlongPath({
    required BoardState state,
    required PrismBlock block,
    required double r,
    required double c,
    required List<GridPos> path,
    required int index,
    required double maxStep,
    required Map<GridPos, String> occ,
  }) {
    int idx = index;
    // Skip any waypoints already reached
    while (idx < path.length &&
        (path[idx].r - r).abs() <= 0.015 &&
        (path[idx].c - c).abs() <= 0.015) {
      r = path[idx].r.toDouble();
      c = path[idx].c.toDouble();
      idx++;
    }
    if (idx >= path.length) return null;

    final wp = path[idx];
    final dr = wp.r.toDouble() - r;
    final dc = wp.c.toDouble() - c;

    double nr = r;
    double nc = c;

    // If aligned on one axis, step straight along the other; otherwise align first
    if (dr.abs() <= 0.015) {
      nr = wp.r.toDouble();
      final stepC = dc.clamp(-maxStep, maxStep);
      if (canPlaceContinuous(state, block, nr, nc + stepC, occupancy: occ)) {
        nc += stepC;
      } else {
        return null;
      }
    } else if (dc.abs() <= 0.015) {
      nc = wp.c.toDouble();
      final stepR = dr.clamp(-maxStep, maxStep);
      if (canPlaceContinuous(state, block, nr + stepR, nc, occupancy: occ)) {
        nr += stepR;
      } else {
        return null;
      }
    } else {
      // Align onto whichever axis can move cleanly toward wp
      final stepR = dr.clamp(-maxStep, maxStep);
      final stepC = dc.clamp(-maxStep, maxStep);
      if (canPlaceContinuous(state, block, nr + stepR, nc + stepC,
          occupancy: occ)) {
        nr += stepR;
        nc += stepC;
      } else if (dr.abs() <= dc.abs() &&
          canPlaceContinuous(state, block, nr + stepR, nc, occupancy: occ)) {
        nr += stepR;
      } else if (canPlaceContinuous(state, block, nr, nc + stepC,
          occupancy: occ)) {
        nc += stepC;
      } else if (canPlaceContinuous(state, block, nr + stepR, nc,
          occupancy: occ)) {
        nr += stepR;
      } else {
        return null;
      }
    }

    if ((wp.r - nr).abs() <= 0.015 && (wp.c - nc).abs() <= 0.015) {
      nr = wp.r.toDouble();
      nc = wp.c.toDouble();
      idx++;
    }

    if ((nr - r).abs() + (nc - c).abs() < 1e-5) return null;
    return (nr, nc, idx);
  }

  /// Applies moving [blockId] to a new valid integer anchor [newAnchor].
  static BoardState applyMove(
    BoardState state,
    String blockId,
    GridPos newAnchor,
  ) {
    final oldBlock = state.blockById(blockId);
    if (oldBlock == null || oldBlock.anchor == newAnchor) return state;

    final updatedBlocks = state.blocks.map((b) {
      if (b.id == blockId) return b.copyWith(anchor: newAnchor);
      return b;
    }).toList(growable: false);

    return state.copyWith(
      blocks: updatedBlocks,
      moves: state.moves + 1,
    );
  }

  /// Applies exiting [blockId] through [gate] (handles shell peeling, ice melting,
  /// key unlocking, and shifting gates).
  static ExitResult applyExit(
    BoardState state,
    String blockId,
    ExitGate gate, {
    GridPos? finalAnchorBeforeExit,
  }) {
    final target = state.blockById(blockId)!;
    final peeledShellOnly = target.innerColor != null;
    final crackedIds = <String>[];
    final unlockedIds = <String>[];

    final newBlocks = <PrismBlock>[];
    for (final b in state.blocks) {
      if (b.id == blockId) {
        if (peeledShellOnly) {
          // Peel outer shell; inner color block stays at the edge!
          newBlocks.add(b.copyWith(
            color: b.innerColor!,
            clearInnerColor: true,
            anchor: finalAnchorBeforeExit ?? b.anchor,
            isKey: false,
          ));
        }
        continue;
      }

      var updated = b;
      if (updated.iceCount > 0) {
        updated = updated.copyWith(iceCount: updated.iceCount - 1);
        crackedIds.add(updated.id);
      }
      if (target.isKey && updated.isLocked) {
        updated = updated.copyWith(isLocked: false);
        unlockedIds.add(updated.id);
      }
      newBlocks.add(updated);
    }

    final newGates = state.gates.map((g) {
      if (g.id == gate.id) return g.advanceCycle();
      return g;
    }).toList(growable: false);

    return ExitResult(
      newState: state.copyWith(
        blocks: newBlocks,
        gates: newGates,
        moves: state.moves + 1,
      ),
      exitedBlock: target,
      gate: gate,
      peeledShellOnly: peeledShellOnly,
      crackedIceBlockIds: crackedIds,
      unlockedBlockIds: unlockedIds,
    );
  }

  /// Booster: Prism Hammer — shatters any block instantly (unlocks key/melts ice too!).
  static BoardState applyHammer(BoardState state, String blockId) {
    final target = state.blockById(blockId);
    if (target == null) return state;

    final newBlocks = <PrismBlock>[];
    for (final b in state.blocks) {
      if (b.id == blockId) continue;
      var updated = b;
      if (updated.iceCount > 0) {
        updated = updated.copyWith(iceCount: updated.iceCount - 1);
      }
      if (target.isKey && updated.isLocked) {
        updated = updated.copyWith(isLocked: false);
      }
      newBlocks.add(updated);
    }

    return state.copyWith(blocks: newBlocks);
  }

  /// Computes all integer anchor positions reachable by sliding [block]
  /// continuously without moving any other blocks (BFS over single-block moves).
  static Set<GridPos> reachableAnchors(BoardState state, PrismBlock block) {
    if (!block.canMove) return {block.anchor};

    final occ = buildOccupancy(state, ignoreBlockId: block.id);
    final visited = <GridPos>{block.anchor};
    final queue = Queue<GridPos>()..add(block.anchor);

    final dirs = <GridPos>[
      if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, -1),
      if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, 1),
      if (block.axis != AxisConstraint.horizontalOnly) const GridPos(-1, 0),
      if (block.axis != AxisConstraint.horizontalOnly) const GridPos(1, 0),
    ];

    while (queue.isNotEmpty) {
      final curr = queue.removeFirst();
      for (final d in dirs) {
        final next = curr + d;
        if (visited.contains(next)) continue;
        if (canPlaceAt(state, block, next.r, next.c, occupancy: occ)) {
          visited.add(next);
          queue.add(next);
        }
      }
    }
    return visited;
  }

  /// Discrete Tetris-style cell-by-cell stepping engine!
  /// Advances [block] strictly 1 integer grid cell at a time toward the user's
  /// finger target ([desiredR], [desiredC]), with crisp corner-bend pathing and
  /// instant edge gate exit detection. Never leaves blocks half-stuck on corners!
  static CellStepResult stepCellGrid({
    required BoardState state,
    required PrismBlock block,
    required GridPos currentAnchor,
    required double desiredR,
    required double desiredC,
  }) {
    if (!block.canMove) {
      return CellStepResult(anchor: currentAnchor, bumped: true);
    }

    final occ = buildOccupancy(state, ignoreBlockId: block.id);
    GridPos curr = currentAnchor;
    int stepsMoved = 0;
    bool bumped = false;

    const double stepThreshold = 0.48;
    const double exitThreshold = 0.42;

    for (int iter = 0; iter < 6; iter++) {
      final dr = block.axis == AxisConstraint.horizontalOnly
          ? 0.0
          : (desiredR - curr.r);
      final dc = block.axis == AxisConstraint.verticalOnly
          ? 0.0
          : (desiredC - curr.c);

      // 1. Check matching exit gate push when flush against a board edge!
      if (dr <= -exitThreshold &&
          isFlushAgainstSide(state, block, curr, GateSide.top)) {
        final gate = findMatchingExitGate(
            state, block, curr, GateSide.top, occupancy: occ);
        if (gate != null) {
          return CellStepResult(
            anchor: curr,
            stepsMoved: stepsMoved,
            triggeredExitGate: gate,
          );
        }
      }
      if (dr >= exitThreshold &&
          isFlushAgainstSide(state, block, curr, GateSide.bottom)) {
        final gate = findMatchingExitGate(
            state, block, curr, GateSide.bottom, occupancy: occ);
        if (gate != null) {
          return CellStepResult(
            anchor: curr,
            stepsMoved: stepsMoved,
            triggeredExitGate: gate,
          );
        }
      }
      if (dc <= -exitThreshold &&
          isFlushAgainstSide(state, block, curr, GateSide.left)) {
        final gate = findMatchingExitGate(
            state, block, curr, GateSide.left, occupancy: occ);
        if (gate != null) {
          return CellStepResult(
            anchor: curr,
            stepsMoved: stepsMoved,
            triggeredExitGate: gate,
          );
        }
      }
      if (dc >= exitThreshold &&
          isFlushAgainstSide(state, block, curr, GateSide.right)) {
        final gate = findMatchingExitGate(
            state, block, curr, GateSide.right, occupancy: occ);
        if (gate != null) {
          return CellStepResult(
            anchor: curr,
            stepsMoved: stepsMoved,
            triggeredExitGate: gate,
          );
        }
      }

      // 2. Build prioritized orthogonal 1-cell step candidates
      final candidates = <GridPos>[];
      final wantR = dr.abs() >= stepThreshold ? (dr > 0 ? 1 : -1) : 0;
      final wantC = dc.abs() >= stepThreshold ? (dc > 0 ? 1 : -1) : 0;
      if (wantR == 0 && wantC == 0) break;

      if (dr.abs() >= dc.abs()) {
        if (wantR != 0) candidates.add(GridPos(curr.r + wantR, curr.c));
        if (wantC != 0) candidates.add(GridPos(curr.r, curr.c + wantC));
      } else {
        if (wantC != 0) candidates.add(GridPos(curr.r, curr.c + wantC));
        if (wantR != 0) candidates.add(GridPos(curr.r + wantR, curr.c));
      }

      bool stepped = false;
      for (final cand in candidates) {
        if (canPlaceAt(state, block, cand.r, cand.c, occupancy: occ)) {
          curr = cand;
          stepsMoved++;
          stepped = true;
          break;
        }
      }
      if (stepped) continue;

      // 3. Smart 1-cell BFS corner assist when turning around tight 1-cell bends!
      if (math.max(dr.abs(), dc.abs()) >= 0.68) {
        final path = _computeGuidedPath(
          state: state,
          block: block,
          r: curr.r.toDouble(),
          c: curr.c.toDouble(),
          targetR: desiredR,
          targetC: desiredC,
          occ: occ,
        );
        if (path != null && path.isNotEmpty) {
          final nextCell = path.first;
          final manhattan =
              (nextCell.r - curr.r).abs() + (nextCell.c - curr.c).abs();
          if (manhattan == 1 &&
              canPlaceAt(state, block, nextCell.r, nextCell.c, occupancy: occ)) {
            curr = nextCell;
            stepsMoved++;
            continue;
          }
        }
      }

      if (math.max(dr.abs(), dc.abs()) >= 0.58) {
        bumped = true;
      }
      break;
    }

    return CellStepResult(
      anchor: curr,
      stepsMoved: stepsMoved,
      bumped: bumped,
    );
  }
}
