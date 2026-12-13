import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:lunch_roulette/app.dart';
import 'package:lunch_roulette/config/supabase_config.dart';
import 'package:lunch_roulette/firebase_options.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebase();

  if (!SupabaseConfig.isConfigured) {
    runApp(const _BackendConfigurationRequiredApp());
    return;
  }

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(const MyApp());
}

Future<void> _initializeFirebase() async {
  if (!kIsWeb &&
      !{
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform)) {
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (error) {
    debugPrint('Firebase startup initialization failed: $error');
  }
}

class _BackendConfigurationRequiredApp extends StatelessWidget {
  const _BackendConfigurationRequiredApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Supabase is not configured. Set SUPABASE_URL and '
              'SUPABASE_PUBLISHABLE_KEY with --dart-define. See README.md.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
