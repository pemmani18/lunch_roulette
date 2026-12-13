import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/config/supabase_config.dart';

void main() {
  test('has the public Supabase configuration for hosted builds', () {
    expect(SupabaseConfig.isConfigured, isTrue);
    expect(SupabaseConfig.url, startsWith('https://'));
    expect(SupabaseConfig.publishableKey, startsWith('sb_publishable_'));
  });
}
