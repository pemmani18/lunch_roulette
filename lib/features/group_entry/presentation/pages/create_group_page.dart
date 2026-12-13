import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/group_ready_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({required this.store, super.key});

  final GroupRepository store;

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _groupNameController = TextEditingController();
  final List<_RestaurantDraft> _restaurantDrafts = [
    _RestaurantDraft(),
    _RestaurantDraft(),
  ];
  String? _errorMessage;
  var _isSubmitting = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    for (final draft in _restaurantDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'ADMIN · SETUP',
            title: 'Build your lunch shortlist.',
            subtitle: 'Add a couple of places and the dishes your crew can choose from.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 28),
          _textField(
            key: const ValueKey('group-name-field'),
            controller: _groupNameController,
            label: 'Group name',
            hint: 'e.g. Friday lunch crew',
            icon: Icons.groups_rounded,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'RESTAURANTS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Text(
                '${_restaurantDrafts.length} options',
                style: const TextStyle(color: Color(0xFFD8E5FF)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(
            _restaurantDrafts.length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _restaurantEditor(index, _restaurantDrafts[index]),
            ),
          ),
          TextButton.icon(
            key: const ValueKey('add-restaurant'),
            onPressed: _addRestaurant,
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: const Text('Add another restaurant'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              key: const ValueKey('form-error'),
              style: const TextStyle(
                color: Color(0xFFFFC7C7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('create-group-submit'),
              onPressed: _isSubmitting ? null : _createGroup,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Create group & invite'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8D5FF),
                foregroundColor: const Color(0xFF10275D),
                minimumSize: const Size.fromHeight(56),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _restaurantEditor(int index, _RestaurantDraft draft) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'OPTION ${index + 1}',
                  style: const TextStyle(
                    color: Color(0xFF45608E),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              if (_restaurantDrafts.length > 2)
                IconButton(
                  key: ValueKey('remove-restaurant-$index'),
                  tooltip: 'Remove restaurant',
                  onPressed: () => _removeRestaurant(draft),
                  icon: const Icon(Icons.close_rounded),
                  color: const Color(0xFF52617A),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 8),
          _textField(
            key: ValueKey('restaurant-name-$index'),
            controller: draft.name,
            label: 'Restaurant name',
            hint: 'e.g. Nori House',
            icon: Icons.storefront_rounded,
          ),
          const SizedBox(height: 12),
          _textField(
            key: ValueKey('restaurant-dishes-$index'),
            controller: draft.dishes,
            label: 'Dishes (separate with commas)',
            hint: 'Crispy tofu bowl, Miso ramen',
            icon: Icons.ramen_dining_rounded,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      key: key,
      controller: controller,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) {
        if (_errorMessage != null) {
          setState(() => _errorMessage = null);
        }
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD9E2F2)),
        ),
      ),
    );
  }

  void _addRestaurant() {
    setState(() {
      _restaurantDrafts.add(_RestaurantDraft());
      _errorMessage = null;
    });
  }

  void _removeRestaurant(_RestaurantDraft draft) {
    setState(() {
      _restaurantDrafts.remove(draft);
      draft.dispose();
      _errorMessage = null;
    });
  }

  Future<void> _createGroup() async {
    final groupName = _groupNameController.text.trim();
    final restaurants = <RestaurantOption>[];
    final restaurantNames = <String>{};

    if (groupName.isEmpty) {
      setState(() => _errorMessage = 'Give your lunch group a name.');
      return;
    }

    for (final draft in _restaurantDrafts) {
      final name = draft.name.text.trim();
      final dishes = draft.dishes.text
          .split(',')
          .map((dish) => dish.trim())
          .where((dish) => dish.isNotEmpty)
          .toList();
      if (name.isEmpty || dishes.isEmpty) {
        setState(
          () => _errorMessage =
              'Each restaurant needs a name and at least one dish.',
        );
        return;
      }
      if (!restaurantNames.add(name.toLowerCase())) {
        setState(() => _errorMessage = 'Restaurant names must be different.');
        return;
      }
      restaurants.add(RestaurantOption(name: name, dishes: dishes));
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final group = await widget.store.createGroup(
        name: groupName,
        restaurants: restaurants,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupReadyPage(store: widget.store, group: group),
        ),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not create group: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _RestaurantDraft {
  final name = TextEditingController();
  final dishes = TextEditingController();

  void dispose() {
    name.dispose();
    dishes.dispose();
  }
}
