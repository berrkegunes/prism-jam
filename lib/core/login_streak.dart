import 'dart:math' as math;

/// Reward granted for a specific day in the Daily Login Streak.
/// Every multiple of 7 (Day 7, 14, 21, 28, ...) awards a Grand Milestone Chest!
class LoginStreakReward {
  final int dayNumber; // 1, 2, 3, ..., 7, 8, ..., 14, ...
  final int dayInCycle; // 1..7
  final bool isMilestone7;
  final int coins;
  final int hints;
  final int hammers;

  const LoginStreakReward({
    required this.dayNumber,
    required this.dayInCycle,
    required this.isMilestone7,
    required this.coins,
    required this.hints,
    required this.hammers,
  });
}

class DailyLoginEngine {
  static String dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  /// Returns yesterday's YYYY-MM-DD key using local calendar math.
  static String yesterdayKey(DateTime now) {
    final y = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    return dateKey(y);
  }

  /// Computes the next streak day if the player claims today.
  /// - Same day already claimed -> returns current streak
  /// - Claimed yesterday -> currentStreak + 1
  /// - Missed 1+ days (or first time) -> resets cleanly to 1
  static int computeNextDay({
    required int currentStreak,
    required String lastClaimDate,
    required DateTime now,
  }) {
    final today = dateKey(now);
    if (lastClaimDate == today) return math.max(1, currentStreak);
    if (lastClaimDate == yesterdayKey(now) && currentStreak > 0) {
      return currentStreak + 1;
    }
    return 1;
  }

  /// Evaluates the reward for any absolute streak day (1, 2, ..., 7, ..., 14, ...).
  /// Multiples of 7 grant an escalating Grand Milestone Chest!
  static LoginStreakReward rewardForDay(int dayNumber) {
    final safeDay = math.max(1, dayNumber);
    final dayInCycle = ((safeDay - 1) % 7) + 1;
    final weekIndex = (safeDay - 1) ~/ 7; // 0 for days 1..7, 1 for 8..14, ...

    switch (dayInCycle) {
      case 1:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 1,
          isMilestone7: false,
          coins: 15,
          hints: 0,
          hammers: 0,
        );
      case 2:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 2,
          isMilestone7: false,
          coins: 20,
          hints: 0,
          hammers: 0,
        );
      case 3:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 3,
          isMilestone7: false,
          coins: 10,
          hints: 1,
          hammers: 0,
        );
      case 4:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 4,
          isMilestone7: false,
          coins: 25,
          hints: 0,
          hammers: 0,
        );
      case 5:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 5,
          isMilestone7: false,
          coins: 10,
          hints: 0,
          hammers: 1,
        );
      case 6:
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 6,
          isMilestone7: false,
          coins: 35,
          hints: 0,
          hammers: 0,
        );
      default:
        // Day 7, 14, 21, 28... GRAND MILESTONE CHEST!
        final bonusCoins = math.min(120, weekIndex * 30);
        final bonusHints = weekIndex >= 1 ? 3 : 2;
        return LoginStreakReward(
          dayNumber: safeDay,
          dayInCycle: 7,
          isMilestone7: true,
          coins: 120 + bonusCoins,
          hints: bonusHints,
          hammers: 2,
        );
    }
  }

  /// Returns all 7 rewards for the current 7-day block containing [activeDay].
  /// Example: activeDay = 9 -> returns rewards for Days 8..14 (milestone Day 14!).
  static List<LoginStreakReward> currentWeekRewards(int activeDay) {
    final safe = math.max(1, activeDay);
    final weekStart = ((safe - 1) ~/ 7) * 7 + 1;
    return List.generate(7, (i) => rewardForDay(weekStart + i));
  }
}
