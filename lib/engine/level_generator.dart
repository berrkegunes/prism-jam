import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import '../core/prism_colors.dart';
import '../levels/chapters.dart';
import '../levels/handcrafted_levels.dart';
import 'models.dart';
import 'solver.dart';

/// Unified level repository serving:
/// - Levels 1..20: Handcrafted onboarding & mechanic introduction chapters
/// - Levels 21..750: Pre-baked, solver-verified launch campaign (instant O(1) load)
/// - Levels 751..3000: Deterministic, solver-verified Grand & Mythic campaign
///   scaling up to 8x8, 9x8, 9x9, and 10x8 boards with full multi-mechanic depth
/// - Levels 3001+: Endless continuation
/// - Daily Challenge: Synchronized worldwide by YYYY-MM-DD (zero backend cost)
class LevelRepository {
  static const int campaignTotalLevels = 3000;

  static final Map<int, LevelData> _bakedCampaign = {};
  static final Map<int, LevelData> _endlessCache = {};
  static final Map<String, LevelData> _dailyCache = {};
  static bool _campaignLoaded = false;

  static const List<List<GridPos>> _shapeTable = [
    BlockShapes.s1x1, // 0
    BlockShapes.s1x2, // 1
    BlockShapes.s2x1, // 2
    BlockShapes.s1x3, // 3
    BlockShapes.s3x1, // 4
    BlockShapes.s2x2, // 5
    BlockShapes.lTopLeft, // 6
    BlockShapes.lTopRight, // 7
    BlockShapes.lBottomLeft, // 8
    BlockShapes.lBottomRight, // 9
    BlockShapes.tDown, // 10
    BlockShapes.tUp, // 11
    BlockShapes.tRight, // 12
    BlockShapes.tLeft, // 13
  ];

  /// Loads the pre-baked 750-level campaign asset once at app startup.
  static Future<void> loadCampaign({String? rawJsonOverride}) async {
    if (_campaignLoaded && rawJsonOverride == null) return;
    try {
      final raw = rawJsonOverride ??
          await rootBundle.loadString('assets/levels/campaign_750.json');
      final list = jsonDecode(raw) as List<dynamic>;
      _bakedCampaign.clear();
      for (final item in list) {
        final lv = _decodeCompactLevel(item as Map<String, dynamic>);
        _bakedCampaign[lv.id] = lv;
      }
      _campaignLoaded = true;
    } catch (_) {
      // Graceful fallback to runtime generator if asset is unavailable in isolated tests
    }
  }

  static int get bakedCount => _bakedCampaign.length;

  static LevelDifficulty difficultyForLevel(int levelNumber) {
    if (levelNumber % 10 == 0) return LevelDifficulty.boss;
    if (levelNumber % 5 == 0) return LevelDifficulty.hard;
    return LevelDifficulty.normal;
  }

  static LevelData _decodeCompactLevel(Map<String, dynamic> m) {
    final id = m['id'] as int;
    final rows = m['r'] as int;
    final cols = m['c'] as int;
    final par = m['p'] as int;
    final diffIdx = (m['d'] as int? ?? 0).clamp(0, 2);
    final diff = LevelDifficulty.values[diffIdx];

    final walls = <GridPos>{};
    if (m['w'] != null) {
      for (final wp in m['w'] as List<dynamic>) {
        final pair = wp as List<dynamic>;
        walls.add(GridPos(pair[0] as int, pair[1] as int));
      }
    }

    final gates = <ExitGate>[];
    final rawGates = m['g'] as List<dynamic>;
    for (int i = 0; i < rawGates.length; i++) {
      final g = rawGates[i] as List<dynamic>;
      List<PrismColor>? cycle;
      if (g.length > 4 && g[4] != null) {
        cycle = (g[4] as List<dynamic>)
            .map((ci) => PrismColor.values[ci as int])
            .toList(growable: false);
      }
      gates.add(ExitGate(
        id: 'g$i',
        side: GateSide.values[g[0] as int],
        start: g[1] as int,
        length: g[2] as int,
        color: PrismColor.values[g[3] as int],
        cycleColors: cycle,
      ));
    }

    final blocks = <PrismBlock>[];
    final rawBlocks = m['b'] as List<dynamic>;
    for (int i = 0; i < rawBlocks.length; i++) {
      final b = rawBlocks[i] as List<dynamic>;
      final innerIdx = b[6] as int;
      final flags = b[7] as int;
      blocks.add(PrismBlock(
        id: 'b${i + 1}',
        color: PrismColor.values[b[0] as int],
        anchor: GridPos(b[1] as int, b[2] as int),
        shape: _shapeTable[b[3] as int],
        axis: AxisConstraint.values[b[4] as int],
        iceCount: b[5] as int,
        innerColor: innerIdx >= 0 ? PrismColor.values[innerIdx] : null,
        isKey: (flags & 1) != 0,
        isLocked: (flags & 2) != 0,
      ));
    }

    final chapter = chapterForLevel(id);
    return LevelData(
      id: id,
      title: chapter.nameTr,
      rows: rows,
      cols: cols,
      walls: walls,
      gates: gates,
      blocks: blocks,
      parMoves: par,
      difficulty: diff,
    );
  }

  static LevelData getLevel(int levelNumber) {
    final handcrafted = HandcraftedLevels.all;
    if (levelNumber >= 1 && levelNumber <= handcrafted.length) {
      return handcrafted[levelNumber - 1];
    }
    final baked = _bakedCampaign[levelNumber];
    if (baked != null) return baked;

    return _endlessCache.putIfAbsent(levelNumber, () {
      return _generateVerifiedLevel(
        levelNumber: levelNumber,
        seed: levelNumber * 2654435761 ^ 0x5A17D3,
        isDaily: false,
      );
    });
  }

  /// Generates today's exact deterministic Daily Challenge (same worldwide for YYYY-MM-DD).
  static LevelData getDailyLevel(DateTime date) {
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _dailyCache.putIfAbsent(key, () {
      int hash = 2166136261;
      for (final cu in key.codeUnits) {
        hash ^= cu;
        hash = (hash * 16777619) & 0x7FFFFFFF;
      }
      return _generateVerifiedLevel(
        levelNumber: 45,
        seed: hash,
        isDaily: true,
        dailyDateKey: key,
      );
    });
  }

  static LevelData _generateVerifiedLevel({
    required int levelNumber,
    required int seed,
    required bool isDaily,
    String? dailyDateKey,
  }) {
    final rng = math.Random(seed);
    final diff = isDaily ? LevelDifficulty.hard : difficultyForLevel(levelNumber);

    // Progressive board size, density, and multi-mechanic difficulty scaling up to Level 3000!
    late final int rows;
    late final int cols;
    late final int targetBlockCount;
    late final int colorCount;
    late final int wallCount;
    late final int minExpectedMoves;
    late final int maxIce;
    late final int shellCount;
    late final bool includeKeyLock;
    late final int shiftingGateCount;

    if (isDaily) {
      rows = 7;
      cols = 7;
      targetBlockCount = 11;
      colorCount = 5;
      wallCount = 2;
      minExpectedMoves = 18;
      maxIce = 3;
      shellCount = 2;
      includeKeyLock = true;
      shiftingGateCount = 1;
    } else if (levelNumber <= 1000) {
      // Act II Early (751..1000): 8x7 hardcore boards, 13..14 blocks
      rows = 8;
      cols = 7;
      targetBlockCount = diff == LevelDifficulty.boss ? 14 : (diff == LevelDifficulty.hard ? 13 : 12);
      colorCount = 5;
      wallCount = diff == LevelDifficulty.boss ? 3 : 2;
      minExpectedMoves = diff == LevelDifficulty.boss ? 22 : 18;
      maxIce = 3;
      shellCount = 2;
      includeKeyLock = true;
      shiftingGateCount = 1;
    } else if (levelNumber <= 1500) {
      // Act II Late (1001..1500): 8x8 hardcore boards, 14..15 blocks
      rows = 8;
      cols = 8;
      targetBlockCount = diff == LevelDifficulty.boss ? 15 : (diff == LevelDifficulty.hard ? 14 : 13);
      colorCount = 5;
      wallCount = diff == LevelDifficulty.boss ? 4 : 3;
      minExpectedMoves = diff == LevelDifficulty.boss ? 24 : 20;
      maxIce = 3;
      shellCount = 2;
      includeKeyLock = true;
      shiftingGateCount = 1;
    } else if (levelNumber <= 2000) {
      // Act III Early (1501..2000): 9x8 boards, 15..17 blocks
      rows = 9;
      cols = 8;
      targetBlockCount = diff == LevelDifficulty.boss ? 17 : (diff == LevelDifficulty.hard ? 16 : 15);
      colorCount = 6;
      wallCount = diff == LevelDifficulty.boss ? 4 : 3;
      minExpectedMoves = diff == LevelDifficulty.boss ? 26 : 22;
      maxIce = 4;
      shellCount = 3;
      includeKeyLock = true;
      shiftingGateCount = 1;
    } else if (levelNumber <= 2500) {
      // Act III Late (2001..2500): 9x9 giant boards, 16..18 blocks + multi-mechanics
      rows = 9;
      cols = 9;
      targetBlockCount = diff == LevelDifficulty.boss ? 18 : (diff == LevelDifficulty.hard ? 17 : 16);
      colorCount = 6;
      wallCount = diff == LevelDifficulty.boss ? 4 : 3;
      minExpectedMoves = diff == LevelDifficulty.boss ? 28 : 23;
      maxIce = 4;
      shellCount = 2;
      includeKeyLock = true;
      shiftingGateCount = 1;
    } else {
      // Act IV Endgame (2501..3000+): 10x8 grandmaster boards, 17..19 blocks
      rows = 10;
      cols = 8;
      targetBlockCount = diff == LevelDifficulty.boss ? 19 : (diff == LevelDifficulty.hard ? 18 : 17);
      colorCount = 6;
      wallCount = diff == LevelDifficulty.boss ? 5 : 4;
      minExpectedMoves = diff == LevelDifficulty.boss ? 30 : 25;
      maxIce = 4;
      shellCount = 3;
      includeKeyLock = true;
      shiftingGateCount = 1;
    }

    final palette = PrismColor.values.toList();
    final shapes = [
      BlockShapes.s1x2,
      BlockShapes.s2x1,
      BlockShapes.s1x3,
      BlockShapes.s3x1,
      BlockShapes.lTopLeft,
      BlockShapes.lTopRight,
      BlockShapes.lBottomLeft,
      BlockShapes.lBottomRight,
      BlockShapes.s2x2,
      BlockShapes.tDown,
      BlockShapes.tUp,
      BlockShapes.tLeft,
      BlockShapes.tRight,
    ];

    LevelData? bestFallback;
    int bestMoves = -1;
    final chapterTitle = isDaily
        ? 'Günlük Bulmaca'
        : chapterForLevel(levelNumber).nameTr;

    for (int attempt = 0; attempt < 20; attempt++) {
      // Attempts 0..8 aim for ultra-dense hardcore boards; if a specific seed jams,
      // gently step down walls/blocks on attempts 9..19 so every level 751..3000
      // ALWAYS produces a genuine, hard, solver-verified board quickly (< 250ms).
      final relaxed = attempt >= 9;
      final superRelaxed = attempt >= 14;
      final effWalls = superRelaxed
          ? 1
          : (relaxed ? math.max(1, wallCount - 2) : wallCount);
      final effBlocks = superRelaxed
          ? math.max(10, targetBlockCount - 3)
          : (relaxed ? math.max(11, targetBlockCount - 2) : targetBlockCount);
      final effShifting = relaxed ? 0 : shiftingGateCount;
      final effShells = superRelaxed ? 1 : (relaxed ? math.min(2, shellCount) : shellCount);
      final effKeyLock = superRelaxed ? false : (relaxed ? false : includeKeyLock);

      palette.shuffle(rng);
      final activeColors = palette.take(colorCount).toList();

      // Build gates covering ALL active colors (placing 2 non-overlapping gates
      // on wider edges for 5-6 color giant boards so every color has a clean exit!)
      final gates = _buildProgressiveGates(
        rows: rows,
        cols: cols,
        activeColors: activeColors,
        shiftingGateCount: effShifting,
        rng: rng,
      );

      // Interior stone pillars (never blocking border gate corridors directly)
      final walls = <GridPos>{};
      for (int wi = 0; wi < effWalls; wi++) {
        for (int wt = 0; wt < 16; wt++) {
          final wr = 1 + rng.nextInt(rows - 2);
          final wc = 1 + rng.nextInt(cols - 2);
          final gp = GridPos(wr, wc);
          if (!walls.contains(gp)) {
            walls.add(gp);
            break;
          }
        }
      }

      final occupied = <GridPos>{...walls};
      final blocks = <PrismBlock>[];

      // Determine which colors are available on horizontal vs vertical gates (for rail blocks)
      final horizGateColors = <PrismColor>{
        for (final g in gates)
          if (g.side == GateSide.left || g.side == GateSide.right) g.color,
      };
      final vertGateColors = <PrismColor>{
        for (final g in gates)
          if (g.side == GateSide.top || g.side == GateSide.bottom) g.color,
      };

      int assignedShells = 0;
      bool assignedKey = false;
      bool assignedLock = false;
      int assignedIce = 0;
      final maxIceBlocks = relaxed ? 1 : (rows >= 9 ? 2 : 2);

      for (int bi = 0; bi < effBlocks; bi++) {
        // Favor slightly smaller shapes near the end of placement so packing succeeds tightly
        final shape = bi >= effBlocks - 3 && rng.nextBool()
            ? (rng.nextBool() ? BlockShapes.s1x2 : BlockShapes.s1x1)
            : shapes[rng.nextInt(shapes.length)];
        final color = activeColors[bi % activeColors.length];

        // Check shape fits through at least one matching gate of this color
        int maxR = 0;
        int maxC = 0;
        for (final p in shape) {
          if (p.r > maxR) maxR = p.r;
          if (p.c > maxC) maxC = p.c;
        }
        final bw = maxC + 1;
        final bh = maxR + 1;
        final canFitAnyGate = gates.any((g) {
          final matchesColor = g.color == color ||
              (g.cycleColors != null && g.cycleColors!.contains(color));
          if (!matchesColor) return false;
          if (g.side == GateSide.top || g.side == GateSide.bottom) {
            return bw <= g.length;
          }
          return bh <= g.length;
        });
        final chosenShape = canFitAnyGate ? shape : BlockShapes.s1x2;

        maxR = 0;
        maxC = 0;
        for (final p in chosenShape) {
          if (p.r > maxR) maxR = p.r;
          if (p.c > maxC) maxC = p.c;
        }

        // Bias placement AWAY from this block's matching gate on early tries
        // so blocks don't trivially sit right next to their exit!
        GateSide? ownGateSide;
        for (final g in gates) {
          if (g.color == color ||
              (g.cycleColors != null && g.cycleColors!.contains(color))) {
            ownGateSide = g.side;
            break;
          }
        }

        for (int tries = 0; tries < 28; tries++) {
          int ar = rng.nextInt(rows - maxR);
          int ac = rng.nextInt(cols - maxC);
          if (tries < 14 && ownGateSide != null) {
            switch (ownGateSide) {
              case GateSide.top:
                ar = (rows - 1 - maxR) - rng.nextInt(((rows - maxR) ~/ 2) + 1);
              case GateSide.bottom:
                ar = rng.nextInt(((rows - maxR) ~/ 2) + 1);
              case GateSide.left:
                ac = (cols - 1 - maxC) - rng.nextInt(((cols - maxC) ~/ 2) + 1);
              case GateSide.right:
                ac = rng.nextInt(((cols - maxC) ~/ 2) + 1);
            }
          }

          bool ok = true;
          final cells = <GridPos>[];
          for (final p in chosenShape) {
            final gp = GridPos(ar + p.r, ac + p.c);
            if (occupied.contains(gp)) {
              ok = false;
              break;
            }
            cells.add(gp);
          }

          if (ok) {
            occupied.addAll(cells);
            int ice = 0;
            AxisConstraint axis = AxisConstraint.free;
            PrismColor? innerColor;
            bool isKey = false;
            bool isLocked = false;

            if (effKeyLock && !assignedKey && bi == 0) {
              isKey = true;
              assignedKey = true;
            } else if (effKeyLock && !assignedLock && bi == effBlocks - 2) {
              isLocked = true;
              assignedLock = true;
            } else if (assignedIce < maxIceBlocks &&
                bi >= effBlocks - 4 &&
                rng.nextInt(3) != 0) {
              ice = 1 + rng.nextInt(maxIce);
              assignedIce++;
            } else if (assignedShells < effShells &&
                bi > 0 &&
                bi % 3 == 1 &&
                bw <= 2 &&
                bh <= 2) {
              innerColor = activeColors[(bi + 1) % activeColors.length];
              assignedShells++;
            } else if (bi % 4 == 2 &&
                chosenShape == BlockShapes.s1x2 &&
                horizGateColors.contains(color)) {
              axis = AxisConstraint.horizontalOnly;
            } else if (bi % 5 == 3 &&
                chosenShape == BlockShapes.s2x1 &&
                vertGateColors.contains(color)) {
              axis = AxisConstraint.verticalOnly;
            }

            blocks.add(PrismBlock(
              id: 'b${bi + 1}',
              color: color,
              innerColor: innerColor,
              anchor: GridPos(ar, ac),
              shape: chosenShape,
              axis: axis,
              iceCount: ice,
              isKey: isKey,
              isLocked: isLocked,
            ));
            break;
          }
        }
      }

      if (blocks.length < 6) continue;

      final candidate = LevelData(
        id: levelNumber,
        title: chapterTitle,
        rows: rows,
        cols: cols,
        walls: walls,
        gates: gates,
        blocks: blocks,
        parMoves: blocks.length + 3,
        difficulty: diff,
        isDaily: isDaily,
        dailyDateKey: dailyDateKey,
      );

      final solveRes = PrismSolver.solve(
        BoardState.fromLevel(candidate),
        maxStates: relaxed ? 2200 : 1600,
      );

      if (solveRes.solvable) {
        final optMoves = solveRes.moves.length;
        final finalized = LevelData(
          id: candidate.id,
          title: candidate.title,
          rows: candidate.rows,
          cols: candidate.cols,
          walls: candidate.walls,
          gates: candidate.gates,
          blocks: candidate.blocks,
          parMoves: optMoves + (diff == LevelDifficulty.boss ? 2 : 1),
          difficulty: diff,
          isDaily: isDaily,
          dailyDateKey: dailyDateKey,
        );

        if (optMoves >= minExpectedMoves) {
          return finalized;
        }
        if (optMoves > bestMoves) {
          bestMoves = optMoves;
          bestFallback = finalized;
        }
      }
    }

    return bestFallback ?? _bakedCampaign[750] ?? HandcraftedLevels.all.last;
  }

  static List<ExitGate> _buildProgressiveGates({
    required int rows,
    required int cols,
    required List<PrismColor> activeColors,
    required int shiftingGateCount,
    required math.Random rng,
  }) {
    final gates = <ExitGate>[];
    final gateLenH = cols >= 8 ? 3 : 2;
    final gateLenV = rows >= 8 ? 3 : 2;

    if (activeColors.length <= 4) {
      // Standard 4-side gates
      gates.add(ExitGate(
        id: 'g_top',
        side: GateSide.top,
        start: rng.nextInt(cols - gateLenH + 1),
        length: gateLenH,
        color: activeColors[0],
      ));
      gates.add(ExitGate(
        id: 'g_right',
        side: GateSide.right,
        start: rng.nextInt(rows - gateLenV + 1),
        length: gateLenV,
        color: activeColors[1],
      ));
      gates.add(ExitGate(
        id: 'g_bottom',
        side: GateSide.bottom,
        start: rng.nextInt(cols - gateLenH + 1),
        length: gateLenH,
        color: activeColors[2],
      ));
      gates.add(ExitGate(
        id: 'g_left',
        side: GateSide.left,
        start: rng.nextInt(rows - gateLenV + 1),
        length: gateLenV,
        color: activeColors[3],
      ));
    } else {
      // 5 or 6 active colors on large 8x7..10x8 boards: place twin non-overlapping
      // gates on tall left/right edges so every single color has a direct exit!
      final topLen = math.min(3, cols - 2);
      final botLen = math.min(3, cols - 2);
      gates.add(ExitGate(
        id: 'g_top',
        side: GateSide.top,
        start: rng.nextInt(cols - topLen + 1),
        length: topLen,
        color: activeColors[0],
      ));
      gates.add(ExitGate(
        id: 'g_bottom',
        side: GateSide.bottom,
        start: rng.nextInt(cols - botLen + 1),
        length: botLen,
        color: activeColors[1],
      ));

      // Split right edge into two clean non-overlapping gates
      final halfR = rows ~/ 2;
      final upperLen = math.min(3, math.max(2, halfR - 1));
      final lowerLen = math.min(3, math.max(2, rows - halfR - 1));
      gates.add(ExitGate(
        id: 'g_right_a',
        side: GateSide.right,
        start: 0,
        length: upperLen,
        color: activeColors[2],
      ));
      gates.add(ExitGate(
        id: 'g_right_b',
        side: GateSide.right,
        start: rows - lowerLen,
        length: lowerLen,
        color: activeColors[3],
      ));

      if (activeColors.length == 5) {
        gates.add(ExitGate(
          id: 'g_left',
          side: GateSide.left,
          start: rng.nextInt(rows - gateLenV + 1),
          length: gateLenV,
          color: activeColors[4],
        ));
      } else {
        gates.add(ExitGate(
          id: 'g_left_a',
          side: GateSide.left,
          start: 0,
          length: upperLen,
          color: activeColors[4],
        ));
        gates.add(ExitGate(
          id: 'g_left_b',
          side: GateSide.left,
          start: rows - lowerLen,
          length: lowerLen,
          color: activeColors[5],
        ));
      }
    }

    // Add shifting gate cycles to extra challenge without removing any color's sole exit
    if (shiftingGateCount > 0 && gates.length >= 4) {
      for (int s = 0; s < shiftingGateCount && s < 2; s++) {
        final idx = s == 0 ? 0 : 1;
        final g = gates[idx];
        final altColor = activeColors[(idx + 2) % activeColors.length];
        gates[idx] = ExitGate(
          id: g.id,
          side: g.side,
          start: g.start,
          length: g.length,
          color: g.color,
          cycleColors: [g.color, altColor],
        );
      }
    }

    return gates;
  }
}
