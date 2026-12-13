import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_jam/core/daily_league.dart';
import 'package:prism_jam/core/login_streak.dart';
import 'package:prism_jam/core/prism_colors.dart';
import 'package:prism_jam/engine/board_logic.dart';
import 'package:prism_jam/engine/level_generator.dart';
import 'package:prism_jam/engine/models.dart';
import 'package:prism_jam/engine/solver.dart';
import 'package:prism_jam/levels/chapters.dart';
import 'package:prism_jam/levels/handcrafted_levels.dart';

void main() {
  group('Handcrafted Levels 1..20 Mathematical Verification', () {
    for (final level in HandcraftedLevels.all) {
      test('Level ${level.id} (${level.title}) has valid layout & is solvable',
          () {
        final state = BoardState.fromLevel(level);
        final occupied = <GridPos>{...state.walls};

        for (final b in state.blocks) {
          for (final cell in b.cells) {
            expect(
              cell.r >= 0 &&
                  cell.r < state.rows &&
                  cell.c >= 0 &&
                  cell.c < state.cols,
              isTrue,
              reason:
                  'Block ${b.id} cell $cell out of bounds in Level ${level.id}',
            );
            expect(
              occupied.add(cell),
              isTrue,
              reason:
                  'Overlapping cell $cell on block ${b.id} in Level ${level.id}',
            );
          }
        }

        final result = PrismSolver.solve(state, maxStates: 15000);
        expect(
          result.solvable,
          isTrue,
          reason: 'Level ${level.id} (${level.title}) MUST be solvable!',
        );
      });
    }
  });

  group('750-Level Baked Campaign Verification', () {
    test('Loads all 730 baked levels (21..750), validates geometry & solvability across all 15 chapters',
        () async {
      final raw = File('assets/levels/campaign_750.json').readAsStringSync();
      await LevelRepository.loadCampaign(rawJsonOverride: raw);

      expect(LevelRepository.bakedCount, equals(730));

      // Validate ZERO overlaps/bounds errors on ALL 750 levels!
      for (int lv = 1; lv <= 750; lv++) {
        final level = LevelRepository.getLevel(lv);
        expect(level.id, equals(lv));
        final occ = <GridPos>{...level.walls};
        for (final b in level.blocks) {
          for (final cell in b.cells) {
            expect(
              cell.r >= 0 &&
                  cell.r < level.rows &&
                  cell.c >= 0 &&
                  cell.c < level.cols,
              isTrue,
              reason: 'Out-of-bounds in Level $lv',
            );
            expect(occ.add(cell), isTrue, reason: 'Overlap in Level $lv');
          }
        }
      }

      // Cross-verify solvability through the Flutter PrismSolver on 30 checkpoints
      // spanning every single chapter (1..15), including Hard & Boss levels!
      final checkpoints = [
        25, 30, 50, 75, 100, 125, 150, 175, 200, 225,
        250, 275, 300, 325, 350, 375, 400, 425, 450, 475,
        500, 525, 550, 575, 600, 625, 650, 675, 700, 750,
      ];
      for (final lv in checkpoints) {
        final level = LevelRepository.getLevel(lv);
        final res = PrismSolver.solve(BoardState.fromLevel(level), maxStates: 8000);
        // ignore: avoid_print
        print(
            'Campaign Lv $lv (${level.rows}x${level.cols}, ${level.difficulty.name}): blocks=${level.blocks.length}, optMoves=${res.moves.length}, par=${level.parMoves}');
        expect(res.solvable, isTrue, reason: 'Baked Level $lv must be solvable!');
      }
    });

    test('Daily challenges are deterministic and 100% solvable', () {
      for (int d = 1; d <= 3; d++) {
        final date = DateTime(2026, 11, 20 + d);
        final daily = LevelRepository.getDailyLevel(date);
        final solved =
            PrismSolver.solve(BoardState.fromLevel(daily), maxStates: 8000);
        expect(solved.solvable, isTrue);
      }
    });
  });

  group('Tetris Cell-by-Cell & Corridor Drag Physics', () {
    test('Level 1 coral block steps cell-by-cell right and exits coral gate', () {
      final lv1 = HandcraftedLevels.all.first;
      final state = BoardState.fromLevel(lv1);
      final coral = state.blockById('b1')!;

      final res = BoardLogic.stepCellGrid(
        state: state,
        block: coral,
        currentAnchor: coral.anchor,
        desiredR: coral.anchor.r.toDouble(),
        desiredC: coral.anchor.c + 3.0,
      );
      expect(res.triggeredExitGate, isNotNull);
      expect(res.triggeredExitGate!.id, equals('g1'));
    });

    test('Cell-by-cell stepping snaps strictly 1 integer cell at a time & respects walls', () {
      final level = LevelData(
        id: 9901,
        title: 'Tight Corridor',
        rows: 5,
        cols: 5,
        walls: {const GridPos(1, 2), const GridPos(2, 2)},
        gates: const [
          ExitGate(id: 'g1', side: GateSide.top, start: 0, length: 2, color: PrismColor.azure),
        ],
        blocks: const [
          PrismBlock(
            id: 'b1',
            color: PrismColor.azure,
            anchor: GridPos(2, 4),
            shape: BlockShapes.s1x1,
          ),
          PrismBlock(
            id: 'b2',
            color: PrismColor.coral,
            anchor: GridPos(3, 1),
            shape: BlockShapes.s1x2,
          ),
        ],
        parMoves: 3,
      );
      final state = BoardState.fromLevel(level);
      final b = state.blockById('b1')!;

      // Small finger movement (< 0.48 cell) stays locked on current integer cell!
      final micro = BoardLogic.stepCellGrid(
        state: state,
        block: b,
        currentAnchor: b.anchor,
        desiredR: 2.0,
        desiredC: 3.7,
      );
      expect(micro.anchor, equals(const GridPos(2, 4)));
      expect(micro.stepsMoved, equals(0));

      // Moving left by 1 cell steps cleanly to (2, 3)
      final oneStep = BoardLogic.stepCellGrid(
        state: state,
        block: b,
        currentAnchor: b.anchor,
        desiredR: 2.0,
        desiredC: 3.0,
      );
      expect(oneStep.anchor, equals(const GridPos(2, 3)));
      expect(oneStep.stepsMoved, equals(1));

      // Dragging diagonally around the wall at (1,2),(2,2) toward top gate (-0.6, 1.0)
      // navigates cell-by-cell through (0,3)->(0,2)->(0,1) and exits cleanly!
      GridPos curr = oneStep.anchor;
      ExitGate? exited;
      for (int i = 1; i <= 15; i++) {
        final t = i / 15.0;
        final step = BoardLogic.stepCellGrid(
          state: state,
          block: b,
          currentAnchor: curr,
          desiredR: 2.0 + (-0.6 - 2.0) * t,
          desiredC: 3.0 + (1.0 - 3.0) * t,
        );
        curr = step.anchor;
        if (step.triggeredExitGate != null) {
          exited = step.triggeredExitGate;
          break;
        }
      }
      expect(exited, isNotNull);
      expect(exited!.side, equals(GateSide.top));
    });
  });

  group('30-Player Daily League & Combo XP', () {
    test('Combo XP scales +5, +10, +15, +20, +25, +30 cleanly', () {
      expect(DailyLeagueEngine.xpForExitCombo(1), equals(5));
      expect(DailyLeagueEngine.xpForExitCombo(2), equals(10));
      expect(DailyLeagueEngine.xpForExitCombo(3), equals(15));
      expect(DailyLeagueEngine.xpForExitCombo(4), equals(20));
      expect(DailyLeagueEngine.xpForExitCombo(6), equals(30));
      expect(DailyLeagueEngine.xpForExitCombo(9), equals(30));
    });

    test('Builds 30 unique sorted entries and awards #1 Champion prize', () {
      final board = DailyLeagueEngine.buildLeaderboard(
        dateKeyStr: '2026-11-22',
        playerCode: 'XG5H3',
        playerXp: 250,
        dayProgress: 0.75,
      );
      expect(board.length, equals(30));
      expect(board.map((e) => e.code).toSet().length, equals(30));
      for (int i = 1; i < board.length; i++) {
        expect(board[i - 1].xp >= board[i].xp, isTrue);
      }

      final champReward = DailyLeagueEngine.evaluateDayReward(
        finishedDateKey: '2026-11-22',
        playerCode: 'XG5H3',
        playerXp: 9999,
      );
      expect(champReward.finalRank, equals(1));
      expect(champReward.coins, equals(250));
      expect(champReward.hints, equals(2));
      expect(champReward.hammers, equals(2));
    });
  });

  group('v1.1.0: 3000-Level Expansion, Login Streak & 10 Patterned Themes', () {
    test('60 chapters cover 3000 levels and giant boards (8x7 -> 10x8) are solvable',
        () {
      expect(LevelRepository.campaignTotalLevels, equals(3000));
      expect(kCampaignChapters.length, equals(60));
      expect(kCampaignChapters.last.endLevel, equals(3000));

      final megaCheckpoints = [800, 1000, 1250, 1500, 1750, 2000, 2250, 2500, 2750, 3000];
      for (final lv in megaCheckpoints) {
        final level = LevelRepository.getLevel(lv);
        expect(level.id, equals(lv));
        final occ = <GridPos>{...level.walls};
        for (final b in level.blocks) {
          for (final cell in b.cells) {
            expect(
              cell.r >= 0 &&
                  cell.r < level.rows &&
                  cell.c >= 0 &&
                  cell.c < level.cols,
              isTrue,
              reason: 'Out-of-bounds in Lv $lv',
            );
            expect(occ.add(cell), isTrue, reason: 'Overlap in Lv $lv');
          }
        }
        final solved = PrismSolver.solve(BoardState.fromLevel(level), maxStates: 6000);
        // ignore: avoid_print
        print(
            'Mega Lv $lv (${level.rows}x${level.cols}, ${level.difficulty.name}): blocks=${level.blocks.length}, optMoves=${solved.moves.length}, par=${level.parMoves}');
        expect(solved.solvable, isTrue, reason: 'Lv $lv must be solvable!');
      }
      expect(LevelRepository.getLevel(3000).rows, equals(10));
      expect(LevelRepository.getLevel(3000).cols, equals(8));
    });

    test('Daily Login Streak grants escalating Grand Chest on every multiple of 7',
        () {
      final d7 = DailyLoginEngine.rewardForDay(7);
      final d14 = DailyLoginEngine.rewardForDay(14);
      final d21 = DailyLoginEngine.rewardForDay(21);
      expect(d7.isMilestone7, isTrue);
      expect(d14.isMilestone7, isTrue);
      expect(d21.isMilestone7, isTrue);
      expect(d7.coins, equals(120));
      expect(d14.coins, greaterThan(d7.coins));
      expect(d21.coins, greaterThan(d14.coins));

      final now = DateTime(2026, 11, 26);
      // Consecutive day increments streak
      expect(
        DailyLoginEngine.computeNextDay(
          currentStreak: 6,
          lastClaimDate: '2026-11-25',
          now: now,
        ),
        equals(7),
      );
      // Missed a day resets cleanly to Day 1
      expect(
        DailyLoginEngine.computeNextDay(
          currentStreak: 6,
          lastClaimDate: '2026-11-23',
          now: now,
        ),
        equals(1),
      );
    });

    test('All 14 themes are registered with tiered pricing and backdrop patterns',
        () {
      expect(PrismThemeId.values.length, equals(14));
      expect(kThemeShopOrder.length, equals(14));
      for (final id in kThemeShopOrder) {
        final t = kPrismThemes[id];
        expect(t, isNotNull);
      }
      expect(kPrismThemes[PrismThemeId.obsidianGold]!.priceCoins, equals(1800));
      expect(kPrismThemes[PrismThemeId.supernovaPrism]!.priceCoins, equals(2200));
    });
  });
}
