import 'dart:convert';

import 'counter_controls.dart';
import 'counter_startup.dart';
import 'terminal_mockup_view.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

class CounterShowcaseApp extends StatefulWidget {
  const CounterShowcaseApp({required this.payment, this.liveWorkspace, super.key});
  final Widget payment;
  final WidgetBuilder? liveWorkspace;

  @override
  State<CounterShowcaseApp> createState() => _CounterShowcaseAppState();
}

class _CounterShowcaseAppState extends State<CounterShowcaseApp> {
  bool _terminalReady = false;
  ThemeMode _theme = ThemeMode.system;

  ThemeData _terminalTheme(ThemeData base) {
    final dark = base.brightness == Brightness.dark;
    final scheme = base.colorScheme.copyWith(
      primary: dark ? const Color(0xff4c93ff) : const Color(0xff1f6fe5),
      onPrimary: dark ? const Color(0xff0b1630) : Colors.white,
      primaryContainer: dark ? const Color(0xff1c2a40) : const Color(0xffe8f3ff),
      onPrimaryContainer: dark ? const Color(0xffd9e8ff) : const Color(0xff174f9a),
      surface: dark ? const Color(0xff17171c) : Colors.white,
      surfaceContainerLow: dark ? const Color(0xff131317) : const Color(0xfff7f8fa),
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xff101013) : const Color(0xfff2f4f6),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '약리 카운터',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ko'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: _terminalTheme(YakriTheme.light),
    darkTheme: _terminalTheme(YakriTheme.dark),
    themeMode: _theme,
    initialRoute: kIsWeb && widget.liveWorkspace != null ? '/staff' : null,
    routes: {if (widget.liveWorkspace case final workspace?) '/staff': workspace},
    home: CounterStartup(
      ready: !const bool.fromEnvironment('YAKRI_NATIVE_COUNTER_MOCKUP') || _terminalReady,
      child: const bool.fromEnvironment('YAKRI_NATIVE_COUNTER_MOCKUP')
          ? TerminalMockupView(
              payment: widget.payment,
              liveWorkspace: widget.liveWorkspace,
              onSettled: () {
                if (!_terminalReady && mounted) setState(() => _terminalReady = true);
              },
            )
          : _CounterShell(
              payment: widget.payment,
              openWorkspace: widget.liveWorkspace == null
                  ? null
                  : (context) => Navigator.of(context).pushNamed('/staff'),
              darkMode: _theme == ThemeMode.system ? null : _theme == ThemeMode.dark,
              onTheme: (isDark) =>
                  setState(() => _theme = isDark ? ThemeMode.dark : ThemeMode.light),
            ),
    ),
  );
}

class _CounterShell extends StatefulWidget {
  const _CounterShell({
    required this.payment,
    required this.darkMode,
    required this.onTheme,
    this.openWorkspace,
  });
  final Widget payment;
  final bool? darkMode;
  final ValueChanged<bool> onTheme;
  final ValueChanged<BuildContext>? openWorkspace;

  @override
  State<_CounterShell> createState() => _CounterShellState();
}

class _CounterShellState extends State<_CounterShell> {
  static const _tabs = [
    ('문의 응답', Icons.inbox_outlined),
    ('재고', Icons.inventory_2_outlined),
    ('파일 올리기', Icons.upload_file_outlined),
    ('결제', Icons.payments_outlined),
    ('설정', Icons.settings_outlined),
  ];
  static const _products = ['시연 품목 A', '시연 품목 B'];
  static const _choices = ['보유 확인', '미보유', '상담 가능', '확인 필요'];
  int _tab = 0;
  bool _receiving = true;
  final _settingsValues = List<bool>.filled(5, true);
  static const _alertSettings = [
    ('새 문의 소리', '새 문의 수신 알림'),
    ('응답 권장 시간 알림', '15분 안에 응답하지 않은 문의 알림'),
    ('안전재고 알림', '재고가 기준보다 적을 때 표시'),
    ('화면 켜 두기', '근무 중 화면 유지 설정'),
    ('영업시간 밖 자동 멈춤', '영업이 끝나면 신규 문의 일시 중지'),
  ];
  bool _detailOpen = false;
  int _request = 0;
  int _filter = 0;
  final Set<int> _sentRequests = {};
  final Map<int, Map<String, String>> _drafts = {};
  Map<String, String> get _draft => _drafts.putIfAbsent(_request, () => {});
  bool get _expired => _request == 3;
  bool get _sent => _sentRequests.contains(_request);
  static const _requests = [
    ('시연 품목 A 외 1개', '2분 전 · 180m', '단골 약국', '13분 안에 응답 권장'),
    ('시연 품목 B', '6분 전 · 640m', '주변 약국', '9분 안에 응답 권장'),
    ('시연 품목 A', '12분 전 · 420m', '주변 약국', '3분 안에 응답 권장'),
    ('시연 품목 B · 이전 문의', '35분 전 · 310m', '방문 전 문의', '기한 만료'),
  ];
  List<String> get _requestProducts => switch (_request) {
    0 => _products,
    2 => [_products.first],
    _ => [_products.last],
  };
  int _status(int index) => index == 3
      ? 2
      : _sentRequests.contains(index)
      ? 1
      : 0;
  final Map<String, int> _stock = {'시연 품목 A': 12, '시연 품목 B': 0};
  List<Map<String, String>>? _preview;
  bool _confirmed = false;
  bool _applied = false;

  void _selectTab(int index) => setState(() => _tab = index);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final wide =
        MediaQuery.sizeOf(context).width >= 900 && MediaQuery.textScalerOf(context).scale(16) <= 21;
    return Scaffold(
      bottomNavigationBar: wide ? null : _bottomTabs(theme.colorScheme),
      body: SafeArea(
        child: Row(
          children: [
            if (wide) ...[
              SizedBox(
                width: 208,
                child: Material(
                  color: theme.colorScheme.surfaceContainerLow,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                        child: Row(
                          children: [
                            _logo(dark),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                '약리 약국 · 시연',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final (index, (label, icon)) in _tabs.indexed)
                        if (index != 3)
                          _navItem(index, label, icon, theme.colorScheme, vertical: false),
                    ],
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child: Column(
                children: [
                  Material(
                    color: theme.colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: Row(
                        children: [
                          if (!wide) ...[_logo(dark), const SizedBox(width: 8)],
                          Expanded(
                            child: Text(
                              ['문의 응답', '재고 관리', '재고 파일 올리기', '카운터 결제', '설정'][_tab],
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (_tab == 3)
                            CounterButton(
                              compact: true,
                              label: '설정으로',
                              onPressed: () => _selectTab(4),
                            )
                          else ...[
                            _statusPill(
                              _receiving ? '문의 받는 중' : '잠시 멈춤',
                              active: _receiving,
                              onTap: () => setState(() => _receiving = !_receiving),
                            ),
                            if (MediaQuery.sizeOf(context).width >= 600) ...[
                              const SizedBox(width: 10),
                              _statusPill('POS 미연결', onTap: () => _selectTab(1)),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (widget.openWorkspace case final openWorkspace?)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CounterButton(
                          label: '약국 담당자 로그인',
                          onPressed: () => openWorkspace(context),
                        ),
                      ),
                    ),
                  const Divider(height: 1),
                  Expanded(
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        _inbox(wide),
                        _inventory(),
                        _fileReview(),
                        widget.payment,
                        _settings(dark),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logo(bool dark) => Image.asset(
    dark ? 'assets/images/app_icon_dark.png' : 'assets/images/app_icon_light.png',
    width: 30,
    height: 30,
    excludeFromSemantics: true,
  );

  Widget _bottomTabs(ColorScheme scheme) => Material(
    color: scheme.surface,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: Row(
              children: [
                for (final (index, (label, icon)) in _tabs.indexed)
                  if (index != 3)
                    Expanded(child: _navItem(index, label, icon, scheme, vertical: true)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _navItem(
    int index,
    String label,
    IconData icon,
    ColorScheme scheme, {
    required bool vertical,
  }) {
    final active = _tab == index || (_tab == 3 && index == 4);
    final color = active ? scheme.primary : scheme.onSurfaceVariant;
    final caption = Text(
      label,
      textAlign: vertical ? TextAlign.center : TextAlign.start,
      style: TextStyle(color: color, fontSize: vertical ? 12 : 15, fontWeight: FontWeight.w700),
    );
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active && !vertical ? scheme.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _selectTab(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              child: vertical
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 24, color: color),
                        const SizedBox(height: 3),
                        caption,
                      ],
                    )
                  : Row(
                      children: [
                        Icon(icon, size: 21, color: color),
                        const SizedBox(width: 11),
                        Expanded(child: caption),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(List<Widget> children) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );

  Widget _title(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(value, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _card(List<Widget> children) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );

  Widget _inbox(bool wide) {
    final scheme = Theme.of(context).colorScheme;
    final names = ['응답 필요', '응답 완료', '만료'];
    final rows = _requests.indexed.where((entry) => _status(entry.$1) == _filter);
    final list = Material(
      color: scheme.surface,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < names.length; i++)
                  CounterButton(
                    compact: true,
                    label:
                        '${names[i]} ${_requests.indexed.where((entry) => _status(entry.$1) == i).length}',
                    selected: _filter == i,
                    onPressed: () => setState(() {
                      _filter = i;
                      _detailOpen = false;
                    }),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final (index, (item, meta, origin, deadline)) in rows) ...[
            InkWell(
              onTap: () => setState(() {
                _request = index;
                _detailOpen = true;
              }),
              child: Ink(
                color: _detailOpen && _request == index ? scheme.primaryContainer : scheme.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$meta  ·  $origin', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(item, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        _sentRequests.contains(index) ? '시연 응답 완료' : deadline,
                        style: TextStyle(
                          color: _status(index) == 2 ? scheme.error : scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
          ],
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('이 상태의 문의가 없어요.'),
            ),
        ],
      ),
    );

    final detail = _page([
      if (!wide)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _detailOpen = false),
            child: const Text('문의 목록으로'),
          ),
        ),
      _title('품목별 응답'),
      if (_expired) const Text('응답 기한이 지나 이 문의에는 답할 수 없어요.'),
      for (final item in _requestProducts) ...[
        _card([
          Text(item, style: Theme.of(context).textTheme.titleMedium),
          Text('가상 재고 · ${_stock[item]}개 · 참고용'),
          const SizedBox(height: 12),
          if (_sent)
            Text(_draft[item]!)
          else if (!_expired)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final choice in _choices)
                  CounterButton(
                    label: choice,
                    selected: _draft[item] == choice,
                    onPressed: () => setState(() => _draft[item] = choice),
                  ),
              ],
            ),
        ]),
        const SizedBox(height: 12),
      ],
      if (!_sent && !_expired)
        CounterButton(
          label: '시연 응답 보내기',
          primary: true,
          onPressed: _draft.length != _requestProducts.length
              ? null
              : () => setState(() {
                  _sentRequests.add(_request);
                  _filter = 1;
                }),
        ),
    ]);

    if (!wide) return _detailOpen ? detail : list;
    return Row(
      children: [
        SizedBox(width: 290, child: list),
        const VerticalDivider(width: 1),
        Expanded(child: _detailOpen ? detail : const Center(child: Text('목록에서 문의를 선택해 주세요.'))),
      ],
    );
  }

  Widget _inventory() => _page([
    _title('재고 기록'),
    Text('전체 ${_stock.length}품목 · 재고 0 ${_stock.values.where((value) => value == 0).length}품목'),
    const SizedBox(height: 12),
    _card([
      for (final item in _stock.entries)
        _dataRow(
          item.key,
          item.key == '시연 품목 A' && _applied ? '시연 파일 반영' : '시연 기준 자료',
          '${item.value}개',
        ),
    ]),
    const SizedBox(height: 12),
    CounterButton(label: '가상 CSV 검토하기', onPressed: () => _selectTab(2)),
  ]);

  Widget _fileReview() => _page([
    _title('재고 파일 검토'),
    Text(_applied ? '검토 완료 › 시연 재고 반영' : '가상 파일 선택 › 항목 확인 › 반영'),
    const SizedBox(height: 16),
    if (_preview == null)
      CounterButton(
        label: '가상 CSV 불러오기',
        primary: true,
        onPressed: () => setState(() {
          _preview = parseInventoryCsv(
            utf8.encode(
              '약품코드,약품명,재고수량,단위,재고기준시각\n'
              'SAMPLE-001,시연 품목 A,16,개,2026-11-27T09:00:00+09:00',
            ),
          );
          _confirmed = false;
          _applied = false;
        }),
      )
    else
      _card([
        for (final row in _preview!)
          _dataRow(
            row['display_name']!,
            '${row['product_code']} · ${row['as_of']}',
            '${row['quantity']}${row['unit']}',
          ),
        CounterButton(
          label: '품목과 수량을 확인했어요',
          icon: _confirmed ? Icons.check_box_outlined : Icons.check_box_outline_blank,
          selected: _confirmed,
          onPressed: _applied ? null : () => setState(() => _confirmed = !_confirmed),
        ),
        const SizedBox(height: 8),
        CounterButton(
          label: _applied ? '시연 재고 반영 완료' : '시연 재고에 반영',
          primary: true,
          onPressed: !_confirmed || _applied
              ? null
              : () => setState(() {
                  for (final row in _preview!) {
                    _stock[row['display_name']!] = int.parse(row['quantity']!);
                  }
                  _applied = true;
                }),
        ),
        if (_applied) TextButton(onPressed: () => _selectTab(1), child: const Text('재고 기록 보기')),
      ]),
  ]);

  Widget _dataRow(String title, String subtitle, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );

  Widget _statusPill(String label, {bool active = false, required VoidCallback onTap}) {
    final scheme = Theme.of(context).colorScheme;
    final green = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xff2fcb76)
        : const Color(0xff0a7f43);
    final color = active ? green : scheme.onSurfaceVariant;
    final shape = BorderRadius.circular(999);
    return Material(
      color: active ? green.withValues(alpha: .13) : scheme.surfaceContainerHighest,
      borderRadius: shape,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _settingGroup(String title, List<Widget> rows) => _card([
    Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 8),
    for (final (index, row) in rows.indexed) ...[
      if (index > 0) const Divider(height: 1),
      row,
    ],
  ]);

  Widget _settingRow(String title, String subtitle, [Widget? trailing]) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing],
        ],
      ),
    );
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) {
    final scheme = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(999);
    return Semantics(
      label: label,
      toggled: value,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: shape,
          onTap: () => onChanged(!value),
          child: SizedBox(
            width: 54,
            height: 48,
            child: Center(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                width: 51,
                height: 31,
                padding: const EdgeInsets.all(3),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value ? const Color(0xff28a963) : scheme.outline,
                  borderRadius: shape,
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: SizedBox.square(dimension: 25),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _settings(bool dark) => _page([
    _settingGroup('알림·화면', [
      for (final (index, (label, hint)) in _alertSettings.indexed)
        _settingRow(
          label,
          hint,
          _switch(
            label,
            _settingsValues[index],
            (value) => setState(() => _settingsValues[index] = value),
          ),
        ),
    ]),
    const SizedBox(height: 14),
    _settingGroup('문의 받기', [
      _settingRow(
        '지금 상태',
        _receiving ? '문의를 받고 있어요' : '시연 문의를 잠시 멈췄어요',
        CounterButton(
          compact: true,
          label: _receiving ? '잠시 멈추기' : '다시 받기',
          onPressed: () => setState(() => _receiving = !_receiving),
        ),
      ),
      _settingRow('영업시간', '시연 일정 · 평일 09:00~21:00 · 토 10:00~18:00'),
      _settingRow('근무 약사', '시연 근무자'),
    ]),
    const SizedBox(height: 14),
    _settingGroup('재고 연동', [
      _settingRow(
        'POS 연동 방식',
        '파일 가져오기 시연',
        CounterButton(compact: true, label: '파일 올리기', onPressed: () => _selectTab(2)),
      ),
      _settingRow('오래된 재고 표시', '재고 자료의 기준시각을 확인해 주세요.'),
    ]),
    const SizedBox(height: 14),
    _settingGroup('기기', [
      _settingRow('약리 카운터', '시연용 단말기'),
      _settingRow(
        '어두운 화면',
        '단말기의 표시 테마',
        _switch('어두운 화면', widget.darkMode ?? dark, (value) => widget.onTheme(value)),
      ),
      _settingRow(
        '결제 시연',
        '가상 상품 결제',
        CounterButton(compact: true, label: '결제 열기', onPressed: () => _selectTab(3)),
      ),
    ]),
  ]);
}
