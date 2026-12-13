import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/login_streak.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import 'home_screen.dart';
import 'tactile_widgets.dart';

/// Full-screen animated Daily Login Streak showcase that plays right after the
/// Splash Screen when today's gift is ready (and can also be viewed anytime from Home).
///
/// Features:
/// - Staggered entrance + hopping 1 -> 2 -> 3 -> 4... streak progress animation
/// - Wrapped mystery gift boxes (rewards stay hidden until opened!)
/// - Single clean "Ödülü Al" CTA (no ad button)
/// - Celebratory gift-burst reveal animation, then smooth transition to HomeScreen.
class DailyStreakScreen extends StatefulWidget {
  /// When true (launch flow), automatically fades into [HomeScreen] after claiming.
  /// When false (opened from Home streak badge), pops back to Home.
  final bool autoContinueHome;

  const DailyStreakScreen({super.key, this.autoContinueHome = false});

  @override
  State<DailyStreakScreen> createState() => _DailyStreakScreenState();
}

class _DailyStreakScreenState extends State<DailyStreakScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _wiggleCtrl;
  late final AnimationController _revealCtrl;

  LoginStreakReward? _revealedReward;
  bool _navigating = false;

  late final int _displayActiveDay;
  late final bool _startedClaimable;

  @override
  void initState() {
    super.initState();
    final store = ProgressStore.instance;
    _startedClaimable = store.canClaimDailyLogin;
    _displayActiveDay = store.activeLoginStreakDay;

    // 1. Staggered card pop-in + 1 -> 2 -> 3 -> ... -> activeDay trail hop animation
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..forward();

    // 2. Gentle inviting wiggle on today's mystery gift box
    _wiggleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    // 3. Celebratory burst reveal when player opens today's gift
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _wiggleCtrl.dispose();
    _revealCtrl.dispose();
    super.dispose();
  }

  void _claimGift() {
    if (_revealedReward != null) return;
    final store = ProgressStore.instance;
    if (!store.canClaimDailyLogin) {
      _exitScreen();
      return;
    }

    SoundService.instance.playWin();
    final reward = store.claimDailyLoginReward(doubled: false);
    setState(() {
      _revealedReward = reward;
    });
    _revealCtrl.forward(from: 0.0);

    if (widget.autoContinueHome) {
      Future.delayed(const Duration(milliseconds: 1750), () {
        if (mounted) _exitScreen();
      });
    }
  }

  void _exitScreen() {
    if (_navigating || !mounted) return;
    _navigating = true;
    if (widget.autoContinueHome) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, _, _) => const HomeScreen(),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final weekRewards = DailyLoginEngine.currentWeekRewards(_displayActiveDay);
    final activeInCycle = ((_displayActiveDay - 1) % 7) + 1; // 1..7
    final milestone7 = weekRewards.last;
    final claimedNow = _revealedReward != null || !_startedClaimable;

    return Scaffold(
      body: PrismBackdrop(
        theme: theme,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: AnimatedBuilder(
                  animation:
                      Listenable.merge([_entryCtrl, _wiggleCtrl, _revealCtrl]),
                  builder: (context, _) {
                    // Animated step progress moving smoothly across 1 -> 2 -> 3 -> ... -> activeInCycle
                    final hopCurve = CurvedAnimation(
                      parent: _entryCtrl,
                      curve: const Interval(0.18, 0.92,
                          curve: Curves.easeInOutCubic),
                    ).value;
                    final animatedStep =
                        1.0 + (activeInCycle - 1) * hopCurve; // 1.0 .. activeInCycle

                    final headerFade = CurvedAnimation(
                      parent: _entryCtrl,
                      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
                    ).value;

                    return Column(
                      children: [
                        // Top bar (close button when opened manually from Home)
                        Row(
                          children: [
                            if (!widget.autoContinueHome)
                              TactileIconButton(
                                icon: Icons.arrow_back_rounded,
                                theme: theme,
                                onTap: () {
                                  SoundService.instance.playUiTap();
                                  _exitScreen();
                                },
                              )
                            else
                              const SizedBox(width: 44, height: 46),
                            const Spacer(),
                            GameStatBadge(
                              icon: Icons.monetization_on_rounded,
                              iconColor: const Color(0xFFFFB020),
                              value: '${store.coins}',
                              theme: theme,
                            ),
                          ],
                        ),

                        const Spacer(),

                        // Title & glowing streak flame badge
                        Opacity(
                          opacity: headerFade,
                          child: Transform.translate(
                            offset: Offset(0, (1 - headerFade) * 16),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: kPrismColorSpecs[PrismColor.amber]!
                                        .main
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: kPrismColorSpecs[PrismColor.amber]!
                                          .main
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_fire_department_rounded,
                                        color:
                                            kPrismColorSpecs[PrismColor.amber]!
                                                .main,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        s.loginDayLabel(_displayActiveDay),
                                        style: TextStyle(
                                          color: theme.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.loginStreakTitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: theme.textPrimary,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.loginStreakSubtitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: theme.textSecondary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        // Animated 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 hopping progress stepper!
                        _AnimatedDayRail(
                          weekRewards: weekRewards,
                          animatedStep: animatedStep,
                          activeInCycle: activeInCycle,
                          claimedNow: claimedNow,
                          theme: theme,
                        ),

                        const SizedBox(height: 20),

                        // Days 1..6 Mystery Gift Boxes (3x2 grid with staggered pop + hopping glow!)
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.06,
                          children: List.generate(6, (i) {
                            final r = weekRewards[i];
                            final stepNum = i + 1;
                            final isPast = r.dayNumber < _displayActiveDay ||
                                (claimedNow &&
                                    r.dayNumber == _displayActiveDay);
                            final isToday = !claimedNow &&
                                r.dayNumber == _displayActiveDay;
                            final isHopHighlight =
                                (animatedStep - stepNum).abs() < 0.55;
                            final isReached = animatedStep >= stepNum - 0.15;

                            final cardIntervalStart = (i * 0.06).clamp(0.0, 0.5);
                            final cardAnim = CurvedAnimation(
                              parent: _entryCtrl,
                              curve: Interval(
                                cardIntervalStart,
                                (cardIntervalStart + 0.34).clamp(0.0, 1.0),
                                curve: Curves.easeOutBack,
                              ),
                            ).value;

                            return _MysteryGiftTile(
                              dayLabel: s.loginDayLabel(r.dayNumber),
                              isPast: isPast,
                              isToday: isToday,
                              isHopHighlight: isHopHighlight && isReached,
                              entryScale: cardAnim,
                              wiggleValue: _wiggleCtrl.value,
                              revealProgress:
                                  (_revealedReward?.dayNumber == r.dayNumber)
                                      ? _revealCtrl.value
                                      : 0.0,
                              theme: theme,
                            );
                          }),
                        ),

                        const SizedBox(height: 12),

                        // Day 7 / 14 / 21... Grand Mystery Milestone Gift Card!
                        Builder(builder: (_) {
                          final isPast7 =
                              milestone7.dayNumber < _displayActiveDay ||
                                  (claimedNow &&
                                      milestone7.dayNumber ==
                                          _displayActiveDay);
                          final isToday7 = !claimedNow &&
                              milestone7.dayNumber == _displayActiveDay;
                          final isHop7 =
                              (animatedStep - 7.0).abs() < 0.55 &&
                                  animatedStep >= 6.6;
                          final cardAnim7 = CurvedAnimation(
                            parent: _entryCtrl,
                            curve: const Interval(0.36, 0.72,
                                curve: Curves.easeOutBack),
                          ).value;

                          return Transform.scale(
                            scale: cardAnim7.clamp(0.0, 1.15),
                            child: Opacity(
                              opacity: cardAnim7.clamp(0.0, 1.0),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 15),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      kPrismColorSpecs[PrismColor.amber]!
                                          .main
                                          .withValues(
                                              alpha: (isToday7 || isHop7)
                                                  ? 0.34
                                                  : 0.16),
                                      kPrismColorSpecs[PrismColor.coral]!
                                          .main
                                          .withValues(
                                              alpha: (isToday7 || isHop7)
                                                  ? 0.26
                                                  : 0.12),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: kPrismColorSpecs[PrismColor.amber]!
                                        .main
                                        .withValues(
                                            alpha: (isToday7 || isHop7)
                                                ? 1.0
                                                : 0.65),
                                    width: (isToday7 || isHop7) ? 2.4 : 1.5,
                                  ),
                                  boxShadow: (isToday7 || isHop7)
                                      ? [
                                          BoxShadow(
                                            color: kPrismColorSpecs[
                                                    PrismColor.amber]!
                                                .main
                                                .withValues(alpha: 0.35),
                                            blurRadius: 18,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Transform.rotate(
                                      angle: isToday7
                                          ? math.sin(_wiggleCtrl.value *
                                                  math.pi *
                                                  2) *
                                              0.12
                                          : 0.0,
                                      child: Icon(
                                        isPast7
                                            ? Icons.check_circle_rounded
                                            : Icons.card_giftcard_rounded,
                                        size: 36,
                                        color: isPast7
                                            ? kPrismColorSpecs[
                                                    PrismColor.emerald]!
                                                .main
                                            : const Color(0xFFFFCF6E),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.loginDayLabel(milestone7.dayNumber),
                                          style: TextStyle(
                                            color: theme.textPrimary,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          s.milestone7Badge,
                                          style: const TextStyle(
                                            color: Color(0xFFFFCF6E),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),

                        const SizedBox(height: 18),

                        // Surprise Reward Reveal Banner (ONLY shown AFTER opening the gift!)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          child: _revealedReward != null
                              ? _RevealedRewardBanner(
                                  key: const ValueKey('revealed'),
                                  reward: _revealedReward!,
                                  progress: _revealCtrl.value,
                                  theme: theme,
                                  isTr: s.isTr,
                                )
                              : const SizedBox(
                                  key: ValueKey('hidden'),
                                  height: 54,
                                ),
                        ),

                        const SizedBox(height: 14),

                        // Single clean "Ödülü Al" CTA (no ad button!)
                        if (!claimedNow)
                          TactileButton.prism(
                            color: PrismColor.emerald,
                            width: double.infinity,
                            borderRadius: 20,
                            lipHeight: 5.5,
                            padding: const EdgeInsets.symmetric(vertical: 17),
                            onTap: _claimGift,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.card_giftcard_rounded,
                                    color: Colors.white, size: 24),
                                const SizedBox(width: 10),
                                Text(
                                  s.claimPrize,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          TactileButton.surface(
                            theme: theme,
                            width: double.infinity,
                            borderRadius: 18,
                            lipHeight: 4.5,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            onTap: () {
                              SoundService.instance.playUiTap();
                              _exitScreen();
                            },
                            child: Text(
                              widget.autoContinueHome
                                  ? s.backHome
                                  : s.closeLabel,
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),

                        const Spacer(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal glowing trail that smoothly hops 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7.
class _AnimatedDayRail extends StatelessWidget {
  final List<LoginStreakReward> weekRewards;
  final double animatedStep; // 1.0 .. 7.0
  final int activeInCycle;
  final bool claimedNow;
  final PrismThemeData theme;

  const _AnimatedDayRail({
    required this.weekRewards,
    required this.animatedStep,
    required this.activeInCycle,
    required this.claimedNow,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final emerald = kPrismColorSpecs[PrismColor.emerald]!.main;
    final amber = kPrismColorSpecs[PrismColor.amber]!.main;
    final fillRatio = ((animatedStep - 1.0) / 6.0).clamp(0.0, 1.0);

    return SizedBox(
      height: 36,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final pad = 16.0;
          final trackW = math.max(1.0, w - pad * 2);

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Track background
              Positioned(
                left: pad,
                right: pad,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.surfaceBorder.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              // Animated glowing progress fill 1 -> 2 -> 3 -> 4...
              Positioned(
                left: pad,
                width: trackW * fillRatio,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [emerald, amber]),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: emerald.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
              // 7 numbered step nodes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final stepNum = i + 1;
                  final reached = animatedStep >= stepNum - 0.15;
                  final isCurrent = (animatedStep - stepNum).abs() < 0.45;
                  final is7 = stepNum == 7;
                  final nodeColor = is7 ? amber : emerald;
                  final size = isCurrent ? 32.0 : 26.0;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: reached ? nodeColor : theme.surfaceCard,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: reached ? Colors.white : theme.surfaceBorder,
                        width: isCurrent ? 2.4 : 1.5,
                      ),
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: nodeColor.withValues(alpha: 0.55),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${weekRewards[i].dayNumber}',
                      style: TextStyle(
                        color: reached ? Colors.white : theme.textSecondary,
                        fontSize: isCurrent ? 12 : 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Mystery gift box tile — displays ONLY the day number and a wrapped gift icon
/// (never spoils the reward amount before claiming!).
class _MysteryGiftTile extends StatelessWidget {
  final String dayLabel;
  final bool isPast;
  final bool isToday;
  final bool isHopHighlight;
  final double entryScale;
  final double wiggleValue;
  final double revealProgress;
  final PrismThemeData theme;

  const _MysteryGiftTile({
    required this.dayLabel,
    required this.isPast,
    required this.isToday,
    required this.isHopHighlight,
    required this.entryScale,
    required this.wiggleValue,
    required this.revealProgress,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final emerald = kPrismColorSpecs[PrismColor.emerald]!.main;
    final amber = kPrismColorSpecs[PrismColor.amber]!.main;

    final popBoost =
        revealProgress > 0 ? (1.0 + math.sin(revealProgress * math.pi) * 0.16) : 1.0;
    final hopBoost = isHopHighlight ? 1.06 : 1.0;
    final wiggleAngle =
        isToday ? math.sin(wiggleValue * math.pi * 2) * 0.11 : 0.0;

    return Transform.scale(
      scale: (entryScale * popBoost * hopBoost).clamp(0.0, 1.25),
      child: Opacity(
        opacity: entryScale.clamp(0.0, 1.0),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isToday
                ? emerald.withValues(alpha: 0.22)
                : (isHopHighlight
                    ? amber.withValues(alpha: 0.16)
                    : (isPast
                        ? theme.surfaceCard.withValues(alpha: 0.68)
                        : theme.surfaceCard)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isToday
                  ? emerald
                  : (isHopHighlight
                      ? amber
                      : (isPast
                          ? emerald.withValues(alpha: 0.5)
                          : theme.surfaceBorder)),
              width: (isToday || isHopHighlight) ? 2.2 : 1.4,
            ),
            boxShadow: (isToday || isHopHighlight)
                ? [
                    BoxShadow(
                      color: (isToday ? emerald : amber).withValues(alpha: 0.30),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: theme.surfaceCardLip,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayLabel,
                style: TextStyle(
                  color: isToday
                      ? kPrismColorSpecs[PrismColor.emerald]!.light
                      : theme.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Transform.rotate(
                angle: wiggleAngle,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isPast
                        ? emerald.withValues(alpha: 0.18)
                        : (isToday
                            ? emerald.withValues(alpha: 0.26)
                            : theme.gridCell),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPast
                        ? Icons.check_circle_rounded
                        : Icons.card_giftcard_rounded,
                    size: 26,
                    color: isPast
                        ? emerald
                        : (isToday ? Colors.white : const Color(0xFFFFCF6E)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RevealedRewardBanner extends StatelessWidget {
  final LoginStreakReward reward;
  final double progress;
  final PrismThemeData theme;
  final bool isTr;

  const _RevealedRewardBanner({
    super.key,
    required this.reward,
    required this.progress,
    required this.theme,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final scale = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    return Transform.scale(
      scale: scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: kPrismColorSpecs[PrismColor.emerald]!
              .main
              .withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: kPrismColorSpecs[PrismColor.emerald]!.main,
            width: 1.8,
          ),
        ),
        child: Wrap(
          spacing: 10,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              isTr ? '🎉 Kazandın:' : '🎉 You won:',
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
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
      ),
    );
  }
}
