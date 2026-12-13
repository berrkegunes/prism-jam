import 'dart:collection';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_jam/engine/board_logic.dart';
import 'package:prism_jam/engine/level_generator.dart';
import 'package:prism_jam/engine/models.dart';
import 'package:prism_jam/engine/solver.dart';

void main() {
  test('Full 750/750 campaign audit: geometry, solvability & real stepDrag playback',
      () async {
    final raw = File('assets/levels/campaign_750.json').readAsStringSync();
    await LevelRepository.loadCampaign(rawJsonOverride: raw);

    int solvedCount = 0;
    int totalMovesSimulated = 0;
    int totalExitsSimulated = 0;
    final failedLevels = <String>[];

    for (int lv = 1; lv <= 750; lv++) {
      final level = LevelRepository.getLevel(lv);
      var state = BoardState.fromLevel(level);

      // 1. Bounds & overlap check
      final occ = <GridPos>{...state.walls};
      for (final b in state.blocks) {
        for (final cell in b.cells) {
          if (cell.r < 0 ||
              cell.r >= state.rows ||
              cell.c < 0 ||
              cell.c >= state.cols ||
              !occ.add(cell)) {
            failedLevels.add('Lv $lv: invalid layout on ${b.id} at $cell');
          }
        }
      }

      // 2. Full A* solver verification
      final res = PrismSolver.solve(state, maxStates: 20000);
      if (!res.solvable) {
        failedLevels.add('Lv $lv: UNSOLVABLE within 20000 states');
        continue;
      }
      solvedCount++;

      // 3. Play back EVERY SINGLE MOVE through BoardLogic.stepDrag!
      for (int mIdx = 0; mIdx < res.moves.length; mIdx++) {
        final move = res.moves[mIdx];
        final block = state.blockById(move.blockId);
        if (block == null) {
          failedLevels.add('Lv $lv move $mIdx: missing block ${move.blockId}');
          break;
        }

        // Build a realistic human finger trajectory: find shortest open corridor,
        // then simplify to corner/turn waypoints (so the simulated finger cuts
        // corners diagonally + wobbles ±0.18 cells like a real human thumb!).
        final corridor = _findCorridorPath(state, block, move.targetAnchor);
        if (corridor == null) {
          failedLevels.add(
              'Lv $lv move $mIdx (${block.id}): target ${move.targetAnchor} unreachable from ${block.anchor}');
          break;
        }

        // Keep only start, turns (corners), and end so we test real corner-cutting drags!
        final waypoints = <(double, double)>[];
        for (int wi = 0; wi < corridor.length; wi++) {
          final isEnd = wi == 0 || wi == corridor.length - 1;
          final isTurn = !isEnd &&
              ((corridor[wi].r - corridor[wi - 1].r) !=
                      (corridor[wi + 1].r - corridor[wi].r) ||
                  (corridor[wi].c - corridor[wi - 1].c) !=
                      (corridor[wi + 1].c - corridor[wi].c));
          if (isEnd || isTurn) {
            waypoints.add((corridor[wi].r.toDouble(), corridor[wi].c.toDouble()));
          }
        }

        if (move.isExit) {
          var (er, ec) = waypoints.last;
          switch (move.exitGate!.side) {
            case GateSide.top:
              er = -0.6;
            case GateSide.bottom:
              er = (state.rows - block.height) + 0.6;
            case GateSide.left:
              ec = -0.6;
            case GateSide.right:
              ec = (state.cols - block.width) + 0.6;
          }
          waypoints.add((er, ec));
        }

        double r = block.anchor.r.toDouble();
        double c = block.anchor.c.toDouble();
        ExitGate? triggeredGate;

        for (int seg = 1; seg < waypoints.length && triggeredGate == null; seg++) {
          final (sr, sc) = waypoints[seg - 1];
          final (tr, tc) = waypoints[seg];
          const segFrames = 8;
          for (int f = 1; f <= segFrames; f++) {
            final t = f / segFrames;
            final wobble = (f < segFrames - 1) ? (f.isEven ? 0.16 : -0.16) : 0.0;
            final rawFingerR =
                sr + (tr - sr) * t + ((tr - sr).abs() < 0.01 ? wobble : 0.0);
            final rawFingerC =
                sc + (tc - sc) * t + ((tc - sc).abs() < 0.01 ? wobble : 0.0);
            // For non-exit moves, keep wobble inside the board so we don't intentionally push out of an edge gate
            final fingerR = move.isExit
                ? rawFingerR
                : rawFingerR.clamp(0.0, (state.rows - block.height).toDouble());
            final fingerC = move.isExit
                ? rawFingerC
                : rawFingerC.clamp(0.0, (state.cols - block.width).toDouble());

            final step = BoardLogic.stepDrag(
              state: state,
              block: block,
              currentR: r,
              currentC: c,
              deltaR: fingerR - r,
              deltaC: fingerC - c,
            );
            r = step.floatR;
            c = step.floatC;
            if (step.triggeredExitGate != null) {
              triggeredGate = step.triggeredExitGate;
              break;
            }
          }
        }

        if (move.isExit) {
          if (triggeredGate == null) {
            failedLevels.add(
                'Lv $lv move $mIdx (${block.id}): drag failed to trigger exit on ${move.exitGate!.side} (ended at ${r.toStringAsFixed(2)},${c.toStringAsFixed(2)}, target=${move.targetAnchor})');
            break;
          }
          totalExitsSimulated++;
          final exitRes = BoardLogic.applyExit(
            state,
            block.id,
            triggeredGate,
            finalAnchorBeforeExit: move.targetAnchor,
          );
          state = exitRes.newState;
        } else {
          final snappedR = r.round().clamp(0, state.rows - block.height);
          final snappedC = c.round().clamp(0, state.cols - block.width);
          if (GridPos(snappedR, snappedC) != move.targetAnchor) {
            failedLevels.add(
                'Lv $lv move $mIdx (${block.id}): drag snapped to ($snappedR,$snappedC) instead of ${move.targetAnchor}');
            break;
          }
          totalMovesSimulated++;
          state = BoardLogic.applyMove(state, block.id, move.targetAnchor);
        }
      }

      if (!state.isWon && failedLevels.isEmpty) {
        failedLevels.add('Lv $lv: board not won after all moves');
      }
    }

    // ignore: avoid_print
    print(
        'AUDIT COMPLETE: solved=$solvedCount/750, slideMoves=$totalMovesSimulated, exitMoves=$totalExitsSimulated, failures=${failedLevels.length}');
    if (failedLevels.isNotEmpty) {
      // ignore: avoid_print
      print('First 15 failures:\n${failedLevels.take(15).join('\n')}');
    }

    expect(failedLevels, isEmpty,
        reason:
            'Found ${failedLevels.length} failures across 750 levels: ${failedLevels.take(5).join("; ")}');
  });
}

List<GridPos>? _findCorridorPath(
  BoardState state,
  PrismBlock block,
  GridPos goal,
) {
  final occ = BoardLogic.buildOccupancy(state, ignoreBlockId: block.id);
  final dirs = <GridPos>[
    if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, -1),
    if (block.axis != AxisConstraint.verticalOnly) const GridPos(0, 1),
    if (block.axis != AxisConstraint.horizontalOnly) const GridPos(-1, 0),
    if (block.axis != AxisConstraint.horizontalOnly) const GridPos(1, 0),
  ];
  final parent = <GridPos, GridPos?>{block.anchor: null};
  final queue = Queue<GridPos>()..add(block.anchor);
  while (queue.isNotEmpty) {
    final curr = queue.removeFirst();
    if (curr == goal) {
      final path = <GridPos>[];
      GridPos? p = curr;
      while (p != null) {
        path.add(p);
        p = parent[p];
      }
      return path.reversed.toList();
    }
    for (final d in dirs) {
      final next = curr + d;
      if (parent.containsKey(next)) continue;
      if (BoardLogic.canPlaceAt(state, block, next.r, next.c, occupancy: occ)) {
        parent[next] = curr;
        queue.add(next);
      }
    }
  }
  return null;
}
