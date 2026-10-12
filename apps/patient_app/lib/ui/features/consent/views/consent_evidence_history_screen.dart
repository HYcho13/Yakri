import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_screen.dart';

class ConsentEvidenceHistoryScreen extends StatefulWidget {
  const ConsentEvidenceHistoryScreen({required this.repository, super.key});
  final ConsentEvidenceRepository repository;
  @override
  State<ConsentEvidenceHistoryScreen> createState() => _ConsentEvidenceHistoryScreenState();
}

class _ConsentEvidenceHistoryScreenState extends State<ConsentEvidenceHistoryScreen> {
  late Future<List<ConsentReceipt>> _history = widget.repository.list();
  bool _busy = false;
  void _reload() => setState(() {
    _history = widget.repository.list();
  });
  Future<void> _capture() async {
    setState(() => _busy = true);
    try {
      final manifest = await widget.repository.manifest();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConsentEvidenceScreen(
            repository: widget.repository,
            manifest: manifest,
            onCompleted: () => Navigator.of(context).pop(),
          ),
        ),
      );
      if (mounted) _reload();
    } catch (_) {
      _error();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _error() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Localizations.localeOf(context).languageCode == 'en'
                ? 'Could not complete this request. Please try again.'
                : '요청을 완료하지 못했어요. 다시 시도해 주세요.',
          ),
        ),
      );
    }
  }

  Future<void> _read(ConsentReceipt receipt) async {
    setState(() => _busy = true);
    try {
      final proof = await widget.repository.read(receipt.id);
      if (!mounted) {
        proof.png?.fillRange(0, proof.png!.length, 0);
        return;
      }
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => _ProofScreen(proof: proof)));
    } catch (_) {
      _error();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(ConsentReceipt receipt) async {
    final en = Localizations.localeOf(context).languageCode == 'en';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(en ? 'Delete stored signature?' : '서명 원본을 삭제할까요?'),
        content: Text(
          en
              ? 'The image cannot be restored. The document and consent history remain until you delete your account.'
              : '이미지는 복구할 수 없습니다. 문서와 동의 이력은 계정 삭제 전까지 유지됩니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(en ? 'Cancel' : '취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(en ? 'Delete signature' : '서명 원본 삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.repository.deleteSignature(receipt.id);
      if (mounted) _reload();
    } catch (_) {
      _error();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(en ? 'Stored consent records' : '보관된 동의·서명'),
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: FutureBuilder<List<ConsentReceipt>>(
            future: _history,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: OutlinedButton(
                    onPressed: _reload,
                    child: Text(en ? 'Reload records' : '기록 다시 확인'),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                children: [
                  Text(
                    en ? 'Private records for your account' : '본인 계정의 비공개 기록',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    en
                        ? 'Only you and designated administrators with an access reason can view signatures. Account deletion removes the files and linked records.'
                        : '서명은 본인과 사유를 남긴 지정 관리자만 확인합니다. 계정 삭제 시 파일과 연결 기록을 함께 삭제합니다.',
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    key: const Key('capture-consent-evidence'),
                    onPressed: _busy ? null : _capture,
                    child: Text(en ? 'Create a new consent record' : '새 동의·서명 기록 만들기'),
                  ),
                  if (snapshot.data!.isEmpty) Text(en ? 'No stored records yet.' : '보관된 기록이 없어요.'),
                  for (final receipt in snapshot.data!)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receipt.hasSignature
                                  ? (en ? 'Signature stored' : '서명 원본 보관 중')
                                  : receipt.deletedAt != null
                                  ? (en ? 'Signature deleted' : '서명 원본 삭제됨')
                                  : (en ? 'Consent record without signature' : '서명 없는 동의 기록'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${en ? 'Server received' : '서버 접수'} ${receipt.receivedAt.toLocal()}',
                            ),
                            Wrap(
                              spacing: 12,
                              children: [
                                TextButton(
                                  onPressed: _busy ? null : () => _read(receipt),
                                  child: Text(en ? 'View details' : '상세 보기'),
                                ),
                                if (receipt.hasSignature)
                                  TextButton(
                                    onPressed: _busy ? null : () => _delete(receipt),
                                    child: Text(en ? 'Delete signature' : '서명 원본 삭제'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProofScreen extends StatefulWidget {
  const _ProofScreen({required this.proof});
  final ConsentProof proof;
  @override
  State<_ProofScreen> createState() => _ProofScreenState();
}

class _ProofScreenState extends State<_ProofScreen> with WidgetsBindingObserver {
  ui.Image? _image;
  bool _hidden = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _decode();
  }

  Future<void> _decode() async {
    final png = widget.proof.png;
    if (png == null) return;
    try {
      final codec = await ui.instantiateImageCodec(png);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted || _hidden) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } catch (_) {
      if (mounted) setState(() => _hidden = true);
    }
  }

  void _clear() {
    _image?.dispose();
    _image = null;
    final Uint8List? png = widget.proof.png;
    png?.fillRange(0, png.length, 0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _clear();
      if (mounted) setState(() => _hidden = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(en ? 'Consent record details' : '동의 증빙 상세'),
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text(
                '${en ? 'Server received' : '서버 접수'} ${widget.proof.receipt.receivedAt.toLocal()}',
              ),
              SelectableText('ID ${widget.proof.receipt.id}'),
              if (_image != null)
                AspectRatio(
                  aspectRatio: 640 / 240,
                  child: RawImage(image: _image, fit: BoxFit.contain),
                ),
              if (_hidden)
                Text(
                  en
                      ? 'Preview cleared. Reopen details to view it again.'
                      : '미리보기를 비웠어요. 다시 열면 확인할 수 있습니다.',
                ),
              if (!widget.proof.receipt.hasSignature)
                Text(en ? 'No signature image is stored.' : '보관된 서명 원본이 없습니다.'),
              const SizedBox(height: 16),
              Text(
                en ? 'Account consent history' : '계정 동의 처리 이력',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final event in widget.proof.receipt.events)
                Text(
                  '${event.documentType} · ${event.version} · ${event.action == 'withdrawn' ? (en ? 'Withdrawn' : '철회') : (en ? 'Accepted' : '동의')} · ${event.at.toLocal()}',
                ),
              for (final doc in widget.proof.receipt.documents)
                ExpansionTile(
                  title: Text('${doc.title} · ${doc.version}'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(doc.body, style: const TextStyle(height: 1.6)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
