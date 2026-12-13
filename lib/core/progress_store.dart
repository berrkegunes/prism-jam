import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'daily_league.dart';
import 'l10n.dart';
import 'login_streak.dart';
import 'prism_colors.dart';
import 'sound_service.dart';

/// Persists all player progression, stars, coins, boosters, themes, locale, and daily streaks.
class ProgressStore extends ChangeNotifier {
  ProgressStore._();
  static final ProgressStore instance = ProgressStore._();

  SharedPreferences? _prefs;
  bool _loaded = false;

  int highestUnlockedLevel = 1;
  Map<int, int> starsByLevel = {};
  int coins = 50;
  int hints = 3;
  int hammers = 2;

  PrismThemeId selectedTheme = PrismThemeId.midnightNeon;
  Set<PrismThemeId> unlockedThemes = {
    PrismThemeId.midnightNeon,
    PrismThemeId.nordicLight,
  };

  AppLocale locale = AppLocale.tr;

  bool soundEnabled = true;
  bool hapticsEnabled = true;
  bool showColorSymbols = true;
  bool adsRemoved = false;

  Set<String> completedDailyDates = {};
  int dailyStreak = 0;
  int levelsCompletedSinceLastAd = 0;

  // Daily Login Streak state (7-day repeating milestone rewards!)
  int loginStreak = 0;
  String lastLoginClaimDate = '';

  // Player Profile & Daily 30-Player League state
  String playerCode = 'PR7X4';
  String playerName = '';
  int avatarId = 0;
  String leagueDateKey = '';
  int todayXp = 0;
  LeagueReward? pendingLeagueReward;

  /// Returns custom display name if chosen, otherwise player's short code.
  String get displayName =>
      playerName.trim().isNotEmpty ? playerName.trim() : playerCode;

  PrismThemeData get theme => kPrismThemes[selectedTheme]!;
  AppStrings get s => AppStrings(locale);

  int get totalStars =>
      starsByLevel.values.fold(0, (sum, stars) => sum + stars);

  Future<void> load() async {
    if (_loaded) return;
    _prefs = await SharedPreferences.getInstance();

    highestUnlockedLevel = _prefs!.getInt('highest_level') ?? 1;
    coins = _prefs!.getInt('coins') ?? 50;
    hints = _prefs!.getInt('hints') ?? 3;
    hammers = _prefs!.getInt('hammers') ?? 2;

    final themeIdx = _prefs!.getInt('selected_theme') ?? 0;
    selectedTheme = PrismThemeId
        .values[themeIdx.clamp(0, PrismThemeId.values.length - 1)];

    final unlockedRaw = _prefs!.getStringList('unlocked_themes');
    if (unlockedRaw != null) {
      unlockedThemes = unlockedRaw
          .map((s) => PrismThemeId.values.firstWhere(
                (t) => t.name == s,
                orElse: () => PrismThemeId.nordicLight,
              ))
          .toSet();
      unlockedThemes.add(PrismThemeId.nordicLight);
      unlockedThemes.add(PrismThemeId.midnightNeon);
    }

    final starsJson = _prefs!.getString('stars_by_level');
    if (starsJson != null) {
      final decoded = jsonDecode(starsJson) as Map<String, dynamic>;
      starsByLevel = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
    }

    soundEnabled = _prefs!.getBool('sound_enabled') ?? true;
    hapticsEnabled = _prefs!.getBool('haptics_enabled') ?? true;
    showColorSymbols = _prefs!.getBool('show_symbols') ?? true;
    adsRemoved = _prefs!.getBool('ads_removed') ?? false;

    final savedLocale = _prefs!.getString('app_locale');
    if (savedLocale != null) {
      locale = savedLocale == 'en' ? AppLocale.en : AppLocale.tr;
    } else {
      final sysLang = ui.PlatformDispatcher.instance.locale.languageCode;
      locale = sysLang == 'tr' ? AppLocale.tr : AppLocale.en;
    }

    completedDailyDates =
        (_prefs!.getStringList('completed_dailies') ?? const []).toSet();
    dailyStreak = _prefs!.getInt('daily_streak') ?? 0;
    loginStreak = _prefs!.getInt('login_streak') ?? 0;
    lastLoginClaimDate = _prefs!.getString('last_login_claim_date') ?? '';

    // Load or initialize Player Profile + Daily League state + check day rollover prize!
    playerCode = _prefs!.getString('player_code') ??
        DailyLeagueEngine.generatePlayerCode();
    playerName = _prefs!.getString('player_name') ?? '';
    avatarId = (_prefs!.getInt('avatar_id') ?? 0).clamp(0, 11);
    final todayStr = DailyLeagueEngine.dateKey(DateTime.now());
    final savedLeagueDate = _prefs!.getString('league_date_key') ?? todayStr;
    final savedTodayXp = _prefs!.getInt('today_xp') ?? 0;

    if (savedLeagueDate != todayStr) {
      if (savedTodayXp > 0) {
        final reward = DailyLeagueEngine.evaluateDayReward(
          finishedDateKey: savedLeagueDate,
          playerCode: playerCode,
          playerXp: savedTodayXp,
        );
        if (reward.hasPrize) {
          pendingLeagueReward = reward;
        }
      }
      leagueDateKey = todayStr;
      todayXp = 0;
    } else {
      leagueDateKey = savedLeagueDate;
      todayXp = savedTodayXp;
    }

    SoundService.instance.soundEnabled = soundEnabled;
    SoundService.instance.hapticsEnabled = hapticsEnabled;

    _loaded = true;
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setInt('highest_level', highestUnlockedLevel);
    await p.setInt('coins', coins);
    await p.setInt('hints', hints);
    await p.setInt('hammers', hammers);
    await p.setInt('selected_theme', selectedTheme.index);
    await p.setStringList(
      'unlocked_themes',
      unlockedThemes.map((e) => e.name).toList(),
    );
    await p.setString(
      'stars_by_level',
      jsonEncode(starsByLevel.map((k, v) => MapEntry(k.toString(), v))),
    );
    await p.setBool('sound_enabled', soundEnabled);
    await p.setBool('haptics_enabled', hapticsEnabled);
    await p.setBool('show_symbols', showColorSymbols);
    await p.setBool('ads_removed', adsRemoved);
    await p.setString('app_locale', locale.name);
    await p.setStringList('completed_dailies', completedDailyDates.toList());
    await p.setInt('daily_streak', dailyStreak);
    await p.setInt('login_streak', loginStreak);
    await p.setString('last_login_claim_date', lastLoginClaimDate);
    await p.setString('player_code', playerCode);
    await p.setString('player_name', playerName);
    await p.setInt('avatar_id', avatarId);
    await p.setString('league_date_key', leagueDateKey);
    await p.setInt('today_xp', todayXp);
  }

  /// Ensures day rollover if the app stays open across midnight.
  void _checkLeagueDayRollover() {
    final todayStr = DailyLeagueEngine.dateKey(DateTime.now());
    if (leagueDateKey.isNotEmpty && leagueDateKey != todayStr) {
      if (todayXp > 0) {
        final reward = DailyLeagueEngine.evaluateDayReward(
          finishedDateKey: leagueDateKey,
          playerCode: playerCode,
          playerXp: todayXp,
        );
        if (reward.hasPrize) pendingLeagueReward = reward;
      }
      leagueDateKey = todayStr;
      todayXp = 0;
    } else if (leagueDateKey.isEmpty) {
      leagueDateKey = todayStr;
    }
  }

  void addLeagueXp(int amount) {
    if (amount <= 0) return;
    _checkLeagueDayRollover();
    todayXp += amount;
    _save();
    notifyListeners();
  }

  void updateProfile({
    required String displayName,
    required int newAvatarId,
  }) {
    final clean = displayName.trim();
    playerName = clean.length > 16 ? clean.substring(0, 16) : clean;
    avatarId = newAvatarId.clamp(0, 11);
    _save();
    notifyListeners();
  }

  List<LeagueEntry> get currentLeagueEntries {
    _checkLeagueDayRollover();
    return DailyLeagueEngine.currentLeaderboard(
      now: DateTime.now(),
      playerCode: displayName,
      playerXp: todayXp,
      playerAvatarId: avatarId,
    );
  }

  LeagueEntry get myLeagueEntry =>
      currentLeagueEntries.firstWhere((e) => e.isPlayer);

  void claimPendingLeagueReward({bool doubled = false}) {
    final r = pendingLeagueReward;
    if (r == null) return;
    final mult = doubled ? 2 : 1;
    coins += r.coins * mult;
    hints += r.hints * mult;
    hammers += r.hammers * mult;
    pendingLeagueReward = null;
    _save();
    notifyListeners();
  }

  // ── Daily Login Streak (Every 7th day grants Grand Milestone Chest) ──

  bool get canClaimDailyLogin {
    final today = DailyLoginEngine.dateKey(DateTime.now());
    return lastLoginClaimDate != today;
  }

  /// Active day number in the player's continuous login streak (1, 2, ..., 7, 8, ...).
  int get activeLoginStreakDay => DailyLoginEngine.computeNextDay(
        currentStreak: loginStreak,
        lastClaimDate: lastLoginClaimDate,
        now: DateTime.now(),
      );

  LoginStreakReward claimDailyLoginReward({bool doubled = false}) {
    final now = DateTime.now();
    final today = DailyLoginEngine.dateKey(now);
    final nextDay = DailyLoginEngine.computeNextDay(
      currentStreak: loginStreak,
      lastClaimDate: lastLoginClaimDate,
      now: now,
    );
    final reward = DailyLoginEngine.rewardForDay(nextDay);
    if (lastLoginClaimDate == today) return reward;

    final mult = doubled ? 2 : 1;
    coins += reward.coins * mult;
    hints += reward.hints * mult;
    hammers += reward.hammers * mult;
    loginStreak = nextDay;
    lastLoginClaimDate = today;
    _save();
    notifyListeners();
    return reward;
  }

  int recordLevelWin({
    required int levelNumber,
    required int moves,
    required int parMoves,
    required bool isDaily,
    int difficultyBonusMultiplier = 1, // 1=normal, 2=hard(1.5x), 3=boss(2x)
    String? dailyDateKey,
  }) {
    final stars = moves <= parMoves
        ? 3
        : (moves <= parMoves + 3 ? 2 : 1);

    // Balanced economy: 6/8/10 coins on Normal, 9/12/15 on Hard, 12/16/20 on Boss
    int coinReward = 4 + stars * 2;
    if (difficultyBonusMultiplier == 2) {
      coinReward = (coinReward * 1.5).round();
    } else if (difficultyBonusMultiplier >= 3) {
      coinReward *= 2;
    }

    if (isDaily && dailyDateKey != null) {
      if (!completedDailyDates.contains(dailyDateKey)) {
        completedDailyDates.add(dailyDateKey);
        dailyStreak += 1;
        coinReward += 25;
      }
    } else {
      final prev = starsByLevel[levelNumber] ?? 0;
      if (stars > prev) {
        starsByLevel[levelNumber] = stars;
      }
      if (levelNumber >= highestUnlockedLevel) {
        highestUnlockedLevel = levelNumber + 1;
      }
    }

    coins += coinReward;
    levelsCompletedSinceLastAd += 1;
    _save();
    notifyListeners();
    return coinReward;
  }

  bool isDailyCompleted(DateTime date) {
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return completedDailyDates.contains(key);
  }

  bool consumeHint() {
    if (hints <= 0) return false;
    hints -= 1;
    _save();
    notifyListeners();
    return true;
  }

  bool consumeHammer() {
    if (hammers <= 0) return false;
    hammers -= 1;
    _save();
    notifyListeners();
    return true;
  }

  void grantHints(int amount) {
    hints += amount;
    _save();
    notifyListeners();
  }

  void grantHammers(int amount) {
    hammers += amount;
    _save();
    notifyListeners();
  }

  void grantCoins(int amount) {
    coins += amount;
    _save();
    notifyListeners();
  }

  bool buyBoosterWithCoins({required bool isHint, int cost = 40}) {
    if (coins < cost) return false;
    coins -= cost;
    if (isHint) {
      hints += 1;
    } else {
      hammers += 1;
    }
    _save();
    notifyListeners();
    return true;
  }

  /// Keep real theme locks & purchase confirmation dialog active everywhere.
  static bool get debugFreeThemes => false;

  bool isThemeUnlocked(PrismThemeId id) =>
      debugFreeThemes || unlockedThemes.contains(id);

  bool selectOrUnlockTheme(PrismThemeId id) {
    if (isThemeUnlocked(id)) {
      selectedTheme = id;
      _save();
      notifyListeners();
      return true;
    }
    final price = kPrismThemes[id]!.priceCoins;
    if (coins >= price) {
      coins -= price;
      unlockedThemes.add(id);
      selectedTheme = id;
      _save();
      notifyListeners();
      return true;
    }
    return false;
  }

  void toggleSound() {
    soundEnabled = !soundEnabled;
    SoundService.instance.soundEnabled = soundEnabled;
    _save();
    notifyListeners();
  }

  void toggleHaptics() {
    hapticsEnabled = !hapticsEnabled;
    SoundService.instance.hapticsEnabled = hapticsEnabled;
    _save();
    notifyListeners();
  }

  void toggleColorSymbols() {
    showColorSymbols = !showColorSymbols;
    _save();
    notifyListeners();
  }

  void toggleDarkMode() {
    selectedTheme = theme.isDark
        ? PrismThemeId.nordicLight
        : PrismThemeId.midnightNeon;
    _save();
    notifyListeners();
  }

  void toggleLocale() {
    locale = locale == AppLocale.tr ? AppLocale.en : AppLocale.tr;
    _save();
    notifyListeners();
  }

  void setAdsRemoved(bool value) {
    adsRemoved = value;
    _save();
    notifyListeners();
  }
}
