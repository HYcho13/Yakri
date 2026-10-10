import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/legal_documents.g.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

enum LegalDocument { terms, privacy }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({required this.document, super.key});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final content = document == LegalDocument.terms ? legalTerms : legalPrivacy;
    return Scaffold(
      appBar: YakriAppBar(context: context, title: Text(content.title)),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 28, 0, 40),
            children: [
              Text(content.title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                '시행일 ${content.version} · 버전 ${content.version}',
                style: TextStyle(color: context.palette.textSecondary),
              ),
              const SizedBox(height: 22),
              Text(
                content.notice,
                style: const TextStyle(height: 1.6, fontWeight: FontWeight.w600),
              ),
              for (final section in content.sections) ...[
                const SizedBox(height: 26),
                Text(section.$1, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(section.$2, style: const TextStyle(height: 1.65)),
              ],
              const SizedBox(height: 30),
              Text(
                '운영자 정보와 법률 검토가 필요한 항목은 출시 전 확정됩니다.',
                style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
