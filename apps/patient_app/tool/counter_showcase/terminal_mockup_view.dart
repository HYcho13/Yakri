import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';

import 'counter_live_session.dart';

class TerminalMockupView extends StatefulWidget {
  const TerminalMockupView({
    required this.payment,
    required this.onSettled,
    this.liveWorkspace,
    this.liveSession,
    super.key,
  });

  final Widget payment;
  final WidgetBuilder? liveWorkspace;
  final CounterLiveSession? liveSession;
  final VoidCallback onSettled;

  @override
  State<TerminalMockupView> createState() => _TerminalMockupViewState();
}

class _TerminalMockupViewState extends State<TerminalMockupView> {
  late Future<String> _document;
  MethodChannel? _channel;
  bool _routeOpen = false;
  bool _failed = false;
  bool _ready = false;
  Timer? _deadline;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    final attempt = ++_attempt;
    _channel?.setMethodCallHandler(null);
    _channel = null;
    _deadline?.cancel();
    _failed = false;
    _ready = false;
    _deadline = Timer(const Duration(seconds: 12), () => _finish('failed'));
    _document = _loadDocument().then(
      (html) => html,
      onError: (Object error) {
        if (mounted && attempt == _attempt) _finish('failed');
        return '';
      },
    );
  }

  void _finish(String? state) {
    if (!mounted || _ready || _failed || (state != 'ready' && state != 'failed')) return;
    _deadline?.cancel();
    setState(() {
      _ready = state == 'ready';
      _failed = !_ready;
    });
    widget.onSettled();
  }

  Future<String> _loadDocument() async {
    final html = await rootBundle.loadString('tool/counter_showcase/assets/terminal.html');
    Future<String> loadData(String key, String mime) async {
      final data = await rootBundle.load(key);
      return 'data:$mime;base64,${base64Encode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))}';
    }

    final assets = await Future.wait([
      loadData('assets/images/app_icon_light.png', 'image/png'),
      loadData('assets/images/app_icon_dark.png', 'image/png'),
      loadData('assets/fonts/Pretendard-Regular.ttf', 'font/ttf'),
      loadData('assets/fonts/Pretendard-Bold.ttf', 'font/ttf'),
    ]);
    final liveModule = widget.liveSession == null
        ? ''
        : await rootBundle.loadString('tool/counter_showcase/assets/terminal_live.js');
    return html
        .replaceAll('/* __YAKRI_LIVE_MODULE__ */', liveModule)
        .replaceAll(
          '__YAKRI_LIVE_ENTRY__',
          widget.liveWorkspace == null
              ? ''
              : '<div class="srow"><span class="t"><b>약국 담당자 업무</b>'
                    '<span>로그인 후 소속 약국의 문의와 재고를 확인해요</span></span>'
                    '<button class="btn pri" data-act="workspace-live">업무 열기</button></div>',
        )
        .replaceAll(
          '__YAKRI_LIVE_QUICK_ENTRY__',
          widget.liveWorkspace == null
              ? ''
              : '<button class="btn" data-act="workspace-live">담당자 로그인</button>',
        )
        .replaceAll('__YAKRI_LOGO_LIGHT__', assets[0])
        .replaceAll('__YAKRI_LOGO_DARK__', assets[1])
        .replaceAll('__YAKRI_REGULAR__', assets[2])
        .replaceAll('__YAKRI_BOLD__', assets[3])
        .replaceAll('__YAKRI_MOTION_FAST__', YakriMotion.fast.inMilliseconds.toString())
        .replaceAll('__YAKRI_MOTION_CONTENT__', YakriMotion.contentSwap.inMilliseconds.toString())
        .replaceAll('__YAKRI_MOTION_OFFSET__', YakriMotion.contentEnterOffset.toString());
  }

  void _attach(int id) {
    final attempt = _attempt;
    final channel = MethodChannel('yakri/counter-preview/$id');
    _channel = channel;
    channel.setMethodCallHandler((message) async {
      if (!mounted || _channel != channel) return null;
      if (message.method == 'startupChanged') {
        _finish(message.arguments as String?);
        return null;
      }
      if (message.method == 'liveRequest' && widget.liveSession != null) {
        return widget.liveSession!.handle(message.arguments);
      }
      if (!_ready || _routeOpen) return null;
      final builder = switch (message.method) {
        'openWorkspace' => widget.liveWorkspace,
        'openPayment' => (BuildContext context) => Scaffold(
          appBar: AppBar(title: const Text('결제 시연')),
          body: widget.payment,
        ),
        _ => null,
      };
      if (builder == null) return null;
      _routeOpen = true;
      try {
        await Navigator.of(context).push<void>(YakriRoute<void>(builder: builder));
      } finally {
        _routeOpen = false;
      }
      return null;
    });
    // The first web frame can arrive before the Flutter listener is attached.
    unawaited(_checkStartup(channel, attempt));
  }

  Future<void> _checkStartup(MethodChannel channel, int attempt) async {
    try {
      final state = await channel.invokeMethod<String>('startupState');
      if (attempt == _attempt && _channel == channel) _finish(state);
    } on PlatformException {
      if (attempt == _attempt && _channel == channel) _finish('failed');
    } on MissingPluginException {
      if (attempt == _attempt && _channel == channel) _finish('failed');
    }
  }

  @override
  void dispose() {
    _deadline?.cancel();
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FutureBuilder<String>(
        future: _document,
        builder: (context, snapshot) {
          if (_failed) {
            return Center(
              child: TextButton(
                onPressed: () => setState(_begin),
                child: const Text('목업을 불러오지 못했어요. 다시 시도'),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done || !snapshot.hasData) {
            return const SizedBox.expand();
          }
          return UiKitView(
            key: ValueKey(_attempt),
            viewType: 'yakri/counter-preview',
            creationParams: snapshot.data,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _attach,
          );
        },
      ),
    ),
  );
}
