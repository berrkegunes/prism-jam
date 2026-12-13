import 'package:flutter/material.dart';
import '../core/daily_league.dart';
import '../core/player_avatars.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import '../engine/level_generator.dart';
import '../engine/models.dart';
import '../levels/chapters.dart';
import '../monetization/ad_config.dart';
import '../monetization/monetization_service.dart';
import 'daily_streak_screen.dart';
import 'game_screen.dart';
import 'profile_sheet.dart';
import 'tactile_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _maybeShowLeagueRewardDialog();
      }
    });
  }

  void _openDailyStreakScreen() {
    SoundService.instance.playUiTap();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, _, _) =>
            const DailyStreakScreen(autoContinueHome: false),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  void _maybeShowLeagueRewardDialog() {
    final store = ProgressStore.instance;
    final reward = store.pendingLeagueReward;
    if (reward == null || !reward.hasPrize || !mounted) return;

    final theme = store.theme;
    final s = store.s;
    SoundService.instance.playWin();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: theme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: kPrismColorSpecs[PrismColor.amber]!.main,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                reward.finalRank == 1
                    ? '🏆'
                    : (reward.finalRank == 2
                        ? '🥈'
                        : (reward.finalRank == 3 ? '🥉' : '🏅')),
                style: const TextStyle(fontSize: 52),
              ),
              const SizedBox(height: 8),
              Text(
                s.leagueRewardTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.leagueFinishedAt(reward.finalRank),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (reward.coins > 0)
                    GameStatBadge(
                      icon: Icons.monetization_on_rounded,
                      iconColor: const Color(0xFFFFB020),
                      value: '+${reward.coins}',
                      theme: theme,
                    ),
                  if (reward.hints > 0)
                    GameStatBadge(
                      icon: Icons.lightbulb_rounded,
                      iconColor: const Color(0xFFFFA91F),
                      value: '+${reward.hints}',
                      theme: theme,
                    ),
                  if (reward.hammers > 0)
                    GameStatBadge(
                      icon: Icons.hardware_rounded,
                      iconColor: const Color(0xFFFF4D6D),
                      value: '+${reward.hammers}',
                      theme: theme,
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TactileButton.surface(
                      theme: theme,
                      width: double.infinity,
                      borderRadius: 16,
                      lipHeight: 4.5,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onTap: () {
                        SoundService.instance.playUiTap();
                        store.claimPendingLeagueReward(doubled: false);
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        s.claimPrize,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TactileButton.prism(
                      color: PrismColor.amber,
                      width: double.infinity,
                      borderRadius: 16,
                      lipHeight: 4.5,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onTap: () async {
                        SoundService.instance.playUiTap();
                        final ok = await MonetizationService.instance
                            .showRewardedAd(
                          ctx,
                          rewardLabel: '2× ${s.leagueRewardTitle}',
                        );
                        if (ok) {
                          store.claimPendingLeagueReward(doubled: true);
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.play_circle_filled_rounded,
                              color: Colors.white, size: 17),
                          const SizedBox(width: 5),
                          Text(
                            s.doubleCoinsCta,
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
      ),
    );
  }

  void _openDailyLeague(BuildContext context) {
    SoundService.instance.playUiTap();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ProgressStore.instance.theme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _DailyLeagueSheet(),
    );
  }

  void _openLevel(BuildContext context, int levelNum) {
    SoundService.instance.playUiTap();
    final level = LevelRepository.getLevel(levelNum);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(level: level)),
    );
  }

  void _openDaily(BuildContext context) {
    SoundService.instance.playUiTap();
    final daily = LevelRepository.getDailyLevel(DateTime.now());
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(level: daily)),
    );
  }

  void _openLevelPicker(BuildContext context) {
    SoundService.instance.playUiTap();
    final theme = ProgressStore.instance.theme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ChapterLevelPickerSheet(
        onSelectLevel: (lv) => _openLevel(context, lv),
      ),
    );
  }

  void _openShopAndThemes(BuildContext context) {
    SoundService.instance.playUiTap();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ProgressStore.instance.theme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _ThemesAndShopSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProgressStore.instance,
      builder: (context, _) {
        final store = ProgressStore.instance;
        final theme = store.theme;
        final s = store.s;
        final todayDone = store.isDailyCompleted(DateTime.now());

        return Scaffold(
          body: PrismBackdrop(
            theme: theme,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    child: Column(
                      children: [
                        // Top HUD Bar: Coins, Stars + Dark/Light + Locale + Sound
                        Row(
                          children: [
                            GameStatBadge(
                              icon: Icons.monetization_on_rounded,
                              iconColor: const Color(0xFFFFB020),
                              value: '${store.coins}',
                              theme: theme,
                            ),
                            const SizedBox(width: 8),
                            GameStatBadge(
                              icon: Icons.star_rounded,
                              iconColor: const Color(0xFFFFB020),
                              value: '${store.totalStars}',
                              theme: theme,
                            ),
                            const Spacer(),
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
                            TactileButton.surface(
                              theme: theme,
                              onTap: () {
                                SoundService.instance.playUiTap();
                                store.toggleLocale();
                              },
                              width: 44,
                              height: 46,
                              borderRadius: 14,
                              lipHeight: 4.0,
                              padding: EdgeInsets.zero,
                              child: Text(
                                store.locale.name.toUpperCase(),
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TactileIconButton(
                              icon: store.soundEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              theme: theme,
                              tooltip: s.soundTip,
                              onTap: store.toggleSound,
                            ),
                          ],
                        ),

                        const Spacer(flex: 2),

                        // Hero Sculpted Prism Emblem + Wordmark
                        const _PrismHeroEmblem(),
                        const SizedBox(height: 18),
                        Text(
                          'PRISM JAM',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.2,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(
                                    alpha: theme.isDark ? 0.55 : 0.10),
                                offset: const Offset(0, 4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: theme.surfaceCard.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: theme.surfaceBorder),
                          ),
                          child: Text(
                            s.tagline,
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Interactive Player Profile Pill + Daily Login Streak Pill
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            GestureDetector(
                              onTap: () {
                                SoundService.instance.playUiTap();
                                showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => const ProfileEditSheet(),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
                                decoration: BoxDecoration(
                                  color: theme.surfaceCard.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: theme.accent.withValues(alpha: 0.55),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PrismAvatarBadge(
                                      avatarId: store.avatarId,
                                      size: 26,
                                      borderWidth: 1.6,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      store.displayName,
                                      style: TextStyle(
                                        color: theme.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Icon(
                                      Icons.edit_rounded,
                                      size: 13,
                                      color: theme.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _openDailyStreakScreen,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: store.canClaimDailyLogin
                                      ? kPrismColorSpecs[PrismColor.amber]!
                                          .main
                                          .withValues(alpha: 0.22)
                                      : theme.surfaceCard.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: store.canClaimDailyLogin
                                        ? kPrismColorSpecs[PrismColor.amber]!.main
                                        : theme.surfaceBorder,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_fire_department_rounded,
                                  size: 17,
                                  color: kPrismColorSpecs[PrismColor.amber]!.main,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${s.loginStreakTitle}: ${s.loginStreakBadge(store.loginStreak)}',
                                  style: TextStyle(
                                    color: theme.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (store.canClaimDailyLogin) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color:
                                          kPrismColorSpecs[PrismColor.coral]!.main,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                        const Spacer(flex: 2),

                        // Primary 3D Emerald Play CTA
                        TactileButton.prism(
                          color: PrismColor.emerald,
                          width: double.infinity,
                          borderRadius: 22,
                          lipHeight: 6.0,
                          padding: const EdgeInsets.symmetric(vertical: 19),
                          onTap: () =>
                              _openLevel(context, store.highestUnlockedLevel),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded,
                                  color: Colors.white, size: 32),
                              const SizedBox(width: 8),
                              Text(
                                s.playLevel(store.highestUnlockedLevel),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // High-Contrast 3D Daily Challenge Card
                        TactileButton.surface(
                          theme: theme,
                          width: double.infinity,
                          borderRadius: 20,
                          lipHeight: 5.0,
                          highlightBorder: todayDone
                              ? kPrismColorSpecs[PrismColor.emerald]!.main
                              : kPrismColorSpecs[PrismColor.coral]!
                                  .main
                                  .withValues(alpha: 0.65),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          onTap: () => _openDaily(context),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: todayDone
                                        ? [
                                            kPrismColorSpecs[
                                                    PrismColor.emerald]!
                                                .light,
                                            kPrismColorSpecs[
                                                    PrismColor.emerald]!
                                                .main,
                                          ]
                                        : [
                                            kPrismColorSpecs[PrismColor.coral]!
                                                .light,
                                            kPrismColorSpecs[PrismColor.coral]!
                                                .main,
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (todayDone
                                              ? kPrismColorSpecs[
                                                      PrismColor.emerald]!
                                                  .dark
                                              : kPrismColorSpecs[
                                                      PrismColor.coral]!
                                                  .dark)
                                          .withValues(alpha: 0.7),
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  todayDone
                                      ? Icons.check_rounded
                                      : Icons.local_fire_department_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.dailyTitle,
                                      style: TextStyle(
                                        color: theme.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      todayDone ? s.dailyDone : s.dailyPrompt,
                                      style: TextStyle(
                                        color: theme.textSecondary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFA91F)
                                      .withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFFA91F)
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Text(
                                  '🔥 ${store.dailyStreak}',
                                  style: TextStyle(
                                    color: theme.textPrimary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // High-Contrast 3D Daily 30-Player League Card
                        Builder(builder: (_) {
                          final entries = store.currentLeagueEntries;
                          final me = entries.firstWhere((e) => e.isPlayer);
                          final leader = entries.first;
                          final gapToFirst =
                              (leader.xp - me.xp + 5).clamp(5, 9999);
                          return TactileButton.surface(
                            theme: theme,
                            width: double.infinity,
                            borderRadius: 20,
                            lipHeight: 5.0,
                            highlightBorder: kPrismColorSpecs[PrismColor.amber]!
                                .main
                                .withValues(alpha: 0.7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            onTap: () => _openDailyLeague(context),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        kPrismColorSpecs[PrismColor.amber]!
                                            .light,
                                        kPrismColorSpecs[PrismColor.amber]!
                                            .main,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            kPrismColorSpecs[PrismColor.amber]!
                                                .dark
                                                .withValues(alpha: 0.7),
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.dailyLeagueTitle,
                                        style: TextStyle(
                                          color: theme.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        me.rank == 1
                                            ? s.youAreFirst
                                            : s.pointsToFirst(gapToFirst),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: theme.textSecondary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kPrismColorSpecs[
                                                PrismColor.emerald]!
                                            .main
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: kPrismColorSpecs[
                                                  PrismColor.emerald]!
                                              .main
                                              .withValues(alpha: 0.55),
                                        ),
                                      ),
                                      child: Text(
                                        s.rankBadge(me.rank),
                                        style: TextStyle(
                                          color: theme.textPrimary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${me.xp} XP',
                                      style: TextStyle(
                                        color: theme.textSecondary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 12),

                        // Distinct Colored 3D Secondary Actions: Levels (Azure) + Themes (Violet)
                        Row(
                          children: [
                            Expanded(
                              child: TactileButton.prism(
                                color: PrismColor.azure,
                                width: double.infinity,
                                borderRadius: 18,
                                lipHeight: 5.0,
                                glowing: false,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                onTap: () => _openLevelPicker(context),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.grid_view_rounded,
                                        color: Colors.white, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      s.levels,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TactileButton.prism(
                                color: PrismColor.violet,
                                width: double.infinity,
                                borderRadius: 18,
                                lipHeight: 5.0,
                                glowing: false,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                onTap: () => _openShopAndThemes(context),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.palette_rounded,
                                        color: Colors.white, size: 20),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        s.themesShop,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const Spacer(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PrismHeroEmblem extends StatelessWidget {
  const _PrismHeroEmblem();

  @override
  Widget build(BuildContext context) {
    Widget tile(PrismColor c, double w, double h) {
      final s = kPrismColorSpecs[c]!;
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [s.light, s.main],
          ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(color: s.dark, offset: const Offset(0, 5)),
            BoxShadow(
              color: s.main.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        children: [
          Positioned(left: 4, top: 4, child: tile(PrismColor.coral, 64, 35)),
          Positioned(right: 4, top: 4, child: tile(PrismColor.azure, 35, 64)),
          Positioned(
              left: 4, bottom: 9, child: tile(PrismColor.emerald, 35, 62)),
          Positioned(
              right: 4, bottom: 9, child: tile(PrismColor.amber, 64, 35)),
        ],
      ),
    );
  }
}

class _ThemesAndShopSheet extends StatelessWidget {
  const _ThemesAndShopSheet();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProgressStore.instance,
      builder: (context, _) {
        final store = ProgressStore.instance;
        final theme = store.theme;
        final s = store.s;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.84,
          maxChildSize: 0.94,
          minChildSize: 0.55,
          builder: (ctx, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: theme.textSecondary.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.themes,
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            s.backdropThemesSubtitle,
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GameStatBadge(
                      icon: Icons.monetization_on_rounded,
                      iconColor: const Color(0xFFFFB020),
                      value: '${store.coins}',
                      theme: theme,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (ProgressStore.debugFreeThemes)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D68F).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF00D68F).withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          s.isTr
                              ? '✨ Deneme: Tüm Temalar Ücretsiz'
                              : '✨ Preview: All Themes Free',
                          style: TextStyle(
                            color: theme.isDark
                                ? const Color(0xFF5CF2C2)
                                : const Color(0xFF008F60),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const Spacer(),
                    TactileButton.surface(
                      theme: theme,
                      lipHeight: 3,
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      onTap: () {
                        SoundService.instance.playUiTap();
                        store.toggleColorSymbols();
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            store.showColorSymbols
                                ? Icons.category_rounded
                                : Icons.crop_square_rounded,
                            color: theme.accent,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.symbolsTip,
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.only(bottom: 18),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.58,
                        children: kThemeShopOrder.map((id) {
                          final t = kPrismThemes[id]!;
                          final unlocked = store.isThemeUnlocked(id);
                          final selected = store.selectedTheme == id;
                          return GestureDetector(
                            onTap: () {
                              SoundService.instance.playUiTap();
                              if (unlocked) {
                                store.selectOrUnlockTheme(id);
                              } else {
                                _showThemePurchaseConfirmDialog(
                                    context, store, t);
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected ? t.accent : t.surfaceBorder,
                                  width: selected ? 2.4 : 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: t.boardFrameEdge,
                                    offset: const Offset(0, 4),
                                  ),
                                  if (selected)
                                    BoxShadow(
                                      color: t.accent.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                    ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: PrismBackdrop(
                                  theme: t,
                                  compactCard: true,
                                  child: Stack(
                                    children: [
                                      // Subtle bottom readability gradient so title & price pop over artwork
                                      Positioned.fill(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                (t.isDark
                                                        ? Colors.black
                                                        : Colors.white)
                                                    .withValues(
                                                        alpha: t.isDark
                                                            ? 0.52
                                                            : 0.62),
                                              ],
                                              stops: const [0.25, 1.0],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Container(
                                                  width: 26,
                                                  height: 26,
                                                  decoration: BoxDecoration(
                                                    color: t.accent,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.7),
                                                      width: 1.4,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    selected
                                                        ? Icons.check_rounded
                                                        : (unlocked
                                                            ? Icons
                                                                .palette_rounded
                                                            : Icons
                                                                .lock_rounded),
                                                    color: Colors.white,
                                                    size: 14,
                                                  ),
                                                ),
                                                if (!unlocked)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                              0xFF10172B)
                                                          .withValues(
                                                              alpha: 0.85),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      border: Border.all(
                                                        color: const Color(
                                                                0xFFFFB020)
                                                            .withValues(
                                                                alpha: 0.75),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '🪙 ${t.priceCoins}',
                                                      style: const TextStyle(
                                                        color:
                                                            Color(0xFFFFCF6E),
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  t.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: t.textPrimary,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                Text(
                                                  t.subtitle,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: t.textSecondary,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        s.shopPreview,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Starter Pack Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.gridCell,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: kPrismColorSpecs[PrismColor.amber]!
                                  .main
                                  .withValues(alpha: 0.6),
                              width: 1.5),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                color: Color(0xFFFFA91F), size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.starterPack,
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    s.starterPackDesc,
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TactileButton.prism(
                              color: PrismColor.amber,
                              borderRadius: 12,
                              lipHeight: 3.5,
                              glowing: false,
                              enabled: !store.adsRemoved,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              onTap: () async {
                                await MonetizationService.instance
                                    .purchaseStarterPack(context);
                              },
                              child: Text(
                                store.adsRemoved
                                    ? s.owned
                                    : MonetizationService.instance.priceLabel(
                                        IapProductIds.starterPack, '\$1.99'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Remove Ads Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.gridCell,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.block_rounded,
                                color: Color(0xFFFF4D6D), size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    store.adsRemoved
                                        ? s.adsRemovedActive
                                        : s.removeAds,
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    s.removeAdsDesc,
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TactileButton.prism(
                              color: PrismColor.coral,
                              borderRadius: 12,
                              lipHeight: 3.5,
                              glowing: false,
                              enabled: !store.adsRemoved,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              onTap: () async {
                                await MonetizationService.instance
                                    .purchaseRemoveAds(context);
                              },
                              child: Text(
                                store.adsRemoved
                                    ? s.owned
                                    : MonetizationService.instance.priceLabel(
                                        IapProductIds.removeAds, '\$3.99'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            SoundService.instance.playUiTap();
                            MonetizationService.instance
                                .restorePurchases(context);
                          },
                          icon: Icon(Icons.restore_rounded,
                              size: 16, color: theme.textSecondary),
                          label: Text(
                            s.isTr
                                ? 'Satın Alımları Geri Yükle'
                                : 'Restore Purchases',
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showThemePurchaseConfirmDialog(
    BuildContext context,
    ProgressStore store,
    PrismThemeData targetTheme,
  ) {
    final activeTheme = store.theme;
    final s = store.s;
    final canAfford = store.coins >= targetTheme.priceCoins;
    final missing = targetTheme.priceCoins - store.coins;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: activeTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(
            color: targetTheme.accent.withValues(alpha: 0.7),
            width: 1.8,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Big LIVE animated theme preview card!
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 138,
                  width: double.infinity,
                  child: PrismBackdrop(
                    theme: targetTheme,
                    compactCard: true,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  (targetTheme.isDark
                                          ? Colors.black
                                          : Colors.white)
                                      .withValues(alpha: 0.62),
                                ],
                                stops: const [0.3, 1.0],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10172B)
                                  .withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFFB020)
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                            child: Text(
                              '🪙 ${targetTheme.priceCoins}',
                              style: const TextStyle(
                                color: Color(0xFFFFCF6E),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                targetTheme.name,
                                style: TextStyle(
                                  color: targetTheme.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                targetTheme.subtitle,
                                style: TextStyle(
                                  color: targetTheme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.isTr
                    ? 'Bu temayı satın almak ister misiniz?'
                    : 'Would you like to buy this theme?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: activeTheme.textPrimary,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                canAfford
                    ? (s.isTr
                        ? 'Mevcut altının: 🪙 ${store.coins}  →  Kalan: 🪙 ${store.coins - targetTheme.priceCoins}'
                        : 'Your balance: 🪙 ${store.coins}  →  After: 🪙 ${store.coins - targetTheme.priceCoins}')
                    : (s.isTr
                        ? 'Yetersiz altın! $missing altın daha gerekiyor (Mevcut: 🪙 ${store.coins}).'
                        : 'Not enough coins! Need $missing more coins (Balance: 🪙 ${store.coins}).'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: canAfford
                      ? activeTheme.textSecondary
                      : const Color(0xFFFF6B81),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TactileButton.surface(
                      theme: activeTheme,
                      borderRadius: 14,
                      lipHeight: 3.5,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      onTap: () {
                        SoundService.instance.playUiTap();
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        s.isTr ? 'Vazgeç' : 'Cancel',
                        style: TextStyle(
                          color: activeTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TactileButton.prism(
                      color: PrismColor.emerald,
                      enabled: canAfford,
                      borderRadius: 14,
                      lipHeight: 4.0,
                      glowing: canAfford,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      onTap: () {
                        final ok = store.selectOrUnlockTheme(targetTheme.id);
                        if (ok) {
                          SoundService.instance.playWin();
                        }
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        s.isTr
                            ? 'Satın Al • 🪙 ${targetTheme.priceCoins}'
                            : 'Buy • 🪙 ${targetTheme.priceCoins}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 15-Chapter / 750-Level Campaign Browser with horizontal chapter tabs,
/// star progress bar, and 🔥 Hard / 👑 Boss milestone markers.
class _ChapterLevelPickerSheet extends StatefulWidget {
  final void Function(int levelNumber) onSelectLevel;

  const _ChapterLevelPickerSheet({required this.onSelectLevel});

  @override
  State<_ChapterLevelPickerSheet> createState() =>
      _ChapterLevelPickerSheetState();
}

class _ChapterLevelPickerSheetState extends State<_ChapterLevelPickerSheet> {
  late int _selectedChapterIdx;

  @override
  void initState() {
    super.initState();
    final current = ProgressStore.instance.highestUnlockedLevel;
    _selectedChapterIdx = chapterForLevel(current).index;
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final chapter = kCampaignChapters[_selectedChapterIdx];
    final accentSpec = kPrismColorSpecs[chapter.accentColor]!;

    int chapterStars = 0;
    for (int lv = chapter.startLevel; lv <= chapter.endLevel; lv++) {
      chapterStars += store.starsByLevel[lv] ?? 0;
    }
    final maxChapterStars = chapter.levelCount * 3;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.80,
      maxChildSize: 0.92,
      builder: (ctx, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: theme.textSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  s.levels,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentSpec.main.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: accentSpec.main.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    s.campaignCountLabel(LevelRepository.campaignTotalLevels),
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Spacer(),
                GameStatBadge(
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFFFFB020),
                  value: '${store.totalStars}',
                  theme: theme,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Horizontal 15-Chapter Selector Ribbon
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kCampaignChapters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final ch = kCampaignChapters[idx];
                  final selected = idx == _selectedChapterIdx;
                  final unlocked = store.highestUnlockedLevel >= ch.startLevel;
                  return selected
                      ? TactileButton.prism(
                          color: ch.accentColor,
                          borderRadius: 14,
                          lipHeight: 3.5,
                          glowing: false,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          onTap: () {},
                          child: Text(
                            '${s.chapterLabel(idx + 1)} • ${ch.title(store.locale)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        )
                      : TactileButton.surface(
                          theme: theme,
                          borderRadius: 14,
                          lipHeight: 3.0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          onTap: () {
                            SoundService.instance.playUiTap();
                            setState(() => _selectedChapterIdx = idx);
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!unlocked) ...[
                                Icon(Icons.lock_rounded,
                                    size: 13,
                                    color: theme.textSecondary
                                        .withValues(alpha: 0.65)),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                s.chapterLabel(idx + 1),
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Selected Chapter Thematic Artwork Banner & Star Progress
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                decoration: BoxDecoration(
                  color: theme.gridCell,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: accentSpec.main.withValues(alpha: 0.65),
                      width: 1.6),
                ),
                child: CustomPaint(
                  painter: ChapterMotifPainter(
                    chapter: chapter,
                    isDark: theme.isDark,
                    intensity: 1.0,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.chapterLabel(chapter.index + 1)} • ${chapter.title(store.locale)}',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${chapter.startLevel} – ${chapter.endLevel}  •  🔥 ${s.hardLevelBadge}  •  👑 ${s.bossLevelBadge}',
                                style: TextStyle(
                                  color: theme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: theme.surfaceCard.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accentSpec.main.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '⭐ $chapterStars / $maxChapterStars',
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 50-Level Grid over live Chapter-Themed Motif Backdrop!
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: ChapterMotifPainter(
                          chapter: chapter,
                          isDark: theme.isDark,
                          intensity: 0.75,
                        ),
                      ),
                    ),
                    GridView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(6),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: chapter.levelCount,
                      itemBuilder: (_, offset) {
                  final lv = chapter.startLevel + offset;
                  final unlocked = lv <= store.highestUnlockedLevel;
                  final stars = store.starsByLevel[lv] ?? 0;
                  final isCurrent = lv == store.highestUnlockedLevel;
                  final diff = LevelRepository.difficultyForLevel(lv);

                  Widget tile;
                  if (isCurrent) {
                    tile = TactileButton.prism(
                      color: diff == LevelDifficulty.boss
                          ? PrismColor.coral
                          : (diff == LevelDifficulty.hard
                              ? PrismColor.amber
                              : PrismColor.emerald),
                      width: double.infinity,
                      height: double.infinity,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onSelectLevel(lv);
                      },
                      borderRadius: 15,
                      lipHeight: 4,
                      padding: EdgeInsets.zero,
                      glowing: false,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$lv',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 1),
                          const Icon(Icons.play_arrow_rounded,
                              color: Colors.white, size: 15),
                        ],
                      ),
                    );
                  } else {
                    tile = TactileButton.surface(
                      theme: theme,
                      width: double.infinity,
                      height: double.infinity,
                      enabled: unlocked,
                      highlightBorder: diff == LevelDifficulty.boss
                          ? kPrismColorSpecs[PrismColor.coral]!
                              .main
                              .withValues(alpha: 0.7)
                          : (diff == LevelDifficulty.hard
                              ? kPrismColorSpecs[PrismColor.amber]!
                                  .main
                                  .withValues(alpha: 0.65)
                              : null),
                      onTap: unlocked
                          ? () {
                              Navigator.pop(ctx);
                              widget.onSelectLevel(lv);
                            }
                          : null,
                      borderRadius: 15,
                      lipHeight: 3.5,
                      padding: EdgeInsets.zero,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!unlocked) ...[
                            Icon(Icons.lock_rounded,
                                size: 15,
                                color: theme.textSecondary
                                    .withValues(alpha: 0.55)),
                            const SizedBox(height: 1),
                            Text(
                              '$lv',
                              style: TextStyle(
                                color: theme.textSecondary
                                    .withValues(alpha: 0.65),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ] else ...[
                            Text(
                              '$lv',
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (si) {
                                return Icon(
                                  Icons.star_rounded,
                                  size: 10.5,
                                  color: si < stars
                                      ? const Color(0xFFFFB020)
                                      : theme.textSecondary
                                          .withValues(alpha: 0.25),
                                );
                              }),
                            ),
                          ],
                        ],
                      ),
                    );
                  }

                  if (diff == LevelDifficulty.normal) return tile;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      tile,
                      Positioned(
                        top: -5,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: diff == LevelDifficulty.boss
                                ? kPrismColorSpecs[PrismColor.coral]!.main
                                : kPrismColorSpecs[PrismColor.amber]!.main,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: theme.surfaceCard, width: 1.5),
                          ),
                          child: Text(
                            diff == LevelDifficulty.boss ? '👑' : '🔥',
                            style: const TextStyle(fontSize: 9.5),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 30-Player Daily League Leaderboard Modal with a sculpted 3D Top-3 Podium Stage,
/// live reset countdown, and clean modern ranks #4..#30 (no coin clutter!).
class _DailyLeagueSheet extends StatelessWidget {
  const _DailyLeagueSheet();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProgressStore.instance,
      builder: (context, _) {
        final store = ProgressStore.instance;
        final theme = store.theme;
        final s = store.s;
        final now = DateTime.now();
        final entries = store.currentLeagueEntries;
        final top3 = entries.take(3).toList();
        final rest = entries.skip(3).toList();
        final left = DailyLeagueEngine.timeUntilReset(now);
        final hours = left.inHours;
        final mins = left.inMinutes.remainder(60);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          maxChildSize: 0.95,
          builder: (ctx, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.textSecondary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        color: Color(0xFFFFB020), size: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.dailyLeagueTitle,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    // Quick profile edit button right inside Daily League!
                    GestureDetector(
                      onTap: () {
                        SoundService.instance.playUiTap();
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => const ProfileEditSheet(),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 3, 9, 3),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: theme.gridCell,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.accent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PrismAvatarBadge(
                              avatarId: store.avatarId,
                              size: 22,
                              borderWidth: 1.4,
                            ),
                            const SizedBox(width: 5),
                            Icon(Icons.edit_rounded,
                                size: 13, color: theme.textPrimary),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: kPrismColorSpecs[PrismColor.coral]!
                            .main
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: kPrismColorSpecs[PrismColor.coral]!
                              .main
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '⏱ ${s.leagueResetIn(hours, mins)}',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
            const SizedBox(height: 10),
            // Compact XP Formula Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: theme.gridCell,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: kPrismColorSpecs[PrismColor.amber]!
                      .main
                      .withValues(alpha: 0.45),
                  width: 1.3,
                ),
              ),
              child: Text(
                s.xpRuleTip,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Scrollable Podium Stage (#2, #1, #3) + Clean Ranks #4..#30
            Expanded(
              child: ListView(
                controller: scrollController,
                children: [
                  if (top3.length == 3)
                    _LeagueTop3Podium(
                      first: top3[0],
                      second: top3[1],
                      third: top3[2],
                      theme: theme,
                      youTag: s.youTag,
                    ),
                  const SizedBox(height: 14),
                  ...rest.map((e) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: e.isPlayer
                              ? kPrismColorSpecs[PrismColor.emerald]!
                                  .main
                                  .withValues(alpha: 0.16)
                              : theme.boardWell.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: e.isPlayer
                                ? kPrismColorSpecs[PrismColor.emerald]!.main
                                : theme.surfaceBorder,
                            width: e.isPlayer ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 34,
                              child: Center(
                                child: Text(
                                  '#${e.rank}',
                                  style: TextStyle(
                                    color: e.isPlayer
                                        ? theme.textPrimary
                                        : theme.textSecondary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            PrismAvatarBadge(
                              avatarId: e.avatarId,
                              size: 34,
                              borderWidth: e.isPlayer ? 2.0 : 1.4,
                              overrideBorder: e.isPlayer
                                  ? kPrismColorSpecs[PrismColor.emerald]!.main
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      e.code,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme.textPrimary,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  if (e.isPlayer) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kPrismColorSpecs[
                                                PrismColor.emerald]!
                                            .main,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        s.youTag,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.surfaceCard,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: theme.surfaceBorder),
                              ),
                              child: Text(
                                '${e.xp} XP',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

/// Sculpted 3D Podium Stage for the Top 3 Daily League leaders (#2 Left, #1 Center, #3 Right).
class _LeagueTop3Podium extends StatelessWidget {
  final LeagueEntry first;
  final LeagueEntry second;
  final LeagueEntry third;
  final PrismThemeData theme;
  final String youTag;

  const _LeagueTop3Podium({
    required this.first,
    required this.second,
    required this.third,
    required this.theme,
    required this.youTag,
  });

  Widget _buildPillar({
    required LeagueEntry entry,
    required double pedestalHeight,
    required Color metalLight,
    required Color metalMain,
    required Color metalDark,
    required String medal,
    required bool isChampion,
  }) {
    final avatarSize = isChampion ? 56.0 : 46.0;

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (isChampion)
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Text('👑', style: TextStyle(fontSize: 22)),
            ),
          // Handcrafted Glossy Avatar Badge
          PrismAvatarBadge(
            avatarId: entry.avatarId,
            size: avatarSize,
            overrideBorder: entry.isPlayer
                ? kPrismColorSpecs[PrismColor.emerald]!.main
                : metalLight,
            borderWidth: isChampion ? 3.0 : 2.2,
            glowing: isChampion || entry.isPlayer,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  entry.code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: isChampion ? 13.5 : 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (entry.isPlayer) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: kPrismColorSpecs[PrismColor.emerald]!.main,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    youTag,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: metalMain.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: metalMain.withValues(alpha: 0.55)),
            ),
            child: Text(
              '${entry.xp} XP',
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 3D Sculpted Pedestal Block
          Container(
            width: double.infinity,
            height: pedestalHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [metalLight, metalMain, metalDark],
                stops: const [0.0, 0.35, 1.0],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
                bottom: Radius.circular(8),
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(medal, style: TextStyle(fontSize: isChampion ? 24 : 20)),
                const SizedBox(height: 2),
                Text(
                  '#${entry.rank}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: isChampion ? 18 : 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: BoxDecoration(
        color: theme.gridCell.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFFFB020).withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildPillar(
            entry: second,
            pedestalHeight: 74,
            metalLight: const Color(0xFFE2E8F0),
            metalMain: const Color(0xFF94A3B8),
            metalDark: const Color(0xFF64748B),
            medal: '🥈',
            isChampion: false,
          ),
          const SizedBox(width: 8),
          _buildPillar(
            entry: first,
            pedestalHeight: 102,
            metalLight: const Color(0xFFFFDF7A),
            metalMain: const Color(0xFFFFB020),
            metalDark: const Color(0xFFC97000),
            medal: '🥇',
            isChampion: true,
          ),
          const SizedBox(width: 8),
          _buildPillar(
            entry: third,
            pedestalHeight: 58,
            metalLight: const Color(0xFFF3B383),
            metalMain: const Color(0xFFCD7F45),
            metalDark: const Color(0xFF8C4E22),
            medal: '🥉',
            isChampion: false,
          ),
        ],
      ),
    );
  }
}
