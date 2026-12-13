import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import 'daily_streak_screen.dart';
import 'home_screen.dart';
import 'tactile_widgets.dart';

/// Studio-crafted animated launch splash screen where 4 glossy 3D prism tiles
/// glide in from four directions, lock together with a light pulse, reveal
/// PRISM JAM, and smoothly transition into HomeScreen (triggering Daily Login Streak).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _tileSlide;
  late final Animation<double> _ringPulse;
  late final Animation<double> _titleFade;
  late final Animation<double> _titleSlide;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );

    _tileSlide = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.05, 0.56, curve: Curves.easeOutBack),
    );
    _ringPulse = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.42, 0.85, curve: Curves.easeOutCubic),
    );
    _titleFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.44, 0.78, curve: Curves.easeOut),
    );
    _titleSlide = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.44, 0.80, curve: Curves.easeOutCubic),
    );

    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 580), () {
      if (mounted) SoundService.instance.playSnap();
    });

    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goHome();
      }
    });
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final showStreakFirst = ProgressStore.instance.canClaimDailyLogin;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => showStreakFirst
            ? const DailyStreakScreen(autoContinueHome: true)
            : const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _glossyTile(PrismColor c, double w, double h) {
    final spec = kPrismColorSpecs[c]!;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.light, spec.main],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.40),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(color: spec.dark, offset: const Offset(0, 5.5)),
          BoxShadow(
            color: spec.main.withValues(alpha: 0.42),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: PrismBackdrop(
          theme: theme,
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final slide = (1.0 - _tileSlide.value).clamp(0.0, 1.5);
                final tileOpacity = _ctrl.value.clamp(0.0, 0.25) / 0.25;
                final ringAlpha =
                    (1.0 - _ringPulse.value).clamp(0.0, 1.0) * 0.45;
                final ringSize = 110.0 + _ringPulse.value * 160.0;

                return Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 190,
                            height: 190,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Expanding luminous prism pulse ring on tile lock
                                if (_ringPulse.value > 0.01)
                                  Container(
                                    width: ringSize,
                                    height: ringSize,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.accent
                                            .withValues(alpha: ringAlpha),
                                        width: 3.5 * (1.0 - _ringPulse.value * 0.7),
                                      ),
                                    ),
                                  ),
                                // 4 iconic Prism Jam tiles gliding into lock formation
                                Opacity(
                                  opacity: tileOpacity,
                                  child: SizedBox(
                                    width: 128,
                                    height: 128,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Positioned(
                                          left: 4 - slide * 72,
                                          top: 4 - slide * 24,
                                          child: _glossyTile(
                                              PrismColor.coral, 74, 40),
                                        ),
                                        Positioned(
                                          right: 4 - slide * 24,
                                          top: 4 - slide * 72,
                                          child: _glossyTile(
                                              PrismColor.azure, 40, 74),
                                        ),
                                        Positioned(
                                          left: 4 - slide * 24,
                                          bottom: 10 - slide * 72,
                                          child: _glossyTile(
                                              PrismColor.emerald, 40, 72),
                                        ),
                                        Positioned(
                                          right: 4 - slide * 72,
                                          bottom: 10 - slide * 24,
                                          child: _glossyTile(
                                              PrismColor.amber, 74, 40),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Opacity(
                            opacity: _titleFade.value,
                            child: Transform.translate(
                              offset: Offset(
                                  0, (1.0 - _titleSlide.value) * 22.0),
                              child: Column(
                                children: [
                                  Text(
                                    'PRISM JAM',
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontSize: 42,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 4.0,
                                      shadows: [
                                        Shadow(
                                          color: theme.accent.withValues(
                                              alpha: theme.isDark ? 0.35 : 0.14),
                                          blurRadius: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    s.tagline,
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Subtle animated loading bar + EMB Studio signature at bottom
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 34,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 140,
                            height: 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: math.min(1.0, _ctrl.value * 1.1),
                                backgroundColor: theme.surfaceBorder
                                    .withValues(alpha: 0.45),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(theme.accent),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: 0.65 * _titleFade.value,
                            child: Text(
                              'EMB STUDIO',
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
