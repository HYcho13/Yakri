import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class PresentationSurface extends StatefulWidget {
  const PresentationSurface({required this.terminal, super.key});
  final bool terminal;
  @override
  State<PresentationSurface> createState() => _PresentationSurfaceState();
}

class _PresentationSurfaceState extends State<PresentationSurface> {
  static int _next = 0;
  late final String _type;
  @override
  void initState() {
    super.initState();
    _type = 'yakri-presentation-${_next++}';
    ui_web.platformViewRegistry.registerViewFactory(
      _type,
      (_) => web.HTMLIFrameElement()
        ..src = '/${widget.terminal ? 'terminal' : 'app'}/index.html'
        ..title = widget.terminal ? '약국 단말기 시연' : '환자 앱 시연'
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%',
    );
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _type);
}
