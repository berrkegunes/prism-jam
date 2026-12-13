import '../core/prism_colors.dart';
import '../engine/models.dart';

/// Handcrafted Chapter 1 levels (1–15) with smooth onboarding curve.
/// Every level is mathematically verified by PrismSolver.
class HandcraftedLevels {
  static List<LevelData> get all => [
        // ── LEVEL 1: Instant onboarding ──
        LevelData(
          id: 1,
          title: 'İlk Kıvılcım',
          rows: 4,
          cols: 4,
          parMoves: 2,
          tutorialTip: 'Renkli blokları kendi rengindeki kapılara doğru kaydır!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              anchor: GridPos(2, 1),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 2: Unblocking order ──
        LevelData(
          id: 2,
          title: 'Yolu Aç',
          rows: 4,
          cols: 4,
          parMoves: 4,
          tutorialTip: 'Önce yolu kapatan bloğu kenara çek, sonra kapıdan geçir.',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.bottom,
              start: 0,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.emerald,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.amber,
              anchor: GridPos(0, 2),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.coral,
              anchor: GridPos(2, 1),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 3: L-Shape & Gate Width ──
        LevelData(
          id: 3,
          title: 'Köşe Dönüşü',
          rows: 5,
          cols: 5,
          parMoves: 4,
          tutorialTip: 'Büyük parçalar sadece kendi genişliğindeki kapılardan sığar.',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 0,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.violet,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.azure,
              anchor: GridPos(0, 1),
              shape: BlockShapes.lTopLeft,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.coral,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.violet,
              anchor: GridPos(2, 3),
              shape: BlockShapes.lBottomRight,
            ),
          ],
        ),

        // ── LEVEL 4: Four-Way Crossing ──
        LevelData(
          id: 4,
          title: 'Dört Yol Kavşağı',
          rows: 5,
          cols: 5,
          parMoves: 5,
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.emerald,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.amber,
              anchor: GridPos(0, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.azure,
              anchor: GridPos(1, 2),
              shape: BlockShapes.lBottomLeft,
            ),
          ],
        ),

        // ── LEVEL 5: Compact Puzzle with Stone Wall ──
        LevelData(
          id: 5,
          title: 'Taş Sütun',
          rows: 5,
          cols: 5,
          parMoves: 6,
          difficulty: LevelDifficulty.hard,
          walls: {const GridPos(2, 2)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 0,
              length: 2,
              color: PrismColor.violet,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 0,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 3,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 3,
              length: 2,
              color: PrismColor.emerald,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(0, 0),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.violet,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.azure,
              anchor: GridPos(0, 3),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.emerald,
              anchor: GridPos(3, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.coral,
              anchor: GridPos(3, 0),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 6: Intro to Rail Blocks (Tier 2) ──
        LevelData(
          id: 6,
          title: 'Raylı Sistem',
          rows: 5,
          cols: 5,
          parMoves: 5,
          tutorialTip: 'Ok işaretli raylı bloklar yalnızca kendi yönünde kayar!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.left,
              start: 3,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.bottom,
              start: 0,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s2x1,
              axis: AxisConstraint.verticalOnly,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.emerald,
              anchor: GridPos(3, 2),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.amber,
              anchor: GridPos(2, 0),
              shape: BlockShapes.s2x1,
            ),
          ],
        ),

        // ── LEVEL 7: Tight Rail Corridor ──
        LevelData(
          id: 7,
          title: 'Dar Koridor',
          rows: 5,
          cols: 5,
          parMoves: 7,
          walls: {const GridPos(0, 0), const GridPos(4, 4)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 0,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.violet,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.teal,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.amber,
              anchor: GridPos(0, 1),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.violet,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s2x1,
              axis: AxisConstraint.verticalOnly,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.coral,
              anchor: GridPos(2, 3),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.teal,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.amber,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s2x1,
            ),
          ],
        ),

        // ── LEVEL 8: Intro to Frost / Ice Blocks (Tier 3) ──
        LevelData(
          id: 8,
          title: 'Buz Kıran',
          rows: 5,
          cols: 5,
          parMoves: 5,
          tutorialTip: 'Buzlu bloklar, başka bloklar kapıdan çıktıkça erir!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 0,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 1,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(0, 0),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.amber,
              anchor: GridPos(1, 1),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.azure,
              anchor: GridPos(2, 2),
              shape: BlockShapes.s1x2,
              iceCount: 2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.emerald,
              anchor: GridPos(3, 2),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 9: Frozen Crossroads ──
        LevelData(
          id: 9,
          title: 'Donmuş Kavşak',
          rows: 6,
          cols: 6,
          parMoves: 7,
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 3,
              length: 2,
              color: PrismColor.violet,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 3),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.emerald,
              anchor: GridPos(0, 1),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.violet,
              anchor: GridPos(3, 1),
              shape: BlockShapes.lBottomLeft,
              iceCount: 2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.coral,
              anchor: GridPos(2, 2),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.azure,
              anchor: GridPos(4, 3),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 10: Intro to Layered Shell Blocks (Tier 4) ──
        LevelData(
          id: 10,
          title: 'Çift Kabuk',
          rows: 5,
          cols: 5,
          parMoves: 6,
          difficulty: LevelDifficulty.boss,
          tutorialTip:
              'Çift renkli bloklar önce dış kabuğun kapısından geçer, sonra iç rengi ortaya çıkar!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.left,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              innerColor: PrismColor.azure,
              anchor: GridPos(1, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.emerald,
              anchor: GridPos(0, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.amber,
              anchor: GridPos(2, 2),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.coral,
              anchor: GridPos(3, 0),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 11: Shell & L-Puzzle ──
        LevelData(
          id: 11,
          title: 'Prizma Katmanı',
          rows: 6,
          cols: 6,
          parMoves: 8,
          walls: {const GridPos(2, 2), const GridPos(3, 3)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 0,
              length: 2,
              color: PrismColor.violet,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 0,
              length: 2,
              color: PrismColor.teal,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 4,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 4,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.teal,
              innerColor: PrismColor.violet,
              anchor: GridPos(0, 3),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.coral,
              anchor: GridPos(2, 4),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.amber,
              anchor: GridPos(4, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.violet,
              anchor: GridPos(1, 0),
              shape: BlockShapes.lTopLeft,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.teal,
              anchor: GridPos(4, 3),
              shape: BlockShapes.s1x1,
            ),
          ],
        ),

        // ── LEVEL 12: Intro to Key & Lock (Tier 5) ──
        LevelData(
          id: 12,
          title: 'Anahtar & Kilit',
          rows: 5,
          cols: 5,
          parMoves: 6,
          tutorialTip: 'Anahtarlı (🔑) bloğu kapıdan geçirerek kilitli bloğu aç!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 0,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.amber,
              anchor: GridPos(0, 0),
              shape: BlockShapes.s1x2,
              isKey: true,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.coral,
              anchor: GridPos(2, 1),
              shape: BlockShapes.s1x2,
              isLocked: true,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.azure,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.emerald,
              anchor: GridPos(1, 3),
              shape: BlockShapes.s2x1,
            ),
          ],
        ),

        // ── LEVEL 13: Frost + Rail + Key Synergy ──
        LevelData(
          id: 13,
          title: 'Üçlü Düğüm',
          rows: 6,
          cols: 6,
          parMoves: 8,
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.azure,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
              isKey: true,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.coral,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s2x1,
              isLocked: true,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.amber,
              anchor: GridPos(2, 3),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.emerald,
              anchor: GridPos(4, 1),
              shape: BlockShapes.s1x2,
              iceCount: 2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.coral,
              anchor: GridPos(4, 3),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 14: Intro to Shifting Color Gate (Tier 6) ──
        LevelData(
          id: 14,
          title: 'Dönen Prizma',
          rows: 5,
          cols: 5,
          parMoves: 6,
          tutorialTip: 'Çift halkalı kapı her çıkışta sıradaki renge döner!',
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
              cycleColors: [PrismColor.coral, PrismColor.azure],
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.violet,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.emerald,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.violet,
              anchor: GridPos(0, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.coral,
              anchor: GridPos(2, 0),
              shape: BlockShapes.s1x1,
            ),
          ],
        ),

        // ── LEVEL 15: Chapter 1 Finale ──
        LevelData(
          id: 15,
          title: 'Prizma Ustası',
          rows: 6,
          cols: 6,
          parMoves: 10,
          difficulty: LevelDifficulty.hard,
          walls: {
            const GridPos(0, 0),
            const GridPos(0, 5),
            const GridPos(5, 0),
            const GridPos(5, 5),
          },
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s1x2,
              isKey: true,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              innerColor: PrismColor.amber,
              anchor: GridPos(2, 3),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.emerald,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
              iceCount: 2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.amber,
              anchor: GridPos(2, 1),
              shape: BlockShapes.s2x1,
              isLocked: true,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.coral,
              anchor: GridPos(2, 2),
              shape: BlockShapes.s1x1,
            ),
            PrismBlock(
              id: 'b6',
              color: PrismColor.emerald,
              anchor: GridPos(0, 2),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ════════════════════════════════════════════════════════════════════
        // CHAPTER 2: PRİZMA LABİRENTİ (Levels 16–25)
        // ════════════════════════════════════════════════════════════════════

        // ── LEVEL 16: Twin Doors ──
        LevelData(
          id: 16,
          title: 'İkiz Kapılar',
          rows: 5,
          cols: 5,
          parMoves: 7,
          walls: {const GridPos(2, 2)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              innerColor: PrismColor.emerald,
              anchor: GridPos(0, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              anchor: GridPos(1, 3),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.amber,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s2x1,
              iceCount: 1,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.emerald,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.amber,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 17: Ice Vault ──
        LevelData(
          id: 17,
          title: 'Buz Mahzeni',
          rows: 6,
          cols: 6,
          parMoves: 8,
          walls: {const GridPos(1, 1), const GridPos(4, 4)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.violet,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 2,
              length: 2,
              color: PrismColor.teal,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.violet,
              anchor: GridPos(0, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.teal,
              anchor: GridPos(2, 3),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.coral,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s2x1,
              iceCount: 2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.amber,
              anchor: GridPos(2, 0),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.teal,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
              iceCount: 1,
            ),
            PrismBlock(
              id: 'b6',
              color: PrismColor.violet,
              anchor: GridPos(1, 3),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 18: Royal Rail Yard ──
        LevelData(
          id: 18,
          title: 'Ray İstasyonu',
          rows: 6,
          cols: 6,
          parMoves: 8,
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 1,
              length: 2,
              color: PrismColor.azure,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 1,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 3,
              length: 2,
              color: PrismColor.emerald,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 3,
              length: 2,
              color: PrismColor.amber,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 0),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.azure,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s2x1,
              axis: AxisConstraint.verticalOnly,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.emerald,
              anchor: GridPos(2, 3),
              shape: BlockShapes.s2x1,
              axis: AxisConstraint.verticalOnly,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.amber,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
              axis: AxisConstraint.horizontalOnly,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.coral,
              anchor: GridPos(2, 4),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b6',
              color: PrismColor.azure,
              anchor: GridPos(4, 0),
              shape: BlockShapes.s1x2,
            ),
          ],
        ),

        // ── LEVEL 19: Keymaster's Prism ──
        LevelData(
          id: 19,
          title: 'Kilitli Prizma',
          rows: 6,
          cols: 6,
          parMoves: 9,
          walls: {const GridPos(2, 2), const GridPos(2, 3)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 0,
              length: 2,
              color: PrismColor.amber,
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.right,
              start: 3,
              length: 2,
              color: PrismColor.violet,
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.coral,
            ),
            ExitGate(
              id: 'g4',
              side: GateSide.left,
              start: 0,
              length: 2,
              color: PrismColor.emerald,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.emerald,
              anchor: GridPos(0, 2),
              shape: BlockShapes.s1x2,
              isKey: true,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.amber,
              anchor: GridPos(0, 0),
              shape: BlockShapes.s2x1,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.violet,
              anchor: GridPos(3, 1),
              shape: BlockShapes.s1x2,
              isLocked: true,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.coral,
              innerColor: PrismColor.violet,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.amber,
              anchor: GridPos(3, 4),
              shape: BlockShapes.s2x1,
            ),
          ],
        ),

        // ── LEVEL 20: Shifting Symmetry ──
        LevelData(
          id: 20,
          title: 'Dönen Simetri',
          rows: 6,
          cols: 6,
          parMoves: 9,
          difficulty: LevelDifficulty.boss,
          walls: {const GridPos(0, 0), const GridPos(5, 5)},
          gates: const [
            ExitGate(
              id: 'g1',
              side: GateSide.top,
              start: 2,
              length: 2,
              color: PrismColor.coral,
              cycleColors: [PrismColor.coral, PrismColor.teal],
            ),
            ExitGate(
              id: 'g2',
              side: GateSide.bottom,
              start: 2,
              length: 2,
              color: PrismColor.azure,
              cycleColors: [PrismColor.azure, PrismColor.amber],
            ),
            ExitGate(
              id: 'g3',
              side: GateSide.left,
              start: 2,
              length: 2,
              color: PrismColor.emerald,
            ),
          ],
          blocks: const [
            PrismBlock(
              id: 'b1',
              color: PrismColor.coral,
              anchor: GridPos(1, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b2',
              color: PrismColor.teal,
              anchor: GridPos(2, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b3',
              color: PrismColor.azure,
              anchor: GridPos(4, 2),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b4',
              color: PrismColor.amber,
              anchor: GridPos(3, 3),
              shape: BlockShapes.s1x2,
            ),
            PrismBlock(
              id: 'b5',
              color: PrismColor.emerald,
              anchor: GridPos(2, 0),
              shape: BlockShapes.s2x1,
              iceCount: 2,
            ),
          ],
        ),
      ];
}
