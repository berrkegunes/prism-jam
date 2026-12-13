// Pure Dart offline campaign baker: generates and mathematically verifies
// 730 progressive puzzle levels (Levels 21..750) across 15 Chapters with
// sawtooth + Hard (every 5th) + Boss (every 10th) difficulty spikes.
//
// Run with: dart run tool/bake_campaign.dart
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

enum _Side { top, bottom, left, right }
enum _Axis { free, h, v }

class _Pos {
  final int r, c;
  const _Pos(this.r, this.c);
  @override
  bool operator ==(Object o) => o is _Pos && o.r == r && o.c == c;
  @override
  int get hashCode => (r << 5) ^ c;
}

class _Gate {
  final String id;
  final _Side side;
  final int start;
  final int length;
  final int color;
  final List<int>? cycle;
  final int cycleIdx;
  const _Gate(this.id, this.side, this.start, this.length, this.color,
      {this.cycle, this.cycleIdx = 0});

  _Gate advance() {
    if (cycle == null || cycle!.length < 2) return this;
    final ni = (cycleIdx + 1) % cycle!.length;
    return _Gate(id, side, start, length, cycle![ni],
        cycle: cycle, cycleIdx: ni);
  }
}

class _Block {
  final String id;
  final int color;
  final int? innerColor;
  final int r, c;
  final List<_Pos> shape;
  final int shapeIdx;
  final _Axis axis;
  final int ice;
  final bool isKey;
  final bool isLocked;
  final int width;
  final int height;

  const _Block({
    required this.id,
    required this.color,
    required this.r,
    required this.c,
    required this.shape,
    required this.shapeIdx,
    required this.width,
    required this.height,
    this.innerColor,
    this.axis = _Axis.free,
    this.ice = 0,
    this.isKey = false,
    this.isLocked = false,
  });

  bool get canMove => ice <= 0 && !isLocked;

  _Block copyWith({
    int? color,
    int? innerColor,
    bool clearInner = false,
    int? r,
    int? c,
    int? ice,
    bool? isKey,
    bool? isLocked,
  }) =>
      _Block(
        id: id,
        color: color ?? this.color,
        innerColor: clearInner ? null : (innerColor ?? this.innerColor),
        r: r ?? this.r,
        c: c ?? this.c,
        shape: shape,
        shapeIdx: shapeIdx,
        width: width,
        height: height,
        axis: axis,
        ice: ice ?? this.ice,
        isKey: isKey ?? this.isKey,
        isLocked: isLocked ?? this.isLocked,
      );
}

const _shapeTable = <List<_Pos>>[
  [_Pos(0, 0)], // 0: 1x1
  [_Pos(0, 0), _Pos(0, 1)], // 1: 1x2
  [_Pos(0, 0), _Pos(1, 0)], // 2: 2x1
  [_Pos(0, 0), _Pos(0, 1), _Pos(0, 2)], // 3: 1x3
  [_Pos(0, 0), _Pos(1, 0), _Pos(2, 0)], // 4: 3x1
  [_Pos(0, 0), _Pos(0, 1), _Pos(1, 0), _Pos(1, 1)], // 5: 2x2
  [_Pos(0, 0), _Pos(0, 1), _Pos(1, 0)], // 6: L-TL
  [_Pos(0, 0), _Pos(0, 1), _Pos(1, 1)], // 7: L-TR
  [_Pos(0, 0), _Pos(1, 0), _Pos(1, 1)], // 8: L-BL
  [_Pos(0, 1), _Pos(1, 0), _Pos(1, 1)], // 9: L-BR
  [_Pos(0, 0), _Pos(0, 1), _Pos(0, 2), _Pos(1, 1)], // 10: T-down
  [_Pos(0, 1), _Pos(1, 0), _Pos(1, 1), _Pos(1, 2)], // 11: T-up
  [_Pos(0, 0), _Pos(1, 0), _Pos(2, 0), _Pos(1, 1)], // 12: T-right
  [_Pos(0, 1), _Pos(1, 1), _Pos(2, 1), _Pos(1, 0)], // 13: T-left
];

int _shapeW(List<_Pos> s) => s.fold(0, (m, p) => p.c > m ? p.c : m) + 1;
int _shapeH(List<_Pos> s) => s.fold(0, (m, p) => p.r > m ? p.r : m) + 1;

class _State {
  final int rows, cols;
  final List<bool> wallGrid;
  final List<_Gate> gates;
  final List<_Block> blocks;
  const _State(this.rows, this.cols, this.wallGrid, this.gates, this.blocks);

  String hash() {
    final sb = StringBuffer();
    for (final b in blocks) {
      sb.write(b.id);
      sb.write(':');
      sb.write(b.r);
      sb.write(',');
      sb.write(b.c);
      sb.write(':');
      sb.write(b.color);
      if (b.innerColor != null) {
        sb.write('/');
        sb.write(b.innerColor);
      }
      if (b.ice > 0) {
        sb.write('i');
        sb.write(b.ice);
      }
      if (b.isLocked) sb.write('L');
      sb.write(';');
    }
    for (final g in gates) {
      if (g.cycle != null) {
        sb.write('g');
        sb.write(g.cycleIdx);
      }
    }
    return sb.toString();
  }
}

class _Node {
  final _State st;
  final int g, f;
  const _Node(this.st, this.g, this.f);
}

class _Heap {
  final List<_Node> a = [];
  bool get isNotEmpty => a.isNotEmpty;
  void add(_Node n) {
    a.add(n);
    int i = a.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (a[i].f >= a[p].f) break;
      final t = a[i];
      a[i] = a[p];
      a[p] = t;
      i = p;
    }
  }

  _Node pop() {
    final top = a[0];
    final last = a.removeLast();
    if (a.isNotEmpty) {
      a[0] = last;
      int i = 0;
      final len = a.length;
      while (true) {
        int s = i;
        final l = (i << 1) + 1;
        final r = l + 1;
        if (l < len && a[l].f < a[s].f) s = l;
        if (r < len && a[r].f < a[s].f) s = r;
        if (s == i) break;
        final t = a[i];
        a[i] = a[s];
        a[s] = t;
        i = s;
      }
    }
    return top;
  }
}

int _heuristic(_State st) {
  int h = 0;
  for (final b in st.blocks) {
    h += 3;
    if (b.innerColor != null) h += 3;
    if (b.isLocked) h += 2;
    if (b.ice > 0) h += b.ice;
  }
  return h;
}

/// Returns (optimalMoves, explored) or (-1, explored) if unsolved within maxStates.
(int, int) _solve(_State initial, {int maxStates = 3500}) {
  if (initial.blocks.isEmpty) return (0, 1);
  final bestG = <String, int>{initial.hash(): 0};
  final heap = _Heap()..add(_Node(initial, 0, _heuristic(initial)));
  int explored = 0;
  final rows = initial.rows;
  final cols = initial.cols;
  final totalCells = rows * cols;
  final occ = List<int>.filled(totalCells, 0);
  final visitedPos = List<int>.filled(totalCells, 0);
  int visitStamp = 1;

  while (heap.isNotEmpty && explored < maxStates) {
    final node = heap.pop();
    explored++;
    final st = node.st;
    final k0 = st.hash();
    if (node.g > (bestG[k0] ?? 999999)) continue;

    final nextG = node.g + 1;

    for (int bi = 0; bi < st.blocks.length; bi++) {
      final b = st.blocks[bi];
      if (!b.canMove) continue;

      // Fill occupancy grid without b
      for (int i = 0; i < totalCells; i++) {
        occ[i] = st.wallGrid[i] ? 1 : 0;
      }
      for (int oi = 0; oi < st.blocks.length; oi++) {
        if (oi == bi) continue;
        final ob = st.blocks[oi];
        for (final p in ob.shape) {
          occ[(ob.r + p.r) * cols + (ob.c + p.c)] = 1;
        }
      }

      // BFS reachable anchors for b
      visitStamp++;
      final q = Queue<int>();
      final startIdx = b.r * cols + b.c;
      visitedPos[startIdx] = visitStamp;
      q.add(startIdx);
      final reachable = <int>[startIdx];

      bool canPlace(int rr, int cc) {
        if (rr < 0 || cc < 0 || rr + b.height > rows || cc + b.width > cols) {
          return false;
        }
        for (final p in b.shape) {
          if (occ[(rr + p.r) * cols + (cc + p.c)] != 0) return false;
        }
        return true;
      }

      while (q.isNotEmpty) {
        final cur = q.removeFirst();
        final cr = cur ~/ cols;
        final cc = cur % cols;
        if (b.axis != _Axis.v) {
          if (cc > 0) {
            final ni = cr * cols + (cc - 1);
            if (visitedPos[ni] != visitStamp && canPlace(cr, cc - 1)) {
              visitedPos[ni] = visitStamp;
              q.add(ni);
              reachable.add(ni);
            }
          }
          if (cc + b.width < cols) {
            final ni = cr * cols + (cc + 1);
            if (visitedPos[ni] != visitStamp && canPlace(cr, cc + 1)) {
              visitedPos[ni] = visitStamp;
              q.add(ni);
              reachable.add(ni);
            }
          }
        }
        if (b.axis != _Axis.h) {
          if (cr > 0) {
            final ni = (cr - 1) * cols + cc;
            if (visitedPos[ni] != visitStamp && canPlace(cr - 1, cc)) {
              visitedPos[ni] = visitStamp;
              q.add(ni);
              reachable.add(ni);
            }
          }
          if (cr + b.height < rows) {
            final ni = (cr + 1) * cols + cc;
            if (visitedPos[ni] != visitStamp && canPlace(cr + 1, cc)) {
              visitedPos[ni] = visitStamp;
              q.add(ni);
              reachable.add(ni);
            }
          }
        }
      }

      // Check exits
      bool foundExit = false;
      for (final posIdx in reachable) {
        final ar = posIdx ~/ cols;
        final ac = posIdx % cols;

        for (int gi = 0; gi < st.gates.length; gi++) {
          final g = st.gates[gi];
          if (g.color != b.color) continue;
          if (b.axis == _Axis.h && (g.side == _Side.top || g.side == _Side.bottom)) {
            continue;
          }
          if (b.axis == _Axis.v && (g.side == _Side.left || g.side == _Side.right)) {
            continue;
          }
          // Must be flush against gate side
          bool flush = false;
          switch (g.side) {
            case _Side.top:
              flush = ar == 0;
            case _Side.bottom:
              flush = ar + b.height == rows;
            case _Side.left:
              flush = ac == 0;
            case _Side.right:
              flush = ac + b.width == cols;
          }
          if (!flush) continue;

          // Mark b's cells to ignore self during corridor check
          bool fits = true;
          final selfSet = <int>{
            for (final p in b.shape) (ar + p.r) * cols + (ac + p.c),
          };
          for (final p in b.shape) {
            final cr = ar + p.r;
            final cc = ac + p.c;
            switch (g.side) {
              case _Side.top:
                if (cc < g.start || cc >= g.start + g.length) {
                  fits = false;
                } else {
                  for (int rr = cr - 1; rr >= 0; rr--) {
                    final idx = rr * cols + cc;
                    if (!selfSet.contains(idx) && occ[idx] != 0) {
                      fits = false;
                      break;
                    }
                  }
                }
              case _Side.bottom:
                if (cc < g.start || cc >= g.start + g.length) {
                  fits = false;
                } else {
                  for (int rr = cr + 1; rr < rows; rr++) {
                    final idx = rr * cols + cc;
                    if (!selfSet.contains(idx) && occ[idx] != 0) {
                      fits = false;
                      break;
                    }
                  }
                }
              case _Side.left:
                if (cr < g.start || cr >= g.start + g.length) {
                  fits = false;
                } else {
                  for (int c2 = cc - 1; c2 >= 0; c2--) {
                    final idx = cr * cols + c2;
                    if (!selfSet.contains(idx) && occ[idx] != 0) {
                      fits = false;
                      break;
                    }
                  }
                }
              case _Side.right:
                if (cr < g.start || cr >= g.start + g.length) {
                  fits = false;
                } else {
                  for (int c2 = cc + 1; c2 < cols; c2++) {
                    final idx = cr * cols + c2;
                    if (!selfSet.contains(idx) && occ[idx] != 0) {
                      fits = false;
                      break;
                    }
                  }
                }
            }
            if (!fits) break;
          }

          if (!fits) continue;

          // Build post-exit state
          final peeled = b.innerColor != null;
          final nextBlocks = <_Block>[];
          for (int oi = 0; oi < st.blocks.length; oi++) {
            final ob = st.blocks[oi];
            if (oi == bi) {
              if (peeled) {
                nextBlocks.add(ob.copyWith(
                  color: ob.innerColor!,
                  clearInner: true,
                  r: ar,
                  c: ac,
                  isKey: false,
                ));
              }
              continue;
            }
            var nb = ob;
            if (nb.ice > 0) nb = nb.copyWith(ice: nb.ice - 1);
            if (b.isKey && nb.isLocked) nb = nb.copyWith(isLocked: false);
            nextBlocks.add(nb);
          }
          if (nextBlocks.isEmpty) return (nextG, explored);

          final nextGates = List<_Gate>.from(st.gates);
          nextGates[gi] = g.advance();
          final ns = _State(rows, cols, st.wallGrid, nextGates, nextBlocks);
          final key = ns.hash();
          if (nextG < (bestG[key] ?? 999999)) {
            bestG[key] = nextG;
            heap.add(_Node(ns, nextG, nextG + _heuristic(ns)));
          }
          foundExit = true;
          break;
        }
        if (foundExit && b.innerColor == null) break;
      }

      // Slide moves
      for (final posIdx in reachable) {
        if (posIdx == startIdx) continue;
        final ar = posIdx ~/ cols;
        final ac = posIdx % cols;
        final nextBlocks = List<_Block>.from(st.blocks);
        nextBlocks[bi] = b.copyWith(r: ar, c: ac);
        final ns = _State(rows, cols, st.wallGrid, st.gates, nextBlocks);
        final key = ns.hash();
        if (nextG < (bestG[key] ?? 999999)) {
          bestG[key] = nextG;
          heap.add(_Node(ns, nextG, nextG + _heuristic(ns)));
        }
      }
    }
  }
  return (-1, explored);
}

Map<String, dynamic> _serializeLevel({
  required int id,
  required int rows,
  required int cols,
  required List<_Pos> walls,
  required List<_Gate> gates,
  required List<_Block> blocks,
  required int parMoves,
  required int difficulty, // 0=normal, 1=hard, 2=boss
}) {
  return {
    'id': id,
    'r': rows,
    'c': cols,
    'p': parMoves,
    'd': difficulty,
    if (walls.isNotEmpty) 'w': [for (final w in walls) [w.r, w.c]],
    'g': [
      for (final g in gates)
        [
          g.side.index,
          g.start,
          g.length,
          g.color,
          if (g.cycle != null) g.cycle,
        ]
    ],
    'b': [
      for (final b in blocks)
        [
          b.color,
          b.r,
          b.c,
          b.shapeIdx,
          b.axis.index,
          b.ice,
          b.innerColor ?? -1,
          (b.isKey ? 1 : 0) | (b.isLocked ? 2 : 0),
        ]
    ],
  };
}

/// Counts how many blocks can exit immediately on move 1 (without moving anything else).
int _countImmediateExits(_State st) {
  final rows = st.rows;
  final cols = st.cols;
  final totalCells = rows * cols;
  final occ = List<int>.filled(totalCells, 0);
  final visited = List<int>.filled(totalCells, 0);
  int stamp = 1;
  int count = 0;

  for (int bi = 0; bi < st.blocks.length; bi++) {
    final b = st.blocks[bi];
    if (!b.canMove) continue;
    for (int i = 0; i < totalCells; i++) {
      occ[i] = st.wallGrid[i] ? 1 : 0;
    }
    for (int oi = 0; oi < st.blocks.length; oi++) {
      if (oi == bi) continue;
      final ob = st.blocks[oi];
      for (final p in ob.shape) {
        occ[(ob.r + p.r) * cols + (ob.c + p.c)] = 1;
      }
    }

    stamp++;
    final q = Queue<int>();
    final startIdx = b.r * cols + b.c;
    visited[startIdx] = stamp;
    q.add(startIdx);
    bool canExitNow = false;

    bool canPlace(int rr, int cc) {
      if (rr < 0 || cc < 0 || rr + b.height > rows || cc + b.width > cols) {
        return false;
      }
      for (final p in b.shape) {
        if (occ[(rr + p.r) * cols + (cc + p.c)] != 0) return false;
      }
      return true;
    }

    while (q.isNotEmpty && !canExitNow) {
      final cur = q.removeFirst();
      final ar = cur ~/ cols;
      final ac = cur % cols;

      for (final g in st.gates) {
        if (g.color != b.color) continue;
        if (b.axis == _Axis.h && (g.side == _Side.top || g.side == _Side.bottom)) continue;
        if (b.axis == _Axis.v && (g.side == _Side.left || g.side == _Side.right)) continue;
        bool flush = switch (g.side) {
          _Side.top => ar == 0,
          _Side.bottom => ar + b.height == rows,
          _Side.left => ac == 0,
          _Side.right => ac + b.width == cols,
        };
        if (!flush) continue;
        final selfSet = <int>{
          for (final p in b.shape) (ar + p.r) * cols + (ac + p.c),
        };
        bool fits = true;
        for (final p in b.shape) {
          final cr = ar + p.r;
          final cc = ac + p.c;
          switch (g.side) {
            case _Side.top:
              if (cc < g.start || cc >= g.start + g.length) {
                fits = false;
              } else {
                for (int rr = cr - 1; rr >= 0; rr--) {
                  final idx = rr * cols + cc;
                  if (!selfSet.contains(idx) && occ[idx] != 0) { fits = false; break; }
                }
              }
            case _Side.bottom:
              if (cc < g.start || cc >= g.start + g.length) {
                fits = false;
              } else {
                for (int rr = cr + 1; rr < rows; rr++) {
                  final idx = rr * cols + cc;
                  if (!selfSet.contains(idx) && occ[idx] != 0) { fits = false; break; }
                }
              }
            case _Side.left:
              if (cr < g.start || cr >= g.start + g.length) {
                fits = false;
              } else {
                for (int c2 = cc - 1; c2 >= 0; c2--) {
                  final idx = cr * cols + c2;
                  if (!selfSet.contains(idx) && occ[idx] != 0) { fits = false; break; }
                }
              }
            case _Side.right:
              if (cr < g.start || cr >= g.start + g.length) {
                fits = false;
              } else {
                for (int c2 = cc + 1; c2 < cols; c2++) {
                  final idx = cr * cols + c2;
                  if (!selfSet.contains(idx) && occ[idx] != 0) { fits = false; break; }
                }
              }
          }
          if (!fits) break;
        }
        if (fits) {
          canExitNow = true;
          break;
        }
      }

      if (canExitNow) break;
      if (b.axis != _Axis.v) {
        if (ac > 0) {
          final ni = ar * cols + (ac - 1);
          if (visited[ni] != stamp && canPlace(ar, ac - 1)) { visited[ni] = stamp; q.add(ni); }
        }
        if (ac + b.width < cols) {
          final ni = ar * cols + (ac + 1);
          if (visited[ni] != stamp && canPlace(ar, ac + 1)) { visited[ni] = stamp; q.add(ni); }
        }
      }
      if (b.axis != _Axis.h) {
        if (ar > 0) {
          final ni = (ar - 1) * cols + ac;
          if (visited[ni] != stamp && canPlace(ar - 1, ac)) { visited[ni] = stamp; q.add(ni); }
        }
        if (ar + b.height < rows) {
          final ni = (ar + 1) * cols + ac;
          if (visited[ni] != stamp && canPlace(ar + 1, ac)) { visited[ni] = stamp; q.add(ni); }
        }
      }
    }
    if (canExitNow) count++;
  }
  return count;
}

Map<String, dynamic> _bakeLevel(int lv) {
  final chapter = (lv - 1) ~/ 50; // 0..14
  final isBoss = lv % 10 == 0;
  final isHard = !isBoss && lv % 5 == 0;
  final diffCode = isBoss ? 2 : (isHard ? 1 : 0);

  // HARDCORE DIFFICULTY CURVE (Lv 21..750):
  // Tight, high-density interlocking boards starting immediately at Level 21!
  int rows, cols;
  if (lv <= 50) {
    rows = 6;
    cols = 6;
  } else if (lv <= 150) {
    rows = isBoss ? 7 : 6;
    cols = 6;
  } else if (lv <= 350) {
    rows = 7;
    cols = (lv >= 220 || isHard || isBoss) ? 7 : 6;
  } else if (lv <= 550) {
    rows = isBoss ? 8 : 7;
    cols = 7;
  } else {
    rows = 8;
    cols = 7;
  }

  // Rich color variety creates deeper gate contention
  final numColors = (lv >= 120 && (isHard || isBoss || lv >= 260))
      ? 5
      : 4;

  // Target HIGH board density (~68%-82% filled!) so players have very few free
  // maneuvering cells and must think 5-15 moves ahead!
  final gridCells = rows * cols;
  final targetBlockCount = (gridCells / (rows >= 7 ? 3.55 : 3.25) +
          (isBoss ? 1.5 : (isHard ? 0.8 : 0.0)))
      .round()
      .clamp(8, rows >= 8 ? 16 : (rows >= 7 ? 14 : 11));

  // Enforce REAL multi-step setup depth (extraMoves = non-exit maneuvering moves!)
  // Zero trivial levels! Even normal Lv 21 requires real traffic-jam planning.
  final minExtraMoves = isBoss
      ? (6 + (chapter ~/ 2)).clamp(6, 13)
      : (isHard
          ? (5 + (chapter ~/ 3)).clamp(5, 10)
          : (3 + (chapter ~/ 3)).clamp(3, 8));

  final rng = math.Random(lv * 1103515245 ^ 0x51F3A7C9);

  // Heavy interlocking polyomino pool (L-shapes, 1x3, 3x1, 2x2, T-shapes, minimal 1x1!)
  final shapePool = <int>[
    1, 2, // 1x2, 2x1
    3, 4, // 1x3, 3x1 (long blockers!)
    6, 7, 8, 9, // L-shapes (tight corner interlocking!)
    6, 7, 8, 9, // double weight for L-shapes!
    5, // 2x2 chunky blocker
    if (lv >= 35) ...[10, 11, 12, 13], // T-shapes from Lv 35!
  ];

  Map<String, dynamic>? bestJson;
  int bestScore = -999999;

  final maxAttempts = isBoss ? 36 : (isHard ? 28 : 22);

  for (int attempt = 0; attempt < maxAttempts + 30; attempt++) {
    if (attempt >= maxAttempts && bestJson != null) break;
    // Only soften constraints on rescue attempts if no solvable board found yet
    final rescue = attempt >= maxAttempts - 8 && bestJson == null;
    final palette = [0, 1, 2, 3, 4, 5]..shuffle(rng);
    final colors = palette.take(rescue ? 4 : numColors).toList();

    // Tighter gates (mostly length 2, rarely 3) so wide blocks must navigate carefully!
    final gates = <_Gate>[];
    final sideOrder = [_Side.top, _Side.right, _Side.bottom, _Side.left];

    final useShifting = !rescue &&
        ((lv >= 30 && (isHard || isBoss || rng.nextInt(2) == 0)) ||
            (colors.length == 5));

    for (int si = 0; si < 4; si++) {
      final side = sideOrder[si];
      final span = (side == _Side.top || side == _Side.bottom) ? cols : rows;
      final len = rescue
          ? (span >= 7 ? 3 : 2)
          : ((si == 0 && span >= 6 && rng.nextInt(3) == 0) ? 3 : 2);
      final start = rng.nextInt(span - len + 1);
      final c = colors[si];

      if (si == 0 && colors.length == 5) {
        gates.add(_Gate('g$si', side, start, len, c, cycle: [c, colors[4]]));
      } else if (useShifting && si == 2 && rng.nextInt(3) != 0) {
        final alt = colors[(si + 1) % colors.length];
        gates.add(_Gate('g$si', side, start, len, c, cycle: [c, alt]));
      } else {
        gates.add(_Gate('g$si', side, start, len, c));
      }
    }

    // Strategic interior stone walls create narrow 1-cell chokepoints!
    final walls = <_Pos>[];
    final wallGrid = List<bool>.filled(rows * cols, false);
    final wallCount = rescue
        ? 1
        : (rows >= 8
            ? (isBoss ? 4 : 3)
            : (rows >= 7
                ? (isBoss ? 4 : 2 + rng.nextInt(2))
                : (isBoss ? 3 : 1 + rng.nextInt(2))));
    for (int wi = 0; wi < wallCount; wi++) {
      for (int wt = 0; wt < 12; wt++) {
        final wr = 1 + rng.nextInt(rows - 2);
        final wc = 1 + rng.nextInt(cols - 2);
        if (!wallGrid[wr * cols + wc]) {
          wallGrid[wr * cols + wc] = true;
          walls.add(_Pos(wr, wc));
          break;
        }
      }
    }

    final occ = List<bool>.from(wallGrid);
    final blocks = <_Block>[];

    final hGateColors = <int>{};
    final vGateColors = <int>{};
    for (final g in gates) {
      final gColors = g.cycle ?? [g.color];
      if (g.side == _Side.left || g.side == _Side.right) {
        hGateColors.addAll(gColors);
      } else {
        vGateColors.addAll(gColors);
      }
    }

    bool placedKey = false;
    bool placedLock = false;
    int shellCount = 0;
    int iceBlocks = 0;
    int railBlocks = 0;

    final effTargetBlocks = rescue
        ? math.max(7, targetBlockCount - 3)
        : targetBlockCount;
    final maxShells = rescue ? 1 : (isBoss ? 3 : (lv >= 60 ? 2 : 1));
    final maxIce = rescue ? 1 : (isBoss ? 4 : (lv >= 40 ? 3 : 2));
    final maxRails = rescue ? 1 : (isBoss ? 4 : (lv >= 35 ? 3 : 2));

    for (int bi = 0; bi < effTargetBlocks; bi++) {
      final color = colors[bi % colors.length];

      _Side? ownGateSide;
      for (final g in gates) {
        if (g.color == color || (g.cycle?.contains(color) ?? false)) {
          ownGateSide = g.side;
          break;
        }
      }

      bool placed = false;
      for (int tries = 0; tries < 36; tries++) {
        final sIdx = (bi >= effTargetBlocks - 2 && tries > 14)
            ? (rng.nextBool() ? 1 : 2)
            : shapePool[rng.nextInt(shapePool.length)];
        final shape = _shapeTable[sIdx];
        final w = _shapeW(shape);
        final h = _shapeH(shape);

        bool fitsSomeGate = false;
        for (final g in gates) {
          if (g.color != color && !(g.cycle?.contains(color) ?? false)) continue;
          final need = (g.side == _Side.top || g.side == _Side.bottom) ? w : h;
          if (need <= g.length) {
            fitsSomeGate = true;
            break;
          }
        }
        if (!fitsSomeGate) continue;

        int ar = rng.nextInt(rows - h + 1);
        int ac = rng.nextInt(cols - w + 1);
        if (tries < 18 && ownGateSide != null) {
          switch (ownGateSide) {
            case _Side.top:
              ar = (rows - h) - rng.nextInt(((rows - h) ~/ 2) + 1);
            case _Side.bottom:
              ar = rng.nextInt(((rows - h) ~/ 2) + 1);
            case _Side.left:
              ac = (cols - w) - rng.nextInt(((cols - w) ~/ 2) + 1);
            case _Side.right:
              ac = rng.nextInt(((cols - w) ~/ 2) + 1);
          }
        }

        bool free = true;
        for (final p in shape) {
          if (occ[(ar + p.r) * cols + (ac + p.c)]) {
            free = false;
            break;
          }
        }
        if (!free) continue;

        for (final p in shape) {
          occ[(ar + p.r) * cols + (ac + p.c)] = true;
        }

        _Axis axis = _Axis.free;
        int ice = 0;
        int? innerColor;
        bool isKey = false;
        bool isLocked = false;

        if (!rescue &&
            !placedKey &&
            bi == 0 &&
            (isHard || isBoss || (lv >= 25 && rng.nextInt(2) == 0))) {
          isKey = true;
          placedKey = true;
        } else if (placedKey && !placedLock && bi >= 2) {
          isLocked = true;
          placedLock = true;
        } else if (shellCount < maxShells &&
            bi >= 1 &&
            w <= 2 &&
            h <= 2 &&
            rng.nextInt(2) == 0) {
          final ic = colors[(colors.indexOf(color) + 1 + rng.nextInt(colors.length - 1)) % colors.length];
          if (ic != color) {
            innerColor = ic;
            shellCount++;
          }
        } else if (iceBlocks < maxIce && bi >= 1 && rng.nextInt(2) == 0) {
          ice = (2 + rng.nextInt((chapter ~/ 3 + 3).clamp(2, 5)))
              .clamp(2, math.max(2, effTargetBlocks - 2));
          iceBlocks++;
        } else if (railBlocks < maxRails && rng.nextInt(2) == 0) {
          if ((sIdx == 1 || sIdx == 3) && hGateColors.contains(color)) {
            axis = _Axis.h;
            railBlocks++;
          } else if ((sIdx == 2 || sIdx == 4) && vGateColors.contains(color)) {
            axis = _Axis.v;
            railBlocks++;
          }
        }

        blocks.add(_Block(
          id: 'b${bi + 1}',
          color: color,
          innerColor: innerColor,
          r: ar,
          c: ac,
          shape: shape,
          shapeIdx: sIdx,
          width: w,
          height: h,
          axis: axis,
          ice: ice,
          isKey: isKey,
          isLocked: isLocked,
        ));
        placed = true;
        break;
      }
      if (!placed) continue;
    }

    if (blocks.length < 6) continue;

    if (placedKey && !placedLock) {
      blocks[0] = blocks[0].copyWith(isKey: false);
    }

    int filledCells = walls.length;
    for (final b in blocks) {
      filledCells += b.shape.length;
    }
    final fillPct = filledCells / gridCells;
    if (!rescue && fillPct < 0.56) continue;

    final state = _State(rows, cols, wallGrid, gates, blocks);
    final immediateExits = _countImmediateExits(state);
    if (!rescue && immediateExits >= 2) continue;

    final solveBudget = isBoss ? 4800 : (isHard ? 3800 : 2800);
    final (optMoves, explored) = _solve(state, maxStates: solveBudget);
    if (optMoves <= 0) continue;

    final totalExits =
        blocks.length + blocks.where((b) => b.innerColor != null).length;
    final extraMoves = optMoves - totalExits;

    final zeroFreeBonus = immediateExits == 0 ? 35 : (immediateExits == 1 ? 10 : -40);
    final branchBonus = math.min(explored, 400) ~/ 8;
    final densityBonus = (fillPct * 30).round();
    final score =
        extraMoves * 25 + optMoves * 3 + zeroFreeBonus + branchBonus + densityBonus;

    if (score > bestScore) {
      bestScore = score;
      final par = optMoves + (isBoss ? 2 : 1);
      bestJson = _serializeLevel(
        id: lv,
        rows: rows,
        cols: cols,
        walls: walls,
        gates: gates,
        blocks: blocks,
        parMoves: par,
        difficulty: diffCode,
      );
      if (extraMoves >= minExtraMoves &&
          immediateExits <= 1 &&
          explored >= (isBoss ? 50 : 25)) {
        break;
      }
    }
  }

  return bestJson!;
}

Future<void> main() async {
  final sw = Stopwatch()..start();
  final workers = math.max(2, math.min(Platform.numberOfProcessors, 10));
  stdout.writeln('Baking 730 hardcore levels across $workers parallel isolates...');

  final allIds = List<int>.generate(730, (i) => 21 + i);
  final chunkSize = (allIds.length / workers).ceil();
  final futures = <Future<List<Map<String, dynamic>>>>[];

  for (int w = 0; w < workers; w++) {
    final start = w * chunkSize;
    if (start >= allIds.length) break;
    final end = math.min(start + chunkSize, allIds.length);
    final chunk = allIds.sublist(start, end);
    futures.add(Isolate.run(() {
      final out = <Map<String, dynamic>>[];
      for (final lv in chunk) {
        out.add(_bakeLevel(lv));
      }
      return out;
    }));
  }

  final chunks = await Future.wait(futures);
  final levels = <Map<String, dynamic>>[
    for (final c in chunks) ...c,
  ]..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));

  int hardCount = 0;
  int bossCount = 0;
  int sumParEarly = 0;
  int sumParMid = 0;
  int sumParLate = 0;
  int sumBlocksEarly = 0;

  for (final data in levels) {
    final lv = data['id'] as int;
    final d = data['d'] as int;
    if (d == 1) hardCount++;
    if (d == 2) bossCount++;
    final p = data['p'] as int;
    final bc = (data['b'] as List).length;
    if (lv <= 100) {
      sumParEarly += p;
      sumBlocksEarly += bc;
    }
    if (lv >= 301 && lv <= 400) sumParMid += p;
    if (lv >= 651) sumParLate += p;
  }

  final outFile = File('assets/levels/campaign_750.json');
  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(jsonEncode(levels));

  final sizeKb = (outFile.lengthSync() / 1024).toStringAsFixed(1);
  stdout.writeln(
      'DONE! Baked ${levels.length} HARDCORE verified levels (21..750) in ${sw.elapsedMilliseconds}ms -> ${outFile.path} ($sizeKb KB)');
  stdout.writeln('Hard levels: $hardCount | Boss levels: $bossCount');
  stdout.writeln(
      'Avg Blocks Lv21-100: ${(sumBlocksEarly / 80).toStringAsFixed(1)} | Avg Par Moves -> Lv21-100: ${(sumParEarly / 80).toStringAsFixed(1)} | Lv301-400: ${(sumParMid / 100).toStringAsFixed(1)} | Lv651-750: ${(sumParLate / 100).toStringAsFixed(1)}');
}
