// Local iOS simulator demo only. No accounts, network, or real inquiries.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const LiveShowcaseApp());

class LiveShowcaseApp extends StatelessWidget {
  const LiveShowcaseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '약리 Live Activity 시연',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff008e89)),
      scaffoldBackgroundColor: const Color(0xfff4f8f8),
    ),
    home: const LiveShowcaseScreen(),
  );
}

class LiveShowcaseScreen extends StatefulWidget {
  const LiveShowcaseScreen({super.key});
  @override
  State<LiveShowcaseScreen> createState() => _LiveShowcaseScreenState();
}

class _LiveShowcaseScreenState extends State<LiveShowcaseScreen> {
  static const channel = MethodChannel('kr.ac.daelim.yakri/staff_live_activity');
  static const states = <(String, String, String, IconData)>[
    ('waiting', '약국 확인 대기', '문의가 전송되고 약국의 확인을 기다려요.', Icons.schedule_rounded),
    ('received', '약국 확인 중', '약국 담당자가 문의를 확인했어요.', Icons.visibility_outlined),
    ('answered', '답변 도착', '약국에서 답변이 도착했어요.', Icons.check_circle_outline_rounded),
    ('answered_demo', '시연 응답 도착', '시연용 자동응답임을 구분해요.', Icons.science_outlined),
    ('cancelled', '문의 취소', '사용자가 문의를 취소한 상태예요.', Icons.cancel_outlined),
    ('expired', '응답 기간 만료', '정해진 응답 기간이 지난 상태예요.', Icons.timer_off_outlined),
    ('unavailable', '확인할 수 없음', '상태를 확인할 수 없을 때 표시해요.', Icons.help_outline_rounded),
    ('stale', '업데이트 필요', '마지막 확인 이후 정보가 오래된 상태예요.', Icons.cloud_off_outlined),
  ];
  String? selected;
  String message = '아래에서 상태를 선택해 시작하세요.';
  bool busy = false;
  int syntheticMedicineCount = 0;

  Future<void> change(String state, String label) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '화면을 업데이트하고 있어요.';
    });
    try {
      final ok = await channel.invokeMethod<bool>('patientUpdate', {
        'phase': state == 'stale' ? 'waiting' : state,
        if (syntheticMedicineCount == 1) 'medicineSummary': '가상 약품 A',
        if (syntheticMedicineCount == 3) 'medicineSummary': '가상 약품 A 외 2개',
        if (state == 'stale')
          'validUntilMillis': DateTime.now()
              .subtract(const Duration(minutes: 1))
              .millisecondsSinceEpoch,
      });
      if (!mounted) return;
      setState(() {
        if (ok == true) {
          selected = state;
          message = '$label 상태를 적용했어요. 홈 화면에서 상단을 길게 눌러 확인하세요.';
        } else {
          message = '적용하지 못했어요. iOS의 실시간 현황 허용 상태를 확인해 주세요.';
        }
      });
    } on PlatformException {
      if (mounted) setState(() => message = '실시간 현황을 시작하지 못했어요. 기기 설정을 확인해 주세요.');
    } on MissingPluginException {
      if (mounted) setState(() => message = '이 기기에서는 시연을 사용할 수 없어요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> stop() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final ok = await channel.invokeMethod<bool>('patientStop');
      if (mounted) {
        setState(() {
          if (ok == true) {
            selected = null;
            message = '시연을 종료했어요.';
          } else {
            message = '시연을 종료하지 못했어요.';
          }
        });
      }
    } on Exception {
      if (mounted) setState(() => message = '시연을 종료하지 못했어요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Live Activity 시연'), backgroundColor: const Color(0xfff4f8f8)),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Text(
            '문의 상태를 직접 바꿔보세요',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xff102b35)),
          ),
          const SizedBox(height: 8),
          const Text(
            '모의 데이터로 Dynamic Island와 잠금 화면을 확인합니다. 실제 문의는 변경되지 않아요.',
            style: TextStyle(height: 1.45, color: Color(0xff526873)),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xffdff3ef),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(message, style: const TextStyle(height: 1.4, color: Color(0xff075b56))),
          ),
          const SizedBox(height: 14),
          const Text('모의 약품명 표시', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            key: const Key('demo-medicine-count'),
            segments: const [
              ButtonSegment(value: 0, label: Text('숨김')),
              ButtonSegment(value: 1, label: Text('1개')),
              ButtonSegment(value: 3, label: Text('3개')),
            ],
            selected: {syntheticMedicineCount},
            onSelectionChanged: busy
                ? null
                : (values) {
                    setState(() => syntheticMedicineCount = values.single);
                    final current = selected;
                    if (current != null) {
                      final label = states.firstWhere((item) => item.$1 == current).$2;
                      change(current, label);
                    }
                  },
          ),
          const SizedBox(height: 12),
          for (final (id, title, subtitle, icon) in states)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  key: ValueKey('demo-$id'),
                  enabled: !busy,
                  onTap: () => change(id, title),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: selected == id ? const Color(0xff008e89) : const Color(0xffe2eceb),
                      width: selected == id ? 2 : 1,
                    ),
                  ),
                  leading: Icon(icon, color: const Color(0xff008e89)),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(subtitle),
                  trailing: Icon(
                    selected == id ? Icons.check_circle : Icons.chevron_right,
                    color: const Color(0xff008e89),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : stop,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Live Activity 종료'),
          ),
        ],
      ),
    ),
  );
}
