import 'dart:convert';
import 'dart:io';

/// Copies only the web app's public Supabase connection settings for local Flutter runs.
void main() {
  final source = File('../pharmacy_portal/.env.local');
  if (!source.existsSync()) {
    stderr.writeln('웹 앱의 .env.local 파일을 찾지 못했어요.');
    exitCode = 1;
    return;
  }

  final values = <String, String>{};
  for (final line in source.readAsLinesSync()) {
    final entry = line.trim();
    if (entry.isEmpty || entry.startsWith('#')) continue;
    final separator = entry.indexOf('=');
    if (separator < 1) continue;
    values[entry.substring(0, separator)] = entry.substring(separator + 1).trim();
  }

  final url = values['VITE_SUPABASE_URL'];
  final key = values['VITE_SUPABASE_PUBLISHABLE_KEY'];
  if (url == null ||
      Uri.tryParse(url)?.scheme != 'https' ||
      key == null ||
      !key.startsWith('sb_publishable_')) {
    stderr.writeln('웹 앱의 공개 Supabase URL 또는 publishable key가 올바르지 않아요.');
    exitCode = 1;
    return;
  }

  final target = File('.env.auth.json');
  target.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({
      'SUPABASE_URL': url,
      'SUPABASE_PUBLISHABLE_KEY': key,
    })}\n',
  );
  stdout.writeln('앱 인증 연결 설정을 .env.auth.json에 준비했어요.');
}
