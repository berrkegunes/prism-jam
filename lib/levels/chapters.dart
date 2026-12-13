import '../core/l10n.dart';
import '../core/prism_colors.dart';

/// Signature thematic background artwork matched to each chapter's exact name.
enum ChapterMotif {
  sparks,
  prismPortal,
  glacierFrost,
  twinShells,
  lockedSpire,
  clockworkGears,
  crystalMaze,
  shadowVortex,
  oceanCurrent,
  cosmicStars,
  crownApex,
}

class CampaignChapter {
  final int index; // 0..59
  final int startLevel;
  final int endLevel;
  final String nameTr;
  final String nameEn;
  final PrismColor accentColor;
  final ChapterMotif motif;

  const CampaignChapter({
    required this.index,
    required this.startLevel,
    required this.endLevel,
    required this.nameTr,
    required this.nameEn,
    required this.accentColor,
    required this.motif,
  });

  String title(AppLocale locale) => locale == AppLocale.tr ? nameTr : nameEn;
  int get levelCount => endLevel - startLevel + 1;
}

/// 60 Named Chapters x 50 Verified Levels = 3,000 Progressive Campaign Levels!
/// Every single chapter is paired with a bespoke [ChapterMotif] backdrop matching its name.
const List<CampaignChapter> kCampaignChapters = [
  // ── Act I: Foundations (Levels 1..750, 5x5 -> 8x7) ──
  CampaignChapter(index: 0, startLevel: 1, endLevel: 50, nameTr: 'Kıvılcım', nameEn: 'First Spark', accentColor: PrismColor.amber, motif: ChapterMotif.sparks),
  CampaignChapter(index: 1, startLevel: 51, endLevel: 100, nameTr: 'Prizma Geçidi', nameEn: 'Prism Gate', accentColor: PrismColor.azure, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 2, startLevel: 101, endLevel: 150, nameTr: 'Buzul Vadisi', nameEn: 'Frost Valley', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 3, startLevel: 151, endLevel: 200, nameTr: 'Çift Kabuk', nameEn: 'Twin Shells', accentColor: PrismColor.coral, motif: ChapterMotif.twinShells),
  CampaignChapter(index: 4, startLevel: 201, endLevel: 250, nameTr: 'Kilitli Kule', nameEn: 'Locked Spire', accentColor: PrismColor.amber, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 5, startLevel: 251, endLevel: 300, nameTr: 'Dönen Çark', nameEn: 'Shifting Gears', accentColor: PrismColor.violet, motif: ChapterMotif.clockworkGears),
  CampaignChapter(index: 6, startLevel: 301, endLevel: 350, nameTr: 'Kristal Labirent', nameEn: 'Crystal Maze', accentColor: PrismColor.azure, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 7, startLevel: 351, endLevel: 400, nameTr: 'Derin Don', nameEn: 'Deep Freeze', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 8, startLevel: 401, endLevel: 450, nameTr: 'Katman Ustası', nameEn: 'Shell Master', accentColor: PrismColor.coral, motif: ChapterMotif.twinShells),
  CampaignChapter(index: 9, startLevel: 451, endLevel: 500, nameTr: 'Trafik Düğümü', nameEn: 'Gridlock Knot', accentColor: PrismColor.amber, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 10, startLevel: 501, endLevel: 550, nameTr: 'Gölge Odası', nameEn: 'Shadow Chamber', accentColor: PrismColor.violet, motif: ChapterMotif.shadowVortex),
  CampaignChapter(index: 11, startLevel: 551, endLevel: 600, nameTr: 'Kuantum Kapı', nameEn: 'Quantum Gate', accentColor: PrismColor.emerald, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 12, startLevel: 601, endLevel: 650, nameTr: 'Prizma Fırtınası', nameEn: 'Prism Storm', accentColor: PrismColor.coral, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 13, startLevel: 651, endLevel: 700, nameTr: 'Büyük Üstat', nameEn: 'Grandmaster', accentColor: PrismColor.amber, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 14, startLevel: 701, endLevel: 750, nameTr: 'Efsane Zirve', nameEn: 'Legend Apex', accentColor: PrismColor.violet, motif: ChapterMotif.crownApex),

  // ── Act II: Grand Boards (Levels 751..1500, 8x7 -> 8x8) ──
  CampaignChapter(index: 15, startLevel: 751, endLevel: 800, nameTr: 'Demir Kilit', nameEn: 'Iron Lock', accentColor: PrismColor.azure, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 16, startLevel: 801, endLevel: 850, nameTr: 'Buz Çatlağı', nameEn: 'Glacier Rift', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 17, startLevel: 851, endLevel: 900, nameTr: 'Kızıl Koridor', nameEn: 'Crimson Hall', accentColor: PrismColor.coral, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 18, startLevel: 901, endLevel: 950, nameTr: 'Altın Kavşak', nameEn: 'Golden Nexus', accentColor: PrismColor.amber, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 19, startLevel: 951, endLevel: 1000, nameTr: 'Bininci Kapı', nameEn: 'Thousandth Gate', accentColor: PrismColor.emerald, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 20, startLevel: 1001, endLevel: 1050, nameTr: 'Sekizli Arena', nameEn: 'Octa Arena', accentColor: PrismColor.violet, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 21, startLevel: 1051, endLevel: 1100, nameTr: 'Safir Düğüm', nameEn: 'Sapphire Knot', accentColor: PrismColor.azure, motif: ChapterMotif.twinShells),
  CampaignChapter(index: 22, startLevel: 1101, endLevel: 1150, nameTr: 'Kutup Fırtınası', nameEn: 'Polar Squall', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 23, startLevel: 1151, endLevel: 1200, nameTr: 'Mercan Hisarı', nameEn: 'Coral Citadel', accentColor: PrismColor.coral, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 24, startLevel: 1201, endLevel: 1250, nameTr: 'Zümrüt Sığınak', nameEn: 'Emerald Vault', accentColor: PrismColor.emerald, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 25, startLevel: 1251, endLevel: 1300, nameTr: 'Kehribar Saat', nameEn: 'Amber Clock', accentColor: PrismColor.amber, motif: ChapterMotif.clockworkGears),
  CampaignChapter(index: 26, startLevel: 1301, endLevel: 1350, nameTr: 'Mor Girdap', nameEn: 'Violet Vortex', accentColor: PrismColor.violet, motif: ChapterMotif.shadowVortex),
  CampaignChapter(index: 27, startLevel: 1351, endLevel: 1400, nameTr: 'Ayna Salon', nameEn: 'Mirror Hall', accentColor: PrismColor.azure, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 28, startLevel: 1401, endLevel: 1450, nameTr: 'Çelik Labirent', nameEn: 'Steel Labyrinth', accentColor: PrismColor.teal, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 29, startLevel: 1451, endLevel: 1500, nameTr: 'Yarı Yol Tacı', nameEn: 'Halfway Crown', accentColor: PrismColor.amber, motif: ChapterMotif.crownApex),

  // ── Act III: Titan Grids (Levels 1501..2250, 9x8 -> 9x9) ──
  CampaignChapter(index: 30, startLevel: 1501, endLevel: 1550, nameTr: 'Titan Tahtası', nameEn: 'Titan Board', accentColor: PrismColor.coral, motif: ChapterMotif.crystalMaze),
  CampaignChapter(index: 31, startLevel: 1551, endLevel: 1600, nameTr: 'Neon Kavşak', nameEn: 'Neon Junction', accentColor: PrismColor.emerald, motif: ChapterMotif.shadowVortex),
  CampaignChapter(index: 32, startLevel: 1601, endLevel: 1650, nameTr: 'Buzul Tahtı', nameEn: 'Frost Throne', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 33, startLevel: 1651, endLevel: 1700, nameTr: 'Karanlık Prizma', nameEn: 'Dark Prism', accentColor: PrismColor.violet, motif: ChapterMotif.prismPortal),
  CampaignChapter(index: 34, startLevel: 1701, endLevel: 1750, nameTr: 'Güneş Halkası', nameEn: 'Solar Ring', accentColor: PrismColor.amber, motif: ChapterMotif.sparks),
  CampaignChapter(index: 35, startLevel: 1751, endLevel: 1800, nameTr: 'Derin Akıntı', nameEn: 'Deep Current', accentColor: PrismColor.azure, motif: ChapterMotif.oceanCurrent),
  CampaignChapter(index: 36, startLevel: 1801, endLevel: 1850, nameTr: 'Kızıl Çark', nameEn: 'Scarlet Wheel', accentColor: PrismColor.coral, motif: ChapterMotif.clockworkGears),
  CampaignChapter(index: 37, startLevel: 1851, endLevel: 1900, nameTr: 'Zümrüt Kule', nameEn: 'Emerald Tower', accentColor: PrismColor.emerald, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 38, startLevel: 1901, endLevel: 1950, nameTr: 'Kristal Kasa', nameEn: 'Crystal Safe', accentColor: PrismColor.teal, motif: ChapterMotif.twinShells),
  CampaignChapter(index: 39, startLevel: 1951, endLevel: 2000, nameTr: 'İki Bin Efsanesi', nameEn: 'Two Thousand', accentColor: PrismColor.amber, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 40, startLevel: 2001, endLevel: 2050, nameTr: 'Dokuzlu Zirve', nameEn: 'Ninefold Peak', accentColor: PrismColor.violet, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 41, startLevel: 2051, endLevel: 2100, nameTr: 'Yıldız Haritası', nameEn: 'Star Chart', accentColor: PrismColor.azure, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 42, startLevel: 2101, endLevel: 2150, nameTr: 'Lav Geçidi', nameEn: 'Magma Pass', accentColor: PrismColor.coral, motif: ChapterMotif.sparks),
  CampaignChapter(index: 43, startLevel: 2151, endLevel: 2200, nameTr: 'Kuzey Tacı', nameEn: 'Boreal Crown', accentColor: PrismColor.emerald, motif: ChapterMotif.oceanCurrent),
  CampaignChapter(index: 44, startLevel: 2201, endLevel: 2250, nameTr: 'Zaman Düğümü', nameEn: 'Chrono Knot', accentColor: PrismColor.teal, motif: ChapterMotif.clockworkGears),

  // ── Act IV: Mythic Endgame (Levels 2251..3000, 9x9 -> 10x8) ──
  CampaignChapter(index: 45, startLevel: 2251, endLevel: 2300, nameTr: 'Kozmik Kale', nameEn: 'Cosmic Keep', accentColor: PrismColor.violet, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 46, startLevel: 2301, endLevel: 2350, nameTr: 'Altın Şifre', nameEn: 'Golden Cipher', accentColor: PrismColor.amber, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 47, startLevel: 2351, endLevel: 2400, nameTr: 'Gökkuşağı Ağı', nameEn: 'Spectrum Web', accentColor: PrismColor.azure, motif: ChapterMotif.shadowVortex),
  CampaignChapter(index: 48, startLevel: 2401, endLevel: 2450, nameTr: 'Alev Çemberi', nameEn: 'Ember Circle', accentColor: PrismColor.coral, motif: ChapterMotif.sparks),
  CampaignChapter(index: 49, startLevel: 2451, endLevel: 2500, nameTr: 'Usta Sınavı', nameEn: 'Master Trial', accentColor: PrismColor.emerald, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 50, startLevel: 2501, endLevel: 2550, nameTr: 'Devler Odası', nameEn: 'Giants Hall', accentColor: PrismColor.violet, motif: ChapterMotif.lockedSpire),
  CampaignChapter(index: 51, startLevel: 2551, endLevel: 2600, nameTr: 'Buzul Kalesi', nameEn: 'Ice Bastion', accentColor: PrismColor.teal, motif: ChapterMotif.glacierFrost),
  CampaignChapter(index: 52, startLevel: 2601, endLevel: 2650, nameTr: 'Yıldırım Hattı', nameEn: 'Volt Line', accentColor: PrismColor.amber, motif: ChapterMotif.sparks),
  CampaignChapter(index: 53, startLevel: 2651, endLevel: 2700, nameTr: 'Kızıl Gezegen', nameEn: 'Red Planet', accentColor: PrismColor.coral, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 54, startLevel: 2701, endLevel: 2750, nameTr: 'Derin Uzay', nameEn: 'Deep Space', accentColor: PrismColor.azure, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 55, startLevel: 2751, endLevel: 2800, nameTr: 'Zümrüt Efsane', nameEn: 'Jade Myth', accentColor: PrismColor.emerald, motif: ChapterMotif.crownApex),
  CampaignChapter(index: 56, startLevel: 2801, endLevel: 2850, nameTr: 'Nebula Kapısı', nameEn: 'Nebula Gate', accentColor: PrismColor.violet, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 57, startLevel: 2851, endLevel: 2900, nameTr: 'Kaos Mührü', nameEn: 'Chaos Seal', accentColor: PrismColor.coral, motif: ChapterMotif.twinShells),
  CampaignChapter(index: 58, startLevel: 2901, endLevel: 2950, nameTr: 'Ölümsüz Zeka', nameEn: 'Immortal Mind', accentColor: PrismColor.teal, motif: ChapterMotif.cosmicStars),
  CampaignChapter(index: 59, startLevel: 2951, endLevel: 3000, nameTr: 'Sonsuz Prizma', nameEn: 'Infinite Prism', accentColor: PrismColor.amber, motif: ChapterMotif.prismPortal),
];

CampaignChapter chapterForLevel(int levelNumber) {
  final idx = ((levelNumber - 1) ~/ 50).clamp(0, kCampaignChapters.length - 1);
  return kCampaignChapters[idx];
}
