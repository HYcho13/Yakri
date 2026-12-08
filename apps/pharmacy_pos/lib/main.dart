import 'demo_stock_ledger.dart';
import 'live_workspace.dart';

import 'package:flutter/material.dart';

void main() => runApp(const YakriPosApp());

class YakriPosApp extends StatelessWidget {
  const YakriPosApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '약리 약국 업무',
    theme: ThemeData(
      colorSchemeSeed: const Color(0xff087e78),
      useMaterial3: true,
    ),
    home: const PosHome(),
  );
}

class PosHome extends StatefulWidget {
  const PosHome({super.key});
  @override
  State<PosHome> createState() => _PosHomeState();
}

class _PosHomeState extends State<PosHome> {
  int page = 0;
  String? selected;
  bool sent = false;
  final _ledger = DemoStockLedger();
  final _quantity = TextEditingController();
  static const _movementLabels = {
    StockMovement.opening: '초기 재고 등록',
    StockMovement.inbound: '입고 기록',
    StockMovement.sale: '판매 기록',
    StockMovement.count: '마감 실사',
  };

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _recordMovement(StockMovement movement) {
    final quantity = int.tryParse(_quantity.text.trim());
    if (quantity == null || !_ledger.record(movement, quantity)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('유효한 수량을 입력해 주세요. 판매 수량은 현재 재고를 넘을 수 없어요.'),
        ),
      );
      return;
    }
    _quantity.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('약리  |  약국 업무'),
      actions: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('시연용 · 서버 연결 안 됨'),
        ),
        TextButton(
          onPressed: () {
            const url = String.fromEnvironment('SUPABASE_URL');
            const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
            final uri = Uri.tryParse(url);
            if (uri == null ||
                uri.scheme != 'https' ||
                uri.host.isEmpty ||
                key.isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('서버 연결 설정이 필요합니다.')));
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LiveWorkspace(
                  repository: SupabaseWorkspaceRepository(url, key),
                ),
              ),
            );
          },
          child: const Text('담당자 로그인'),
        ),
      ],
    ),
    body: LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: page,
                onDestinationSelected: (v) => setState(() => page = v),
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.inbox_outlined),
                    label: Text('문의함'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.inventory_2_outlined),
                    label: Text('재고'),
                  ),
                ],
              ),
            if (wide) const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  if (!wide)
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('문의함')),
                        ButtonSegment(value: 1, label: Text('재고')),
                      ],
                      selected: {page},
                      onSelectionChanged: (v) => setState(() => page = v.first),
                    ),
                  Expanded(
                    child: page == 0 ? _inbox(context) : _inventory(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
  Widget _inbox(BuildContext context) => ListView(
    padding: const EdgeInsets.all(28),
    children: [
      Text('문의함', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text('가상 문의로 화면과 응답 동작을 체험합니다. 실제 약국이나 사용자에게 전송되지 않습니다.'),
      const SizedBox(height: 24),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sent ? '시연 응답 완료' : '답변 대기 · 시연 문의',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              const Text('가상 약품 A · 재고 문의'),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final value in ['보유 확인', '확인 필요'])
                    ChoiceChip(
                      label: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(value),
                      ),
                      selected: selected == value,
                      onSelected: sent
                          ? null
                          : (_) => setState(() => selected = value),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: selected == null || sent
                    ? null
                    : () => setState(() => sent = true),
                icon: const Icon(Icons.send_outlined),
                label: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Text('시연 응답 처리'),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
  Widget _inventory(BuildContext context) => ListView(
    padding: const EdgeInsets.all(28),
    children: [
      Text('재고 기록', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text('가상 재고 · 실제 보유 또는 조제 가능 여부를 뜻하지 않습니다.'),
      const SizedBox(height: 24),
      Card(
        child: ListTile(
          leading: const Icon(Icons.inventory_2_outlined),
          title: const Text('가상 약품 A'),
          subtitle: const Text('초기 재고 등록은 이 시연 원장을 새로 시작해요.'),
          trailing: Text('${_ledger.balance}개'),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        key: const Key('demo-stock-quantity'),
        controller: _quantity,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: '수량',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final entry in _movementLabels.entries)
            OutlinedButton(
              onPressed: () => _recordMovement(entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
      const Divider(height: 36),
      Text('재고 변동 내역', style: Theme.of(context).textTheme.titleMedium),
      for (final entry in _ledger.entries.reversed)
        ListTile(
          title: Text(_movementLabels[entry.movement]!),
          subtitle: Text('입력 수량 ${entry.quantity}개'),
          trailing: Text('${entry.delta > 0 ? '+' : ''}${entry.delta}개'),
        ),
    ],
  );
}
