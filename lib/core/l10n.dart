/// Lightweight, zero-dependency localization supporting Turkish (TR) and English (EN)
/// so Prism Jam launches globally for Tier-1 eCPM & IAP markets from Day 1.
enum AppLocale { tr, en }

class AppStrings {
  final AppLocale locale;
  const AppStrings(this.locale);

  bool get isTr => locale == AppLocale.tr;

  String get tagline => isTr
      ? 'Süresiz • Saf Strateji • Akıcı Zeka'
      : 'No Timer • Pure Strategy • Fluid Logic';

  String playLevel(int level) => isTr ? 'OYNA  •  SEVİYE $level' : 'PLAY  •  LEVEL $level';
  String get dailyTitle => isTr ? 'Günlük Bulmaca' : 'Daily Challenge';
  String get dailyDone => isTr ? 'Bugünkü görev tamamlandı!' : 'Today\'s puzzle complete!';
  String get dailyPrompt => isTr
      ? 'Tüm dünyayla aynı bulmacayı çöz'
      : 'Solve today\'s global puzzle';
  String get levels => isTr ? 'Bölümler' : 'Levels';
  String get themesShop => isTr ? 'Temalar & Mağaza' : 'Themes & Shop';
  String get themes => isTr ? 'Temalar' : 'Themes';
  String get shopPreview => isTr ? 'Mağaza' : 'Shop';
  String get removeAds => isTr ? 'Reklamları Kaldır' : 'Remove Ads';
  String get removeAdsDesc => isTr
      ? 'Tüm geçiş reklamlarını kalıcı kaldır'
      : 'Remove all interstitial ads forever';
  String get adsRemovedActive => isTr ? 'Reklamsız Aktif ✓' : 'Ad-Free Active ✓';
  String get owned => isTr ? 'Alındı' : 'Owned';
  String get starterPack => isTr ? 'Başlangıç Paketi' : 'Starter Pack';
  String get starterPackDesc => isTr
      ? 'Reklamsız + 500 Altın + 3 İpucu + 3 Çekiç'
      : 'No Ads + 500 Coins + 3 Hints + 3 Hammers';

  String get undo => isTr ? 'Geri Al' : 'Undo';
  String get restart => isTr ? 'Yenile' : 'Restart';
  String get hint => isTr ? 'İpucu' : 'Hint';
  String get hammer => isTr ? 'Çekiç' : 'Hammer';

  String levelHeader(int id, String title) =>
      isTr ? 'SEVİYE $id • ${title.toUpperCase()}' : 'LEVEL $id • ${title.toUpperCase()}';
  String get dailyHeader => isTr ? 'GÜNLÜK BULMACA' : 'DAILY CHALLENGE';
  String movesLabel(int m) => isTr ? 'Hamle: $m' : 'Moves: $m';
  String parTarget(int p) => isTr ? 'Hedef ≤ $p' : 'Par ≤ $p';

  String get hammerBanner => isTr
      ? 'Çekiç Modu: Parçalamak istediğin bloğa dokun'
      : 'Hammer Mode: Tap any block to shatter it';
  String get noExitSnack => isTr
      ? 'Bu durumdan çıkış yok — Geri Al veya Yenile!'
      : 'No exit from here — try Undo or Restart!';
  String get frozenLabel => isTr ? 'DONMUŞ ❄️' : 'FROZEN ❄️';
  String get lockedLabel => isTr ? 'KİLİTLİ 🔒' : 'LOCKED 🔒';
  String get shatteredLabel => isTr ? 'PARÇALANDI!' : 'SHATTERED!';
  String get shellBrokenLabel => isTr ? 'KABUK KIRILDI!' : 'SHELL CRACKED!';
  String get unlockedLabel => isTr ? 'KİLİT AÇILDI!' : 'UNLOCKED!';
  String comboLabel(int c) => isTr ? 'KOMBO x$c!' : 'COMBO x$c!';

  String get winTitle => isTr ? 'Harika Çözüm!' : 'Brilliant Clear!';
  String get dailyWinTitle => isTr ? 'Günlük Bulmaca Tamam!' : 'Daily Complete!';
  String winSubtitle(int moves, int par) => isTr
      ? '$moves hamlede tamamlandı (Hedef: $par)'
      : 'Cleared in $moves moves (Par: $par)';
  String coinsEarned(int c) => isTr ? '+$c Altın' : '+$c Coins';
  String get copyShareCard => isTr ? 'Skor Kartını Kopyala' : 'Copy Share Card';
  String get copiedShareSnack =>
      isTr ? 'Paylaşım kartı panoya kopyalandı!' : 'Result card copied to clipboard!';
  String get nextLevel => isTr ? 'Sonraki Seviye →' : 'Next Level →';
  String get backHome => isTr ? 'Ana Menüye Dön' : 'Back to Home';

  String get buyHintTitle => isTr ? 'Akıllı İpucu Al' : 'Get Smart Hint';
  String get buyHammerTitle => isTr ? 'Prizma Çekici Al' : 'Get Prism Hammer';
  String get buyHintDesc => isTr
      ? 'Çözücü en iyi sonraki hamleyi canlı olarak gösterir.'
      : 'Live solver highlights the exact optimal next move.';
  String get buyHammerDesc => isTr
      ? 'Seçtiğin herhangi bir bloğu anında parçalar.'
      : 'Instantly shatters any single block on the board.';
  String coinsCost(int c) => isTr ? '$c Altın' : '$c Coins';
  String get watchVideoFree => isTr ? 'Video İzle (Ücretsiz)' : 'Watch Ad (Free)';
  String needCoinsTheme(int price) => isTr
      ? 'Bu tema için $price altın gerekiyor!'
      : 'You need $price coins for this theme!';

  String get darkThemeTip => isTr ? 'Koyu / Açık Tema' : 'Dark / Light Theme';
  String get symbolsTip => isTr ? 'Renk Simgeleri' : 'Color Symbols';
  String get soundTip => isTr ? 'Ses Efektleri' : 'Sound Effects';
  String get languageTip => isTr ? 'Dil: TR / EN' : 'Language: EN / TR';
  String get hardLevelBadge => isTr ? 'ZOR SEVİYE' : 'HARD LEVEL';
  String get bossLevelBadge => isTr ? 'USTA SEVİYE' : 'BOSS LEVEL';
  String get doubleCoinsCta => isTr ? '2× Altın Al' : '2× Coins';
  String get doubleCoinsLabel => isTr ? '2× Altın Ödülü' : '2× Bonus Coins';
  String chapterLabel(int num) => isTr ? 'Bölüm $num' : 'Ch. $num';
  String campaignCountLabel(int total) =>
      isTr ? '$total Seviye' : '$total Levels';

  // Daily League (30-player daily competition)
  String get dailyLeagueTitle => isTr ? 'Günlük Lig' : 'Daily League';
  String get dailyLeagueSubtitle =>
      isTr ? '1. ol, gün sonu büyük ödülü kap!' : 'Finish #1 to win the daily chest!';
  String get youTag => isTr ? 'SEN' : 'YOU';
  String get xpRuleTip => isTr
      ? 'Kombo: +5 → +10 → +15 → +20 XP (bozulursa +5) • Bölüm: +15/+50 XP'
      : 'Combo: +5 → +10 → +15 → +20 XP (resets to +5) • Clear: +15/+50 XP';
  String leagueResetIn(int h, int m) =>
      isTr ? 'Sıfırlanmaya: ${h}s ${m}dk' : 'Resets in: ${h}h ${m}m';
  String rankBadge(int r) => isTr ? '#$r / 30' : '#$r / 30';
  String pointsToFirst(int diff) => isTr
      ? '1. sıraya $diff XP kaldı!'
      : '$diff XP to reach #1!';
  String get youAreFirst =>
      isTr ? 'Şu an 1. sıradasın! Yerini koru 👑' : 'You are #1! Defend your crown 👑';
  String get leagueRewardTitle => isTr ? 'Günlük Lig Ödülü!' : 'Daily League Prize!';
  String leagueFinishedAt(int rank) =>
      isTr ? 'Dünü #$rank. sırada tamamladın!' : 'You finished yesterday at #$rank!';
  String get claimPrize => isTr ? 'Ödülü Al!' : 'Claim Prize!';
  String get championPrizeLabel => isTr ? '🥇 1. Ödülü: 250🪙 + 2💡 + 2🔨' : '🥇 #1 Prize: 250🪙 + 2💡 + 2🔨';

  // Daily Login Streak (7-day repeating milestone calendar)
  String get loginStreakTitle => isTr ? 'Günlük Giriş Serisi' : 'Daily Login Streak';
  String get loginStreakSubtitle => isTr
      ? 'Her 7 günde bir BÜYÜK SANDIK kazan!'
      : 'Unlock a GRAND CHEST every 7 days!';
  String loginStreakBadge(int days) => isTr ? '$days Gün' : '${days}d';
  String loginDayLabel(int day) => isTr ? '$day. Gün' : 'Day $day';
  String get milestone7Badge => isTr ? 'BÜYÜK ÖDÜL' : 'GRAND CHEST';
  String get claimTodayReward => isTr ? 'Bugünkü Ödülü Al' : 'Claim Today\'s Gift';
  String get doubleRewardCta => isTr ? '2× Al' : '2× Claim';
  String get claimedTodayLabel => isTr ? 'Bugünkü ödül alındı ✓' : 'Claimed today ✓';
  String get closeLabel => isTr ? 'Kapat' : 'Close';
  String get backdropThemesSubtitle => isTr
      ? '14 canlı animasyonlu tema ve arka plan'
      : '14 live animated themes & backdrops';
}
