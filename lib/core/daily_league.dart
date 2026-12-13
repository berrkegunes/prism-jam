import 'dart:math' as math;
import 'prism_colors.dart';

class LeagueEntry {
  final String code;
  final int xp;
  final bool isPlayer;
  final PrismColor avatarColor;
  final int avatarId;
  final int rank;

  const LeagueEntry({
    required this.code,
    required this.xp,
    required this.isPlayer,
    required this.avatarColor,
    this.avatarId = 0,
    required this.rank,
  });
}

class LeagueReward {
  final String dateKey;
  final int finalRank;
  final int finalXp;
  final int coins;
  final int hints;
  final int hammers;

  const LeagueReward({
    required this.dateKey,
    required this.finalRank,
    required this.finalXp,
    required this.coins,
    required this.hints,
    required this.hammers,
  });

  bool get hasPrize => coins > 0 || hints > 0 || hammers > 0;
}

/// Zero-backend, deterministic 30-player Daily League engine.
/// Generates 29 alphanumeric rival codes (e.g. XG5H3) each day whose XP grows
/// organically across the 24-hour cycle to create engaging daily competition.
class DailyLeagueEngine {
  static const int totalPlayers = 30;
  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  /// Generates a permanent 5-char player code like "P7K4M".
  static String generatePlayerCode([int? seed]) {
    final rng = math.Random(seed);
    final sb = StringBuffer();
    for (int i = 0; i < 5; i++) {
      sb.write(_codeChars[rng.nextInt(_codeChars.length)]);
    }
    return sb.toString();
  }

  /// Combo XP rule:
  /// 1st exit = +5 XP, 2nd consecutive combo = +10 XP, 3rd = +15 XP ... up to +30 XP.
  /// Resets back to +5 XP whenever the combo chain breaks.
  static int xpForExitCombo(int comboCount) {
    final clamped = comboCount.clamp(1, 6);
    return clamped * 5;
  }

  /// Builds the full 30-player sorted leaderboard for [dateKeyStr].
  /// [dayProgress] is in [0.0, 1.0] representing elapsed fraction of the day
  /// (use 1.0 when evaluating final end-of-day standings for yesterday).
  static List<LeagueEntry> buildLeaderboard({
    required String dateKeyStr,
    required String playerCode,
    required int playerXp,
    required double dayProgress,
    int playerAvatarId = 0,
  }) {
    int hash = 2166136261;
    for (final cu in dateKeyStr.codeUnits) {
      hash ^= cu;
      hash = (hash * 16777619) & 0x7FFFFFFF;
    }
    final rng = math.Random(hash ^ 0x4C454147);

    // Smooth S-curve progress across the day so morning leader is approachable
    // (~25-35% of final) and evening competition heats up naturally.
    final p = dayProgress.clamp(0.05, 1.0);
    final timeCurve = 0.22 + 0.78 * math.pow(p, 0.85);

    final usedCodes = <String>{playerCode};
    final raw = <({String code, int xp, bool isPlayer, PrismColor color, int avatarId})>[
      (
        code: playerCode,
        xp: playerXp,
        isPlayer: true,
        color: PrismColor.emerald,
        avatarId: playerAvatarId,
      ),
    ];

    // 29 rivals spread across realistic competitive tiers:
    // Top 3 contenders (high but very beatable with combos!),
    // Mid pack (#4..#15), Casual pack (#16..#29).
    for (int i = 0; i < totalPlayers - 1; i++) {
      String code;
      do {
        final sb = StringBuffer();
        for (int k = 0; k < 5; k++) {
          sb.write(_codeChars[rng.nextInt(_codeChars.length)]);
        }
        code = sb.toString();
      } while (!usedCodes.add(code));

      int finalTargetXp;
      if (i == 0) {
        // #1 pace setter: ~520..680 XP by midnight (beatable with ~10-15 combo-rich levels!)
        finalTargetXp = 520 + rng.nextInt(160);
      } else if (i < 4) {
        // Podium contenders: ~360..510 XP
        finalTargetXp = 360 + rng.nextInt(150);
      } else if (i < 12) {
        // Active climbers: ~190..355 XP
        finalTargetXp = 190 + rng.nextInt(165);
      } else if (i < 22) {
        // Regular players: ~75..185 XP
        finalTargetXp = 75 + rng.nextInt(110);
      } else {
        // Light casuals: ~15..70 XP
        finalTargetXp = 15 + rng.nextInt(55);
      }

      // Per-rival slight timing variance so rivals feel alive
      final phaseBoost = 0.85 + rng.nextDouble() * 0.30;
      final currentXp = ((finalTargetXp * timeCurve * phaseBoost).round() ~/ 5) * 5;
      final avatarColor = PrismColor.values[rng.nextInt(PrismColor.values.length)];
      final rivalAvatarId = rng.nextInt(12);

      raw.add((
        code: code,
        xp: currentXp.clamp(5, finalTargetXp),
        isPlayer: false,
        color: avatarColor,
        avatarId: rivalAvatarId,
      ));
    }

    // Sort descending by XP; ties favor the player slightly for great UX!
    raw.sort((a, b) {
      final cmp = b.xp.compareTo(a.xp);
      if (cmp != 0) return cmp;
      if (a.isPlayer) return -1;
      if (b.isPlayer) return 1;
      return a.code.compareTo(b.code);
    });

    return List<LeagueEntry>.generate(raw.length, (idx) {
      final e = raw[idx];
      return LeagueEntry(
        code: e.code,
        xp: e.xp,
        isPlayer: e.isPlayer,
        avatarColor: e.color,
        avatarId: e.avatarId,
        rank: idx + 1,
      );
    });
  }

  /// Evaluates today's live leaderboard using current wall-clock time.
  static List<LeagueEntry> currentLeaderboard({
    required DateTime now,
    required String playerCode,
    required int playerXp,
    int playerAvatarId = 0,
  }) {
    final minutesElapsed = now.hour * 60 + now.minute;
    final progress = (minutesElapsed / 1440.0).clamp(0.05, 1.0);
    return buildLeaderboard(
      dateKeyStr: dateKey(now),
      playerCode: playerCode,
      playerXp: playerXp,
      dayProgress: progress,
      playerAvatarId: playerAvatarId,
    );
  }

  /// Calculates the end-of-day prize for a finished day's standings.
  static LeagueReward evaluateDayReward({
    required String finishedDateKey,
    required String playerCode,
    required int playerXp,
  }) {
    final finalBoard = buildLeaderboard(
      dateKeyStr: finishedDateKey,
      playerCode: playerCode,
      playerXp: playerXp,
      dayProgress: 1.0,
    );
    final me = finalBoard.firstWhere((e) => e.isPlayer);

    if (playerXp <= 0) {
      return LeagueReward(
        dateKey: finishedDateKey,
        finalRank: me.rank,
        finalXp: 0,
        coins: 0,
        hints: 0,
        hammers: 0,
      );
    }

    if (me.rank == 1) {
      return LeagueReward(
        dateKey: finishedDateKey,
        finalRank: 1,
        finalXp: playerXp,
        coins: 250,
        hints: 2,
        hammers: 2,
      );
    } else if (me.rank == 2) {
      return LeagueReward(
        dateKey: finishedDateKey,
        finalRank: 2,
        finalXp: playerXp,
        coins: 150,
        hints: 1,
        hammers: 1,
      );
    } else if (me.rank == 3) {
      return LeagueReward(
        dateKey: finishedDateKey,
        finalRank: 3,
        finalXp: playerXp,
        coins: 100,
        hints: 1,
        hammers: 0,
      );
    } else if (me.rank <= 10) {
      return LeagueReward(
        dateKey: finishedDateKey,
        finalRank: me.rank,
        finalXp: playerXp,
        coins: 50,
        hints: 0,
        hammers: 0,
      );
    }
    return LeagueReward(
      dateKey: finishedDateKey,
      finalRank: me.rank,
      finalXp: playerXp,
      coins: 0,
      hints: 0,
      hammers: 0,
    );
  }

  /// Time remaining until midnight local reset.
  static Duration timeUntilReset(DateTime now) {
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    return nextMidnight.difference(now);
  }
}
