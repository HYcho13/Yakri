import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

import 'presentation_surface_native.dart'
    if (dart.library.js_interop) 'presentation_surface_web.dart';

class PresentationApp extends StatelessWidget {
  const PresentationApp({this.terminal = false, super.key});
  final bool terminal;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: terminal ? '약리 단말기 시연' : '약리 앱 시연',
    theme: YakriTheme.light,
    home: Scaffold(
      body: SafeArea(child: PresentationSurface(terminal: terminal)),
    ),
  );
}
