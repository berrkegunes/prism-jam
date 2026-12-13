import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../core/daily_league.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import '../engine/board_logic.dart';
import '../engine/level_generator.dart';
import '../engine/models.dart';
import '../engine/solver.dart';
import '../levels/chapters.dart';
import '../monetization/monetization_service.dart';
import 'board_painter.dart';
import 'level_journey_screen.dart';
import 'tactile_widgets.dart';

class GameScreen extends StatefulWidget {
  final LevelData level;

  const GameScreen({super.key, required this.level});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late LevelData _level;
  late BoardState _state;
  final List<BoardState> _undoStack = [];

  late Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _animTime = 0.0;

  // Interactive continuous drag state
  String? _draggingBlockId;
  double? _dragR;
  double? _dragC;
  double? _grabOffsetR;
  double? _grabOffsetC;
  DateTime _lastBumpSoundAt = DateTime.fromMillisecondsSinceEpoch(0);

  // Smooth spring snap animation per block
  final Map<String, Offset> _snapVisualPos = {};

  // Juice animations
  final List<ExitingBlockAnim> _exitingBlocks = [];
  final List<PrismParticle> _particles = [];
  final List<FloatingBanner> _banners = [];
  double _shakeIntensity = 0.0;
  Offset _shakeOffset = Offset.zero;
  final math.Random _rng = math.Random();

  // Boosters & Hint
  SolverMove? _activeHint;
  bool _hammerMode = false;
  bool _winShown = false;
  int _levelXpEarned = 0;

  Size _lastCanvasSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _loadLevel(widget.level);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _loadLevel(LevelData level) {
    _level = level;
    _state = BoardState.fromLevel(level);
    _undoStack.clear();
    _draggingBlockId = null;
    _dragR = null;
    _dragC = null;
    _grabOffsetR = null;
    _grabOffsetC = null;
    _snapVisualPos.clear();
    _exitingBlocks.clear();
    _particles.clear();
    _banners.clear();
    _activeHint = null;
    _hammerMode = false;
    _winShown = false;
    _levelXpEarned = 0;
    SoundService.instance.resetCombo();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;
    _animTime += dt;

    final doneSnaps = <String>[];
    for (final entry in _snapVisualPos.entries) {
      final b = _state.blockById(entry.key);
      if (b == null) {
        doneSnaps.add(entry.key);
        continue;
      }
      final target = Offset(b.anchor.c.toDouble(), b.anchor.r.toDouble());
      final curr = entry.value;
      final lerpFactor = (1.0 - math.exp(-22.0 * dt)).clamp(0.0, 1.0);
      final next = Offset.lerp(curr, target, lerpFactor)!;
      if ((next - target).distance < 0.005) {
        doneSnaps.add(entry.key);
      } else {
        _snapVisualPos[entry.key] = next;
      }
    }
    for (final id in doneSnaps) {
      _snapVisualPos.remove(id);
    }

    for (final anim in _exitingBlocks) {
      anim.progress += dt * 4.4;
    }
    _exitingBlocks.removeWhere((a) => a.progress >= 1.0);

    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 320 * dt;
      p.vx *= (1.0 - 1.6 * dt).clamp(0.0, 1.0);
      p.rotation += p.vr * dt;
      p.life -= dt * 1.45;
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final b in _banners) {
      b.y -= 44 * dt;
      b.life -= dt * 1.1;
    }
    _banners.removeWhere((b) => b.life <= 0);

    if (_shakeIntensity > 0.1) {
      _shakeOffset = Offset(
        (_rng.nextDouble() * 2 - 1) * _shakeIntensity,
        (_rng.nextDouble() * 2 - 1) * _shakeIntensity,
      );
      _shakeIntensity *= math.exp(-16.0 * dt);
    } else {
      _shakeIntensity = 0.0;
      _shakeOffset = Offset.zero;
    }

    setState(() {});
  }

  void _spawnBurst(Offset origin, Color color, {int count = 22}) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 70 + _rng.nextDouble() * 210;
      _particles.add(PrismParticle(
        x: origin.dx + (_rng.nextDouble() - 0.5) * 18,
        y: origin.dy + (_rng.nextDouble() - 0.5) * 18,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed - 40,
        size: 6 + _rng.nextDouble() * 9,
        rotation: _rng.nextDouble() * math.pi,
        vr: (_rng.nextDouble() - 0.5) * 10,
        color: i % 4 == 0 ? Colors.white : color,
        shapeType: i % 3,
      ));
    }
  }

  void _handlePanStart(DragStartDetails details, BoardLayout layout) {
    if (_winShown) return;
    final cell = layout.pixelToCell(details.localPosition);
    if (cell == null) return;

    final occ = BoardLogic.buildOccupancy(_state);
    final blockId = occ[cell];
    if (blockId == null) return;

    final block = _state.blockById(blockId);
    if (block == null) return;

    if (_hammerMode) {
      _executeHammerOn(block, layout);
      return;
    }

    if (!block.canMove) {
      SoundService.instance.playBump();
      _shakeIntensity = 4.5;
      final s = ProgressStore.instance.s;
      final px = layout.gridToPixel(
        block.anchor.r + block.height / 2,
        block.anchor.c + block.width / 2,
      );
      _banners.add(FloatingBanner(
        text: block.iceCount > 0 ? s.frozenLabel : s.lockedLabel,
        color: Colors.white,
        x: px.dx,
        y: px.dy,
      ));
      return;
    }

    SoundService.instance.playPickup();
    _snapVisualPos.remove(blockId);
    final fingerGrid = layout.pixelToContinuousGrid(details.localPosition);
    setState(() {
      _draggingBlockId = blockId;
      _dragR = block.anchor.r.toDouble();
      _dragC = block.anchor.c.toDouble();
      _grabOffsetR = fingerGrid.dy - _dragR!;
      _grabOffsetC = fingerGrid.dx - _dragC!;
    });
  }

  void _handlePanUpdate(DragUpdateDetails details, BoardLayout layout) {
    if (_draggingBlockId == null || _dragR == null || _dragC == null) return;
    final block = _state.blockById(_draggingBlockId!);
    if (block == null) return;

    final fingerGrid = layout.pixelToContinuousGrid(details.localPosition);
    final desiredR = fingerGrid.dy - (_grabOffsetR ?? 0.0);
    final desiredC = fingerGrid.dx - (_grabOffsetC ?? 0.0);

    final prevR = _dragR!;
    final prevC = _dragC!;
    final deltaR = desiredR - prevR;
    final deltaC = desiredC - prevC;

    final step = BoardLogic.stepDrag(
      state: _state,
      block: block,
      currentR: prevR,
      currentC: prevC,
      deltaR: deltaR,
      deltaC: deltaC,
    );

    if (step.triggeredExitGate != null) {
      _commitBlockExit(
        block,
        step.triggeredExitGate!,
        step.floatR,
        step.floatC,
        layout,
      );
      return;
    }

    final moved = (step.floatR - prevR).abs() + (step.floatC - prevC).abs();
    if (step.bumped && moved < 0.01) {
      const maxLeash = 1.5;
      final lagR = desiredR - step.floatR;
      final lagC = desiredC - step.floatC;
      if (lagR.abs() > maxLeash) {
        _grabOffsetR = fingerGrid.dy - (step.floatR + lagR.sign * maxLeash);
      }
      if (lagC.abs() > maxLeash) {
        _grabOffsetC = fingerGrid.dx - (step.floatC + lagC.sign * maxLeash);
      }
      final now = DateTime.now();
      if (now.difference(_lastBumpSoundAt).inMilliseconds > 260) {
        _lastBumpSoundAt = now;
        SoundService.instance.playBump();
      }
    }

    setState(() {
      _dragR = step.floatR;
      _dragC = step.floatC;
    });
  }

  void _handlePanEnd(DragEndDetails details, BoardLayout layout) {
    _finishDrag();
  }

  void _finishDrag() {
    if (_draggingBlockId == null || _dragR == null || _dragC == null) return;
    final block = _state.blockById(_draggingBlockId!);
    if (block == null) {
      _draggingBlockId = null;
      _dragR = null;
      _dragC = null;
      _grabOffsetR = null;
      _grabOffsetC = null;
      return;
    }

    int targetR = _dragR!.round().clamp(0, _state.rows - block.height);
    int targetC = _dragC!.round().clamp(0, _state.cols - block.width);

    if (!BoardLogic.canPlaceAt(_state, block, targetR, targetC)) {
      final candidates = [
        GridPos(_dragR!.floor(), _dragC!.floor()),
        GridPos(_dragR!.ceil(), _dragC!.floor()),
        GridPos(_dragR!.floor(), _dragC!.ceil()),
        GridPos(_dragR!.ceil(), _dragC!.ceil()),
      ];
      GridPos best = block.anchor;
      double bestDist = double.infinity;
      for (final cand in candidates) {
        if (BoardLogic.canPlaceAt(_state, block, cand.r, cand.c)) {
          final d = math.pow(cand.r - _dragR!, 2) +
              math.pow(cand.c - _dragC!, 2);
          if (d < bestDist) {
            bestDist = d.toDouble();
            best = cand;
          }
        }
      }
      targetR = best.r;
      targetC = best.c;
    }

    final newAnchor = GridPos(targetR, targetC);
    _snapVisualPos[block.id] = Offset(_dragC!, _dragR!);

    if (newAnchor != block.anchor) {
      _undoStack.add(_state);
      _state = BoardLogic.applyMove(_state, block.id, newAnchor);
      _activeHint = null;
      SoundService.instance.resetCombo();
      SoundService.instance.playSnap();
    } else {
      SoundService.instance.playSnap();
    }

    setState(() {
      _draggingBlockId = null;
      _dragR = null;
      _dragC = null;
      _grabOffsetR = null;
      _grabOffsetC = null;
    });
  }

  void _handleTapUp(TapUpDetails details, BoardLayout layout) {
    if (!_hammerMode || _winShown) return;
    final cell = layout.pixelToCell(details.localPosition);
    if (cell == null) return;
    final occ = BoardLogic.buildOccupancy(_state);
    final blockId = occ[cell];
    if (blockId == null) return;
    final block = _state.blockById(blockId);
    if (block == null) return;
    _executeHammerOn(block, layout);
  }

  void _executeHammerOn(PrismBlock block, BoardLayout layout) {
    final store = ProgressStore.instance;
    if (!store.consumeHammer()) {
      setState(() => _hammerMode = false);
      return;
    }

    _undoStack.add(_state);
    _state = BoardLogic.applyHammer(_state, block.id);
    _hammerMode = false;
    _activeHint = null;
    _shakeIntensity = 7.0;

    final spec = kPrismColorSpecs[block.color]!;
    final center = layout.gridToPixel(
      block.anchor.r + block.height / 2,
      block.anchor.c + block.width / 2,
    );
    _spawnBurst(center, spec.main, count: 30);
    SoundService.instance.playExitCombo();
    _banners.add(FloatingBanner(
      text: store.s.shatteredLabel,
      color: spec.light,
      x: center.dx,
      y: center.dy,
    ));

    setState(() {});
    _checkWin();
  }

  void _commitBlockExit(
    PrismBlock block,
    ExitGate gate,
    double startR,
    double startC,
    BoardLayout layout,
  ) {
    _undoStack.add(_state);

    final edgeAnchor = GridPos(
      startR.round().clamp(0, _state.rows - block.height),
      startC.round().clamp(0, _state.cols - block.width),
    );

    final result = BoardLogic.applyExit(
      _state,
      block.id,
      gate,
      finalAnchorBeforeExit: edgeAnchor,
    );

    _state = result.newState;
    _draggingBlockId = null;
    _dragR = null;
    _dragC = null;
    _grabOffsetR = null;
    _grabOffsetC = null;
    _activeHint = null;

    final spec = kPrismColorSpecs[block.color]!;
    final s = ProgressStore.instance.s;
    final combo = SoundService.instance.playExitCombo();
    final xpGain = DailyLeagueEngine.xpForExitCombo(combo);
    _levelXpEarned += xpGain;
    ProgressStore.instance.addLeagueXp(xpGain);

    if (!result.peeledShellOnly) {
      _exitingBlocks.add(ExitingBlockAnim(
        block: block,
        gate: gate,
        startR: edgeAnchor.r.toDouble(),
        startC: edgeAnchor.c.toDouble(),
      ));
    } else {
      _snapVisualPos[block.id] = Offset(startC, startR);
    }

    final burstPos = _gateBurstOrigin(layout, gate, edgeAnchor, block);
    _spawnBurst(burstPos, spec.main, count: result.peeledShellOnly ? 26 : 24);
    _shakeIntensity = 3.2;

    if (result.peeledShellOnly) {
      _banners.add(FloatingBanner(
        text: '${s.shellBrokenLabel} +$xpGain XP',
        color: spec.light,
        x: burstPos.dx,
        y: burstPos.dy,
      ));
    } else if (combo >= 2) {
      _banners.add(FloatingBanner(
        text: '${s.comboLabel(combo)} +$xpGain XP',
        color: spec.light,
        x: burstPos.dx,
        y: burstPos.dy,
      ));
    } else {
      _banners.add(FloatingBanner(
        text: '+$xpGain XP',
        color: spec.light,
        x: burstPos.dx,
        y: burstPos.dy,
      ));
    }

    if (result.crackedIceBlockIds.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 90), () {
        if (mounted) SoundService.instance.playIceCrack();
      });
    }

    if (result.unlockedBlockIds.isNotEmpty) {
      _banners.add(FloatingBanner(
        text: s.unlockedLabel,
        color: const Color(0xFFFFD166),
        x: layout.gridRect.center.dx,
        y: layout.gridRect.center.dy,
      ));
    }

    setState(() {});
    _checkWin();
  }

  Offset _gateBurstOrigin(
    BoardLayout layout,
    ExitGate gate,
    GridPos anchor,
    PrismBlock block,
  ) {
    final midC = anchor.c + block.width / 2;
    final midR = anchor.r + block.height / 2;
    switch (gate.side) {
      case GateSide.top:
        return Offset(layout.gridRect.left + midC * layout.cellSize,
            layout.gridRect.top);
      case GateSide.bottom:
        return Offset(layout.gridRect.left + midC * layout.cellSize,
            layout.gridRect.bottom);
      case GateSide.left:
        return Offset(layout.gridRect.left,
            layout.gridRect.top + midR * layout.cellSize);
      case GateSide.right:
        return Offset(layout.gridRect.right,
            layout.gridRect.top + midR * layout.cellSize);
    }
  }

  void _checkWin() {
    if (!_state.isWon || _winShown) return;
    _winShown = true;

    final diffMult = _level.difficulty == LevelDifficulty.boss
        ? 3
        : (_level.difficulty == LevelDifficulty.hard ? 2 : 1);

    final clearXpBonus = _level.isDaily
        ? 40
        : (_level.difficulty == LevelDifficulty.boss
            ? 50
            : (_level.difficulty == LevelDifficulty.hard ? 30 : 15));
    _levelXpEarned += clearXpBonus;
    ProgressStore.instance.addLeagueXp(clearXpBonus);

    final coinReward = ProgressStore.instance.recordLevelWin(
      levelNumber: _level.id,
      moves: _state.moves,
      parMoves: _level.parMoves,
      isDaily: _level.isDaily,
      difficultyBonusMultiplier: diffMult,
      dailyDateKey: _level.dailyDateKey,
    );

    Future.delayed(const Duration(milliseconds: 340), () async {
      if (!mounted) return;
      SoundService.instance.playWin();
      if (_lastCanvasSize != Size.zero) {
        final colors = PrismColor.values
            .map((c) => kPrismColorSpecs[c]!.main)
            .toList();
        for (int i = 0; i < 4; i++) {
          _spawnBurst(
            Offset(
              _lastCanvasSize.width * (0.2 + i * 0.2),
              _lastCanvasSize.height * 0.35,
            ),
            colors[i % colors.length],
            count: 14,
          );
        }
      }
      await Future.delayed(const Duration(milliseconds: 220));
      if (!mounted) return;
      _showWinDialog(coinReward);
    });
  }

  Future<void> _onUndo() async {
    if (_undoStack.isEmpty || _winShown) return;
    SoundService.instance.playUiTap();
    setState(() {
      _state = _undoStack.removeLast();
      _activeHint = null;
      _hammerMode = false;
    });
  }

  void _onRestart() {
    SoundService.instance.playUiTap();
    setState(() {
      _loadLevel(_level);
    });
  }

  Future<void> _onHintPressed() async {
    if (_winShown) return;
    SoundService.instance.playUiTap();
    final store = ProgressStore.instance;

    if (store.hints <= 0) {
      final earned = await _showGetBoosterSheet(isHint: true);
      if (!earned) return;
    }

    final move = PrismSolver.nextHint(_state);
    if (move == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(store.s.noExitSnack),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    store.consumeHint();
    setState(() {
      _hammerMode = false;
      _activeHint = move;
    });
  }

  Future<void> _onHammerPressed() async {
    if (_winShown) return;
    SoundService.instance.playUiTap();
    if (_hammerMode) {
      setState(() => _hammerMode = false);
      return;
    }

    final store = ProgressStore.instance;
    if (store.hammers <= 0) {
      final earned = await _showGetBoosterSheet(isHint: false);
      if (!earned) return;
    }

    setState(() {
      _activeHint = null;
      _hammerMode = true;
    });
  }

  Future<bool> _showGetBoosterSheet({required bool isHint}) async {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final title = isHint ? s.buyHintTitle : s.buyHammerTitle;
    const cost = 60;

    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: theme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: theme.textSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isHint ? s.buyHintDesc : s.buyHammerDesc,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: TactileButton.prism(
                    color: PrismColor.amber,
                    enabled: store.coins >= cost,
                    borderRadius: 16,
                    lipHeight: 4.5,
                    glowing: false,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onTap: () {
                      store.buyBoosterWithCoins(isHint: isHint, cost: cost);
                      Navigator.pop(ctx, true);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.monetization_on_rounded,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 5),
                        Text(
                          s.coinsCost(cost),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TactileButton.prism(
                    color: PrismColor.emerald,
                    borderRadius: 16,
                    lipHeight: 4.5,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onTap: () async {
                      final ok = await MonetizationService.instance
                          .showRewardedAd(ctx, rewardLabel: '+1 $title');
                      if (ok) {
                        if (isHint) {
                          store.grantHints(1);
                        } else {
                          store.grantHammers(1);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_circle_filled_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          s.watchVideoFree,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return result == true;
  }

  void _showWinDialog(int coinReward) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final stars = _state.moves <= _level.parMoves
        ? 3
        : (_state.moves <= _level.parMoves + 3 ? 2 : 1);

    bool doubled = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: theme.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: theme.surfaceBorder, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final earned = i < stars;
                    return Padding(
                      padding: EdgeInsets.only(
                        left: 6,
                        right: 6,
                        top: i == 1 ? 0 : 14,
                      ),
                      child: Icon(
                        earned
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: i == 1 ? 56 : 42,
                        color: earned
                            ? const Color(0xFFFFB020)
                            : theme.textSecondary.withValues(alpha: 0.3),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text(
                  _level.isDaily ? s.dailyWinTitle : s.winTitle,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.winSubtitle(_state.moves, _level.parMoves),
                  style: TextStyle(color: theme.textSecondary, fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                // Live Daily League XP & Rank progress badge!
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: kPrismColorSpecs[PrismColor.emerald]!
                        .main
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: kPrismColorSpecs[PrismColor.emerald]!
                          .main
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    '🏆 +$_levelXpEarned XP  •  ${s.dailyLeagueTitle} #${store.myLeagueEntry.rank}',
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB020).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: const Color(0xFFFFB020)
                                .withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.monetization_on_rounded,
                              color: Color(0xFFFFB020), size: 22),
                          const SizedBox(width: 7),
                          Text(
                            s.coinsEarned(doubled ? coinReward * 2 : coinReward),
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!doubled) ...[
                      const SizedBox(width: 10),
                      TactileButton.prism(
                        color: PrismColor.amber,
                        borderRadius: 16,
                        lipHeight: 4.0,
                        glowing: false,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        onTap: () async {
                          SoundService.instance.playUiTap();
                          final ok = await MonetizationService.instance
                              .showRewardedAd(
                            ctx,
                            rewardLabel: '+$coinReward ${s.doubleCoinsLabel}',
                          );
                          if (ok) {
                            store.grantCoins(coinReward);
                            setDialogState(() => doubled = true);
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_circle_filled_rounded,
                                color: Colors.white, size: 17),
                            const SizedBox(width: 5),
                            Text(
                              s.doubleCoinsCta,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (_level.isDaily) ...[
                  const SizedBox(height: 14),
                  TactileButton.surface(
                    theme: theme,
                    lipHeight: 3.5,
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    onTap: () {
                      final starBar = '⭐' * stars;
                      final shareText =
                          'Prism Jam Daily (${_level.dailyDateKey})\n$starBar ${_state.moves} | 🔥${store.dailyStreak}\n🟥🟦🟩🟨';
                      Clipboard.setData(ClipboardData(text: shareText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.copiedShareSnack)),
                      );
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.share_rounded,
                            color: theme.textPrimary, size: 17),
                        const SizedBox(width: 6),
                        Text(
                          s.copyShareCard,
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                TactileButton.prism(
                  color: PrismColor.emerald,
                  width: double.infinity,
                  borderRadius: 18,
                  lipHeight: 5.5,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  onTap: () async {
                    SoundService.instance.playUiTap();
                    Navigator.pop(ctx);
                    if (_level.isDaily) {
                      if (mounted) Navigator.pop(context);
                    } else {
                      final completedId = _level.id;
                      final nextId = completedId + 1;
                      await MonetizationService.instance.maybeShowInterstitial(
                        context,
                        completedLevelNumber: completedId,
                      );
                      if (!mounted) return;
                      final nextLevel = LevelRepository.getLevel(nextId);
                      setState(() => _loadLevel(nextLevel));
                      // Play the chapter-themed S-curve progression road animation!
                      await Navigator.of(context).push(
                        PageRouteBuilder<void>(
                          transitionDuration: const Duration(milliseconds: 260),
                          reverseTransitionDuration:
                              const Duration(milliseconds: 280),
                          pageBuilder: (_, _, _) =>
                              LevelJourneyTransitionScreen(
                            completedLevel: completedId,
                            nextLevel: nextId,
                          ),
                          transitionsBuilder: (_, anim, _, child) =>
                              FadeTransition(opacity: anim, child: child),
                        ),
                      );
                    }
                  },
                  child: Text(
                    _level.isDaily ? s.backHome : s.nextLevel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int get _projectedStars {
    if (_state.moves <= _level.parMoves) return 3;
    if (_state.moves <= _level.parMoves + 3) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProgressStore.instance,
      builder: (context, _) {
        final store = ProgressStore.instance;
        final theme = store.theme;
        final s = store.s;

        final currentChapter =
            _level.isDaily ? null : chapterForLevel(_level.id);

        return Scaffold(
          body: PrismBackdrop(
            theme: theme,
            chapter: currentChapter,
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(theme, store),
                  if (_hammerMode)
                    _buildStatusBanner(
                      '🔨 ${s.hammerBanner}',
                      kPrismColorSpecs[PrismColor.coral]!.main,
                    )
                  else if (_level.tutorialTip != null)
                    _buildStatusBanner(
                      '✨ ${_level.tutorialTip!}',
                      kPrismColorSpecs[PrismColor.azure]!.main,
                    )
                  else if (_level.difficulty == LevelDifficulty.boss)
                    _buildStatusBanner(
                      '👑 ${s.bossLevelBadge}  •  2× ALTIN',
                      kPrismColorSpecs[PrismColor.coral]!.main,
                    )
                  else if (_level.difficulty == LevelDifficulty.hard)
                    _buildStatusBanner(
                      '🔥 ${s.hardLevelBadge}  •  1.5× ALTIN',
                      kPrismColorSpecs[PrismColor.amber]!.main,
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _lastCanvasSize = constraints.biggest;
                          final layout = BoardLayout.compute(
                            constraints.biggest,
                            _state.rows,
                            _state.cols,
                          );
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (d) => _handleTapUp(d, layout),
                            onPanStart: (d) => _handlePanStart(d, layout),
                            onPanUpdate: (d) => _handlePanUpdate(d, layout),
                            onPanEnd: (d) => _handlePanEnd(d, layout),
                            onPanCancel: _finishDrag,
                            child: CustomPaint(
                              size: constraints.biggest,
                              painter: PrismBoardPainter(
                                state: _state,
                                theme: theme,
                                showSymbols: store.showColorSymbols,
                                animTime: _animTime,
                                draggingBlockId: _draggingBlockId,
                                dragR: _dragR,
                                dragC: _dragC,
                                snapOffsets: _snapVisualPos,
                                exitingBlocks: _exitingBlocks,
                                particles: _particles,
                                banners: _banners,
                                activeHint: _activeHint,
                                hammerMode: _hammerMode,
                                shakeOffset: _shakeOffset,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  _buildBottomDock(theme, store),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(PrismThemeData theme, ProgressStore store) {
    final s = store.s;
    final liveStars = _projectedStars;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Row 1: Navigation, full unobstructed level title, and utility buttons
              Row(
                children: [
                  TactileIconButton(
                    icon: Icons.arrow_back_rounded,
                    theme: theme,
                    onTap: () {
                      SoundService.instance.playUiTap();
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.surfaceCard.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: theme.surfaceBorder, width: 1.4),
                      ),
                      child: Text(
                        _level.isDaily
                            ? s.dailyHeader
                            : s.levelHeader(_level.id, _level.title),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TactileIconButton(
                    icon: theme.isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    iconColor: theme.isDark
                        ? const Color(0xFFFFCF6E)
                        : const Color(0xFF2B3447),
                    theme: theme,
                    tooltip: s.darkThemeTip,
                    onTap: () {
                      SoundService.instance.playUiTap();
                      store.toggleDarkMode();
                    },
                  ),
                  const SizedBox(width: 8),
                  TactileIconButton(
                    icon: store.soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    theme: theme,
                    onTap: store.toggleSound,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Row 2: Spacious Moves + Live 3-Star mastery indicator & Coins pill (zero overlap!)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.surfaceCard,
                      borderRadius: BorderRadius.circular(18),
                      border:
                          Border.all(color: theme.surfaceBorder, width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: theme.surfaceCardLip,
                          offset: const Offset(0, 2.5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.movesLabel(_state.moves),
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (i) {
                            final lit = i < liveStars;
                            return Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Icon(
                                Icons.star_rounded,
                                size: 17,
                                color: lit
                                    ? const Color(0xFFFFB020)
                                    : theme.textSecondary
                                        .withValues(alpha: 0.25),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GameStatBadge(
                    icon: Icons.monetization_on_rounded,
                    iconColor: const Color(0xFFFFB020),
                    value: '${store.coins}',
                    theme: theme,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(String text, Color accent) {
    final theme = ProgressStore.instance.theme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: theme.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: theme.surfaceCardLip,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomDock(PrismThemeData theme, ProgressStore store) {
    final s = store.s;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
          child: Row(
            children: [
              Expanded(
                child: _TactileDockKey(
                  icon: Icons.undo_rounded,
                  label: s.undo,
                  theme: theme,
                  enabled: _undoStack.isNotEmpty,
                  onTap: _onUndo,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TactileDockKey(
                  icon: Icons.refresh_rounded,
                  label: s.restart,
                  theme: theme,
                  onTap: _onRestart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TactileDockKey(
                  icon: Icons.lightbulb_rounded,
                  label: s.hint,
                  badge: '${store.hints}',
                  prismColor: PrismColor.amber,
                  theme: theme,
                  onTap: _onHintPressed,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TactileDockKey(
                  icon: Icons.hardware_rounded,
                  label: s.hammer,
                  badge: '${store.hammers}',
                  prismColor: PrismColor.coral,
                  active: _hammerMode,
                  theme: theme,
                  onTap: _onHammerPressed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TactileDockKey extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final PrismColor? prismColor;
  final bool enabled;
  final bool active;
  final PrismThemeData theme;
  final VoidCallback onTap;

  const _TactileDockKey({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
    this.badge,
    this.prismColor,
    this.enabled = true,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final isColored = prismColor != null;
    final fg = isColored ? Colors.white : theme.textPrimary;

    final keyContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: fg, size: 23),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );

    final button = isColored
        ? TactileButton.prism(
            color: prismColor!,
            onTap: onTap,
            enabled: enabled,
            width: double.infinity,
            height: 68,
            borderRadius: 16,
            lipHeight: 4.5,
            glowing: active,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: keyContent,
          )
        : TactileButton.surface(
            theme: theme,
            onTap: onTap,
            enabled: enabled,
            width: double.infinity,
            height: 68,
            borderRadius: 16,
            lipHeight: 4.5,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: keyContent,
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        if (badge != null)
          Positioned(
            top: -7,
            right: -3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: badge == '0'
                    ? kPrismColorSpecs[PrismColor.emerald]!.main
                    : const Color(0xFF141B2D),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: Colors.white, width: 1.8),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                badge == '0' ? '+' : badge!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
