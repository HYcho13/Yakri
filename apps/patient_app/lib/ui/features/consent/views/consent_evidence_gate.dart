import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_screen.dart';

class ConsentEvidenceGate extends StatefulWidget {
  const ConsentEvidenceGate({required this.repository, required this.child, super.key});
  final ConsentEvidenceRepository repository;
  final Widget child;
  @override
  State<ConsentEvidenceGate> createState() => _ConsentEvidenceGateState();
}

class _ConsentEvidenceGateState extends State<ConsentEvidenceGate> {
  late Future<(ConsentManifest, bool)> _status = _load();
  Future<(ConsentManifest, bool)> _load() async {
    final manifest = await widget.repository.manifest();
    final list = await widget.repository.list();
    return (manifest, list.any((r) => r.documentHash == manifest.hash));
  }

  void _reload() => setState(() {
    _status = _load();
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<(ConsentManifest, bool)>(
    future: _status,
    builder: (context, snapshot) {
      final en = Localizations.localeOf(context).languageCode == 'en';
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(en ? 'Could not check consent records.' : '동의 기록을 확인하지 못했어요.'),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _reload, child: Text(en ? 'Try again' : '다시 시도')),
                ],
              ),
            ),
          ),
        );
      }
      final (manifest, done) = snapshot.data!;
      return done
          ? widget.child
          : ConsentEvidenceScreen(
              key: ValueKey(manifest.hash),
              repository: widget.repository,
              manifest: manifest,
              onCompleted: _reload,
            );
    },
  );
}
