import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/progress_store.dart';
import 'engine/level_generator.dart';
import 'monetization/monetization_service.dart';
import 'ui/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await Future.wait([
    ProgressStore.instance.load(),
    LevelRepository.loadCampaign(),
  ]);
  // Initialize AdMob + Store IAP asynchronously without blocking first paint
  MonetizationService.instance.initialize();
  runApp(const PrismJamApp());
}

class PrismJamApp extends StatelessWidget {
  const PrismJamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProgressStore.instance,
      builder: (context, _) {
        final theme = ProgressStore.instance.theme;
        return MaterialApp(
          title: 'Prism Jam',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: theme.isDark ? Brightness.dark : Brightness.light,
            colorSchemeSeed: theme.accent,
            fontFamily: 'Outfit',
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
