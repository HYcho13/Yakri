import 'package:yakri_patient/ui/features/presentation/presentation_app.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';

import 'counter_showcase/counter_shadow_repository.dart';
import 'counter_showcase/live_counter_access.dart';
import 'counter_showcase/terminal_mockup_view.dart';

import 'counter_showcase/counter_shell.dart';
import 'counter_showcase/counter_controls.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('YAKRI_PRESENTATION_UI')) {
    runApp(const PresentationApp(terminal: true));
    return;
  }
  WidgetBuilder? liveWorkspace;
  if (const bool.fromEnvironment('YAKRI_COUNTER_LIVE_ACCESS')) {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && key.isNotEmpty) {
      try {
        await Supabase.initialize(
          url: url,
          publishableKey: key,
          authOptions: const FlutterAuthClientOptions(
            localStorage: EmptyLocalStorage(),
            detectSessionInUri: false,
          ),
        );
        final client = Supabase.instance.client;
        liveWorkspace = (_) => LiveCounterAccess(
          auth: SupabaseAuthRepository(client),
          staff: SupabaseStaffAccountRepository(client),
          shadow: SupabaseCounterShadowRepository(client),
          authorizedWorkspace: const bool.fromEnvironment('YAKRI_NATIVE_COUNTER_MOCKUP')
              ? (session) => TerminalMockupView(
                  payment: const CounterPayment(),
                  onSettled: () {},
                  liveSession: session,
                )
              : null,
        );
      } catch (_) {
        // The local counter demo is still usable if the connection setup fails.
      }
    }
  }
  runApp(PaymentTerminalShowcase(liveWorkspace: liveWorkspace));
}

enum _PaymentStep { choose, waiting, approved, declined }

class PaymentTerminalShowcase extends StatelessWidget {
  const PaymentTerminalShowcase({this.liveWorkspace, super.key});

  final WidgetBuilder? liveWorkspace;

  @override
  Widget build(BuildContext context) =>
      CounterShowcaseApp(payment: const CounterPayment(), liveWorkspace: liveWorkspace);
}

class CounterPayment extends StatefulWidget {
  const CounterPayment({super.key});

  @override
  State<CounterPayment> createState() => _PaymentTerminalState();
}

class _PaymentTerminalState extends State<CounterPayment> {
  int _quantity = 1;
  int get _amount => 12500 * _quantity;
  _PaymentStep _step = _PaymentStep.choose;
  String? _method;

  void _reset() => setState(() {
    _step = _PaymentStep.choose;
    _method = null;
    _quantity = 1;
  });

  void _goTo(_PaymentStep step) => setState(() => _step = step);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) {
          final wide = viewport.maxWidth >= 880 && MediaQuery.textScalerOf(context).scale(16) <= 21;
          final summary = _section(
            context,
            [
              Text('시연용 거래 · 실제 청구 없음', style: theme.textTheme.labelLarge),
              const SizedBox(height: 24),
              Text('결제 금액', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                '${NumberFormat.decimalPattern('ko_KR').format(_amount)}원',
                style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Divider(height: 36),
              Text('가상 상품 A · $_quantity개'),
              if (_step == _PaymentStep.choose)
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      tooltip: '수량 줄이기',
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_quantity개'),
                    IconButton(
                      tooltip: '수량 늘리기',
                      onPressed: _quantity < 99 ? () => setState(() => _quantity++) : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
            ],
          );
          final controls = _section(context, _controls(context));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1120 : 640),
                child: wide
                    ? Row(
                        key: const Key('payment-wide-layout'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: summary),
                          const SizedBox(width: 20),
                          Expanded(flex: 2, child: controls),
                        ],
                      )
                    : Column(children: [summary, const SizedBox(height: 16), controls]),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _section(BuildContext context, List<Widget> children) => Card(
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );

  Widget _action(String label, VoidCallback? onPressed) =>
      CounterButton(label: label, onPressed: onPressed, primary: true);

  List<Widget> _controls(BuildContext context) {
    final (title, description, icon) = switch (_step) {
      _PaymentStep.choose => ('결제 수단 선택', '손님이 사용할 결제 수단을 선택해 주세요.', Icons.payments_outlined),
      _PaymentStep.waiting => ('승인 대기', '가상 단말기에서 승인 결과를 선택해 주세요.', Icons.contactless_outlined),
      _PaymentStep.approved => ('시연 결제 완료', '승인된 상태를 확인했어요.', Icons.check_circle_outline),
      _PaymentStep.declined => ('시연 결제 실패', '같은 금액으로 다시 시도하거나 거래를 종료할 수 있어요.', Icons.error_outline),
    };
    return [
      Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
      ),
      const SizedBox(height: 8),
      Text(description),
      const SizedBox(height: 24),
      if (_step == _PaymentStep.choose) ...[
        for (final (method, icon) in [
          ('카드', Icons.credit_card),
          ('간편결제', Icons.phone_iphone),
        ]) ...[
          CounterButton(
            selected: _method == method,
            onPressed: () => setState(() => _method = method),
            icon: _method == method ? Icons.check_circle : icon,
            label: method,
          ),
          const SizedBox(height: 12),
        ],
        _action('결제 요청', _method == null ? null : () => _goTo(_PaymentStep.waiting)),
      ] else ...[
        Text('선택한 결제 수단 · $_method'),
        const SizedBox(height: 16),
        if (_step == _PaymentStep.waiting) ...[
          _action('승인 시연', () => _goTo(_PaymentStep.approved)),
          const SizedBox(height: 12),
          CounterButton(
            label: '실패 시연',
            onPressed: () => _goTo(_PaymentStep.declined),
          ),
          TextButton(onPressed: _reset, child: const Text('결제 취소')),
        ],
        if (_step == _PaymentStep.declined) ...[
          _action('다시 시도', () => _goTo(_PaymentStep.waiting)),
          TextButton(onPressed: _reset, child: const Text('거래 종료')),
        ],
        if (_step == _PaymentStep.approved) _action('다음 시연 시작', _reset),
      ],
    ];
  }
}
