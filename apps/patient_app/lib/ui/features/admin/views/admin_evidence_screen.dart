import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

class AdminEvidenceScreen extends StatefulWidget {
  const AdminEvidenceScreen({
    super.key,
    required this.repository,
    required this.path,
    required this.title,
  });
  final AdminReviewRepository repository;
  final String path, title;
  @override
  State<AdminEvidenceScreen> createState() => _AdminEvidenceScreenState();
}

class _AdminEvidenceScreenState extends State<AdminEvidenceScreen> with WidgetsBindingObserver {
  AdminEvidence? _evidence;
  MemoryImage? _image;
  String? _error;
  bool _loading = true;
  int _generation = 0;
  Timer? _timeout;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  void _clear() {
    _generation++;
    _timeout?.cancel();
    _image?.evict();
    _image = null;
    _evidence = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _clear();
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '앱을 벗어나 증빙을 숨겼어요. 다시 열어 주세요.';
        });
      }
    }
  }

  Future<void> _load() async {
    _clear();
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repository.evidence(widget.path);
      if (!mounted || generation != _generation) return;
      setState(() {
        _evidence = data;
        _image = data.isPdf ? null : MemoryImage(data.bytes);
        _loading = false;
      });
      _timeout = Timer(const Duration(seconds: 55), () {
        _clear();
        if (mounted) setState(() => _error = '열람 시간이 지났어요. 다시 확인해 주세요.');
      });
    } on AdminReviewException catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = '증빙을 표시하지 못했어요.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: Text(widget.title)),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '비공개 증빙 · 두 손가락으로 확대 · 55초 후 자동 숨김',
              style: TextStyle(color: context.palette.textSecondary),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          OutlinedButton(onPressed: _load, child: const Text('다시 열기')),
                        ],
                      ),
                    ),
                  )
                : _evidence == null
                ? const SizedBox()
                : _evidence!.isPdf
                ? PdfViewer.data(
                    _evidence!.bytes,
                    sourceName: 'private-evidence-${identityHashCode(_evidence!.bytes)}',
                    params: PdfViewerParams(
                      backgroundColor: context.palette.surfaceMuted,
                      textSelectionParams: const PdfTextSelectionParams(enabled: false),
                      linkHandlerParams: PdfLinkHandlerParams(onLinkTap: (_) {}),
                      errorBannerBuilder: (context, error, stack, document) =>
                          const Center(child: Text('PDF를 표시하지 못했어요. 자료를 확인하고 다시 열어 주세요.')),
                      loadingBannerBuilder: (context, loaded, total) =>
                          const Center(child: CircularProgressIndicator()),
                    ),
                  )
                : InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 6,
                    child: Center(
                      child: Image(
                        image: _image!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Text('사진을 표시하지 못했어요. 다시 열어 주세요.'),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}
