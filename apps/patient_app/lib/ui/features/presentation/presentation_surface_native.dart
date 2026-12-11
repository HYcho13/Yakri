import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:yakri_patient/data/repositories/presentation_repository.dart';

class PresentationSurface extends StatefulWidget {
  const PresentationSurface({required this.terminal, super.key});
  final bool terminal;
  @override
  State<PresentationSurface> createState() => _PresentationSurfaceState();
}

class _PresentationSurfaceState extends State<PresentationSurface> {
  WebViewController? _controller;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (![
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.macOS,
    ].contains(defaultTargetPlatform)) {
      setState(() {
        _error = '이 기기에서는 브라우저 발표 페이지를 열어 주세요.';
        _loading = false;
      });
      return;
    }
    try {
      final repository = PresentationRepository(await SharedPreferences.getInstance());
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'YakriNative',
        onMessageReceived: (message) async {
          int? id;
          Map<String, Object?> result;
          try {
            final request = jsonDecode(message.message) as Map<String, dynamic>;
            id = request['requestId'] as int?;
            result = await repository.handle(request);
          } catch (_) {
            result = {'error': '앱의 시연 자료를 처리하지 못했어요. 다시 시도해 주세요.'};
          }
          if (mounted && id != null) {
            await controller.runJavaScript(
              'window.yakriLiveResult(${jsonEncode(id)},${jsonEncode(result)})',
            );
          }
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              request.url == 'about:blank' || request.url.startsWith('data:text/html')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() {
                _error = '시연 화면을 읽지 못했어요.';
                _loading = false;
              });
            }
          },
        ),
      );
      final kind = widget.terminal ? 'terminal' : 'patient';
      final html = await rootBundle.loadString('assets/presentation/generated/$kind.html');
      final font = await rootBundle.load('assets/fonts/Pretendard-Regular.ttf');
      final data = base64Encode(font.buffer.asUint8List(font.offsetInBytes, font.lengthInBytes));
      // The document is bundled and navigation is blocked. Public server config is generated at build time.
      await controller.loadHtmlString(
        html
            .replaceAll('__PRESENTATION_FONT__', 'data:font/ttf;base64,$data')
            .replaceAll("format('woff2')", "format('truetype')"),
      );
      if (mounted) setState(() => _controller = controller);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '발표 자산을 준비하지 못했어요. 자산 생성 후 다시 실행해 주세요.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(
              onPressed: () {
                setState(() {
                  _error = null;
                  _loading = true;
                });
                unawaited(_load());
              },
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }
    return Stack(
      children: [
        if (_controller != null) WebViewWidget(controller: _controller!),
        if (_loading) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
