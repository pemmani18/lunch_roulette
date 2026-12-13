import 'package:lunch_roulette/features/auth/presentation/pages/auth_gate.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MyApp extends StatelessWidget {
  const MyApp({this.store, this.client, super.key});

  final GroupRepository? store;
  final SupabaseClient? client;

  @override
  Widget build(BuildContext context) {
    final repository = store;
    return MaterialApp(
      title: 'Lunch Roulette',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315EC4)),
      ),
      home: repository == null
          ? SupabaseAuthGate(client: client ?? Supabase.instance.client)
          : UserRoutePage(store: repository),
    );
  }
}
