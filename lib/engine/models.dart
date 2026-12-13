import 'package:flutter/foundation.dart';
import '../core/prism_colors.dart';

@immutable
class GridPos {
  final int r;
  final int c;

  const GridPos(this.r, this.c);

  GridPos operator +(GridPos other) => GridPos(r + other.r, c + other.c);
  GridPos operator -(GridPos other) => GridPos(r - other.r, c - other.c);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPos && other.r == r && other.c == c;

  @override
  int get hashCode => Object.hash(r, c);

  @override
  String toString() => '($r,$c)';
}

enum GateSide { top, bottom, left, right }

enum LevelDifficulty { normal, hard, boss }

enum AxisConstraint {
  free,
  horizontalOnly,
  verticalOnly,
}

@immutable
class ExitGate {
  final String id;
  final GateSide side;

  /// Starting column (for top/bottom) or starting row (for left/right).
  final int start;

  /// Gate span length in grid cells (1, 2, or 3).
  final int length;

  final PrismColor color;

  /// Optional color cycle list for Tier 6 shifting gates.
  final List<PrismColor>? cycleColors;
  final int cycleIndex;

  const ExitGate({
    required this.id,
    required this.side,
    required this.start,
    required this.length,
    required this.color,
    this.cycleColors,
    this.cycleIndex = 0,
  });

  int get endExclusive => start + length;

  ExitGate advanceCycle() {
    if (cycleColors == null || cycleColors!.length < 2) return this;
    final nextIdx = (cycleIndex + 1) % cycleColors!.length;
    return ExitGate(
      id: id,
      side: side,
      start: start,
      length: length,
      color: cycleColors![nextIdx],
      cycleColors: cycleColors,
      cycleIndex: nextIdx,
    );
  }
}

@immutable
class PrismBlock {
  final String id;
  final PrismColor color;

  /// Tier 4: Double-layered shell block. When outer color exits, innerColor remains.
  final PrismColor? innerColor;

  /// Top-left anchor of the block in board grid coordinates.
  final GridPos anchor;

  /// Relative cell offsets from anchor (normalized so min r = 0, min c = 0).
  final List<GridPos> shape;

  /// Tier 2: Optional movement axis restriction.
  final AxisConstraint axis;

  /// Tier 3: Frost counter. 0 = free; >0 = frozen until that many other exits happen.
  final int iceCount;

  /// Tier 5: Key & Lock mechanics.
  final bool isKey;
  final bool isLocked;

  const PrismBlock({
    required this.id,
    required this.color,
    required this.anchor,
    required this.shape,
    this.innerColor,
    this.axis = AxisConstraint.free,
    this.iceCount = 0,
    this.isKey = false,
    this.isLocked = false,
  });

  bool get canMove => iceCount <= 0 && !isLocked;

  Iterable<GridPos> get cells sync* {
    for (final offset in shape) {
      yield GridPos(anchor.r + offset.r, anchor.c + offset.c);
    }
  }

  int get width {
    int maxC = 0;
    for (final p in shape) {
      if (p.c > maxC) maxC = p.c;
    }
    return maxC + 1;
  }

  int get height {
    int maxR = 0;
    for (final p in shape) {
      if (p.r > maxR) maxR = p.r;
    }
    return maxR + 1;
  }

  PrismBlock copyWith({
    PrismColor? color,
    PrismColor? innerColor,
    bool clearInnerColor = false,
    GridPos? anchor,
    AxisConstraint? axis,
    int? iceCount,
    bool? isKey,
    bool? isLocked,
  }) {
    return PrismBlock(
      id: id,
      color: color ?? this.color,
      innerColor: clearInnerColor ? null : (innerColor ?? this.innerColor),
      anchor: anchor ?? this.anchor,
      shape: shape,
      axis: axis ?? this.axis,
      iceCount: iceCount ?? this.iceCount,
      isKey: isKey ?? this.isKey,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

/// Common reusable polyomino shapes (normalized to min r=0, min c=0).
class BlockShapes {
  static const s1x1 = [GridPos(0, 0)];
  static const s1x2 = [GridPos(0, 0), GridPos(0, 1)];
  static const s2x1 = [GridPos(0, 0), GridPos(1, 0)];
  static const s1x3 = [GridPos(0, 0), GridPos(0, 1), GridPos(0, 2)];
  static const s3x1 = [GridPos(0, 0), GridPos(1, 0), GridPos(2, 0)];
  static const s2x2 = [
    GridPos(0, 0),
    GridPos(0, 1),
    GridPos(1, 0),
    GridPos(1, 1),
  ];

  // L shapes (3 cells)
  static const lTopLeft = [GridPos(0, 0), GridPos(0, 1), GridPos(1, 0)];
  static const lTopRight = [GridPos(0, 0), GridPos(0, 1), GridPos(1, 1)];
  static const lBottomLeft = [GridPos(0, 0), GridPos(1, 0), GridPos(1, 1)];
  static const lBottomRight = [GridPos(0, 1), GridPos(1, 0), GridPos(1, 1)];

  // T shapes (4 cells)
  static const tDown = [
    GridPos(0, 0),
    GridPos(0, 1),
    GridPos(0, 2),
    GridPos(1, 1),
  ];
  static const tUp = [
    GridPos(0, 1),
    GridPos(1, 0),
    GridPos(1, 1),
    GridPos(1, 2),
  ];
  static const tRight = [
    GridPos(0, 0),
    GridPos(1, 0),
    GridPos(2, 0),
    GridPos(1, 1),
  ];
  static const tLeft = [
    GridPos(0, 1),
    GridPos(1, 1),
    GridPos(2, 1),
    GridPos(1, 0),
  ];
}

@immutable
class LevelData {
  final int id;
  final String title;
  final int rows;
  final int cols;
  final Set<GridPos> walls;
  final List<ExitGate> gates;
  final List<PrismBlock> blocks;
  final int parMoves;
  final LevelDifficulty difficulty;
  final String? tutorialTip;
  final bool isDaily;
  final String? dailyDateKey;

  const LevelData({
    required this.id,
    required this.title,
    required this.rows,
    required this.cols,
    required this.gates,
    required this.blocks,
    required this.parMoves,
    this.difficulty = LevelDifficulty.normal,
    this.walls = const {},
    this.tutorialTip,
    this.isDaily = false,
    this.dailyDateKey,
  });
}

@immutable
class BoardState {
  final int rows;
  final int cols;
  final Set<GridPos> walls;
  final List<ExitGate> gates;
  final List<PrismBlock> blocks;
  final int moves;

  const BoardState({
    required this.rows,
    required this.cols,
    required this.walls,
    required this.gates,
    required this.blocks,
    this.moves = 0,
  });

  factory BoardState.fromLevel(LevelData level) {
    return BoardState(
      rows: level.rows,
      cols: level.cols,
      walls: level.walls,
      gates: level.gates,
      blocks: level.blocks,
      moves: 0,
    );
  }

  bool get isWon => blocks.isEmpty;

  PrismBlock? blockById(String id) {
    for (final b in blocks) {
      if (b.id == id) return b;
    }
    return null;
  }

  BoardState copyWith({
    List<ExitGate>? gates,
    List<PrismBlock>? blocks,
    int? moves,
  }) {
    return BoardState(
      rows: rows,
      cols: cols,
      walls: walls,
      gates: gates ?? this.gates,
      blocks: blocks ?? this.blocks,
      moves: moves ?? this.moves,
    );
  }
}
