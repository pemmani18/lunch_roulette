import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:material_ui/material_ui.dart';

class MyApp extends StatelessWidget {
  MyApp({MockGroupStore? store, super.key}) : store = store ?? MockGroupStore();

  final MockGroupStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lunch Roulette',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315EC4)),
      ),
      home: UserRoutePage(store: store),
    );
  }
}
