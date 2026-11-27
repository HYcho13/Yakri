import 'package:flutter/material.dart';
import 'package:supabase/supabase.dart';

class Pharmacy {
  const Pharmacy(this.id, this.name);
  final String id, name;
}

class Inquiry {
  const Inquiry(this.status, this.items, this.origin);
  final String status;
  final List<String> items;
  final String? origin;
}

class StockRecord {
  const StockRecord(this.name, this.quantity, this.unit, this.asOf, this.stale);
  final String name, unit, asOf;
  final int quantity;
  final bool stale;
}

abstract interface class WorkspaceRepository {
  Future<List<Pharmacy>> signIn(String email, String password);
  Future<List<Inquiry>> inquiries(String pharmacyId);
  Future<List<StockRecord>> inventory(String pharmacyId);
  Future<void> signOut();
}

class SupabaseWorkspaceRepository implements WorkspaceRepository {
  SupabaseWorkspaceRepository(String url, String key)
    : client = SupabaseClient(url, key);
  final SupabaseClient client;
  @override
  Future<List<Pharmacy>> signIn(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    try {
      final context = await client.rpc('get_staff_account_context');
      if (context is! Map || context['can_respond'] != true) {
        throw StateError('staff access required');
      }
      final rows = await client.rpc('list_demo_operator_pharmacies') as List;
      return [
        for (final row in rows)
          Pharmacy(row['pharmacy_id'] as String, row['display_name'] as String),
      ];
    } catch (_) {
      await client.auth.signOut();
      rethrow;
    }
  }

  @override
  Future<List<Inquiry>> inquiries(String pharmacyId) async {
    final context = await client.rpc('get_staff_account_context');
    if (context is! Map || context['can_respond'] != true) {
      throw StateError('staff access required');
    }
    final rows = await client.rpc(
      'list_demo_operator_inquiries',
      params: {'selected_pharmacy_id': pharmacyId},
    ) as List;
    return [
      for (final row in rows)
        Inquiry(row['status'] as String, [
          for (final item in row['medicine_items'] as List)
            item['displayName'] as String,
        ], row['response_origin'] as String?),
    ];
  }

  @override
  Future<List<StockRecord>> inventory(String pharmacyId) async {
    final result = await client.rpc(
      'inventory_list',
      params: {
        'selected_pharmacy_id': pharmacyId,
        'search_text': '',
        'page_offset': 0,
      },
    );
    if (result is! Map || result['rows'] is! List) {
      throw const FormatException('invalid inventory response');
    }
    return [
      for (final row in result['rows'] as List)
        StockRecord(
          row['display_name'] as String,
          (row['quantity'] as num).toInt(),
          row['unit'] as String,
          row['as_of'] as String,
          row['is_stale'] == true,
        ),
    ];
  }

  @override
  Future<void> signOut() => client.auth.signOut();
}

class LiveWorkspace extends StatefulWidget {
  const LiveWorkspace({super.key, required this.repository});
  final WorkspaceRepository repository;
  @override
  State<LiveWorkspace> createState() => _LiveWorkspaceState();
}

class _LiveWorkspaceState extends State<LiveWorkspace> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false, signedIn = false;
  int generation = 0;
  String? error, selected;
  List<Pharmacy> pharmacies = [];
  List<Inquiry> items = [];
  List<StockRecord> stock = [];
  bool stockLoaded = false;
  @override
  void dispose() {
    generation++;
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (busy) return;
    final current = ++generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.repository.signIn(email.text, password.text);
      if (!mounted || current != generation) return;
      password.clear();
      setState(() {
        signedIn = true;
        pharmacies = result;
      });
    } catch (_) {
      if (mounted && current == generation) {
        setState(() => error = '로그인 또는 담당자 권한을 확인하지 못했어요.');
      }
    } finally {
      if (mounted && current == generation) setState(() => busy = false);
    }
  }

  Future<void> load(String id) async {
    final current = ++generation;
    setState(() {
      selected = id;
      items = [];
      stock = [];
      stockLoaded = false;
      busy = true;
      error = null;
    });
    try {
      final result = await widget.repository.inquiries(id);
      if (mounted && current == generation) setState(() => items = result);
    } catch (_) {
      if (mounted && current == generation) {
        setState(() {
          items = [];
          error = '문의를 불러오지 못했어요. 권한과 연결을 확인해 주세요.';
        });
      }
    } finally {
      if (mounted && current == generation) setState(() => busy = false);
    }
  }

  Future<void> loadInventory(String id) async {
    if (busy || selected != id) return;
    final current = ++generation;
    setState(() {
      stock = [];
      stockLoaded = false;
      busy = true;
      error = null;
    });
    try {
      final result = await widget.repository.inventory(id);
      if (mounted && current == generation) {
        setState(() {
          stock = result;
          stockLoaded = true;
        });
      }
    } catch (_) {
      if (mounted && current == generation) {
        setState(() {
          stock = [];
          error = '재고 기록을 조회하지 못했어요. 약국 소속과 권한을 확인해 주세요.';
        });
      }
    } finally {
      if (mounted && current == generation) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    generation++;
    setState(() {
      signedIn = false;
      busy = true;
      selected = null;
      pharmacies = [];
      items = [];
      stock = [];
      stockLoaded = false;
      error = null;
      password.clear();
    });
    try {
      await widget.repository.signOut();
    } catch (_) {
      if (mounted) {
        setState(() => error = '서버 로그아웃에 실패했어요. 앱을 종료하고 다시 확인해 주세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('약리 약국 업무 · 서버 연결'),
      actions: [
        if (signedIn) TextButton(onPressed: logout, child: const Text('로그아웃')),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (!signedIn) ...[
              Text(
                '약국 담당자 로그인',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const Text('승인된 담당자 계정으로 로그인하세요.'),
              TextField(
                controller: email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: '이메일'),
              ),
              TextField(
                controller: password,
                enabled: !busy,
                obscureText: true,
                decoration: const InputDecoration(labelText: '비밀번호'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : login,
                child: const Text('로그인'),
              ),
            ] else ...[
              Text('문의함', style: Theme.of(context).textTheme.headlineSmall),
              const Text('프로젝트 문의 조회 화면입니다. 응답 전송과 자동 재고 안내는 아직 연결되지 않았습니다.'),
              if (pharmacies.isEmpty) const Text('조회 가능한 업무 약국이 없습니다.'),
              if (pharmacies.isNotEmpty)
                DropdownButton<String>(
                  value: selected,
                  hint: const Text('업무 약국 선택'),
                  isExpanded: true,
                  items: [
                    for (final p in pharmacies)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: busy
                      ? null
                      : (id) {
                          if (id != null) load(id);
                        },
                ),
              if (selected != null)
                TextButton(
                  onPressed: busy ? null : () => load(selected!),
                  child: const Text('문의 새로고침'),
                ),
              for (final item in items)
                Card(
                  child: ListTile(
                    title: Text(item.items.join(', ')),
                    subtitle: Text(
                      '상태: ${item.status} · 출처: ${item.origin ?? '확인 불가'}',
                    ),
                  ),
                ),
              if (selected != null && !busy && items.isEmpty && error == null)
                const Text('조회된 문의가 없습니다.'),
              if (selected != null) ...[
                const Divider(height: 32),
                Text('재고 기록', style: Theme.of(context).textTheme.titleLarge),
                const Text(
                  '기록 시점의 정보이며 현재 재고나 조제 가능 여부를 보장하지 않습니다. 처음 50개만 표시합니다.',
                ),
                TextButton(
                  onPressed: busy ? null : () => loadInventory(selected!),
                  child: const Text('재고 기록 조회'),
                ),
                if (stockLoaded && stock.isEmpty)
                  const Text('조회된 재고 기록이 없습니다.'),
                for (final row in stock)
                  Card(
                    child: ListTile(
                      title: Text(row.name),
                      subtitle: Text(
                        '기준: ${row.asOf} · ${row.stale ? '24시간 이전 · 재확인 필요' : '최근 기록 · 재확인 권장'}',
                      ),
                      trailing: Text('${row.quantity} ${row.unit}'),
                    ),
                  ),
              ],
            ],
            if (busy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator(),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
