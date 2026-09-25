abstract final class LegalDocumentUrls {
  static const terms = String.fromEnvironment(
    'TERMS_URL',
    defaultValue: 'https://eqbhlyewscsafabnlarc.supabase.co/functions/v1/legal/terms',
  );
  static const privacy = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://eqbhlyewscsafabnlarc.supabase.co/functions/v1/legal/privacy',
  );
}
