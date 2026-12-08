import 'package:flutter/material.dart';

import 'dependencies.dart';
import 'navigation/app_shell.dart';
import 'ui/achievements/achievement_banner_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await Dependencies.create();
  runApp(PawsAdventureApp(dependencies: dependencies));
}

class PawsAdventureApp extends StatelessWidget {
  const PawsAdventureApp({super.key, required this.dependencies});

  final Dependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PiaraKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      builder: (context, child) {
        return AchievementBannerOverlay(
          viewModel: dependencies.achievementViewModel,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AppShell(dependencies: dependencies),
    );
  }
}
