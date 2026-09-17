import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';

class YakriApp extends StatelessWidget {
  const YakriApp({super.key, this.showSplash = true});

  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yakri',
      theme: YakriTheme.light,
      home: _LaunchGate(showSplash: showSplash),
    );
  }
}

class _LaunchGate extends StatefulWidget {
  const _LaunchGate({required this.showSplash});

  final bool showSplash;

  @override
  State<_LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<_LaunchGate> {
  late bool _isSplashVisible = widget.showSplash;

  @override
  Widget build(BuildContext context) {
    if (!_isSplashVisible) return const HomeScreen();

    return SplashScreen(
      onFinished: () {
        if (!mounted) return;
        setState(() => _isSplashVisible = false);
      },
    );
  }
}
