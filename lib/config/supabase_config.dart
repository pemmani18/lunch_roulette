class SupabaseConfig {
  const SupabaseConfig._();

  static const _projectUrl = 'https://kdxukzrvajdbscwtvciq.supabase.co';
  static const _publishableKey =
      'sb_publishable_-OXh55j0Ptn2mQH4Z4uTxg__SzWoWQi';

  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: _projectUrl,
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: _publishableKey,
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
