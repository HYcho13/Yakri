import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';

class YakriApp extends StatelessWidget {
  const YakriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yakri',
      theme: YakriTheme.light,
      home: const HomeScreen(),
    );
  }
}
