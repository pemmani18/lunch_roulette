import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class VotePage extends StatefulWidget {
  const VotePage({
    required this.store,
    required this.group,
    required this.memberName,
    super.key,
  });

  final GroupRepository store;
  final LunchGroup group;
  final String memberName;

  @override
  State<VotePage> createState() => _VotePageState();
}

class _VotePageState extends State<VotePage> {
  String? _selectedRestaurant;
  String? _selectedDish;
  var _choosingDish = false;
  var _isSubmitting = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final restaurant = _choosingDish
        ? widget.group.restaurants.firstWhere(
            (item) => item.name == _selectedRestaurant,
          )
        : null;

    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: _choosingDish
                ? 'ROUND 02 · THE ORDER'
                : 'ROUND 01 · THE PLACE',
            title: _choosingDish ? 'What are you craving?' : 'Pick the place.',
            subtitle: _choosingDish
                ? 'Choose a dish from ${restaurant!.name}.'
                : 'Hey ${widget.memberName}, choose the restaurant you’d be happy to eat at.',
            onBack: () {
              if (_choosingDish) {
                setState(() {
                  _choosingDish = false;
                  _selectedDish = null;
                });
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
          const SizedBox(height: 12),
          Text(
            _choosingDish
                ? 'DISHES AT ${restaurant!.name.toUpperCase()}'
                : '${widget.group.name.toUpperCase()} · ${widget.group.restaurants.length} OPTIONS',
            style: const TextStyle(
              color: Color(0xFFB8D5FF),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 18),
          if (!_choosingDish)
            ...widget.group.restaurants.indexed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _restaurantOption(entry.$1, entry.$2),
              ),
            )
          else
            ...restaurant!.dishes.indexed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _dishOption(entry.$1, entry.$2),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: ValueKey(_choosingDish ? 'vote-submit' : 'vote-continue'),
              onPressed: _isSubmitting
                  ? null
                  : _choosingDish
                  ? _selectedDish == null
                        ? null
                        : _submitVote
                  : _selectedRestaurant == null
                  ? null
                  : () => setState(() => _choosingDish = true),
              icon: Icon(
                _choosingDish
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
              ),
              label: Text(_choosingDish ? 'Lock in my vote' : 'Choose a dish'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8D5FF),
                foregroundColor: const Color(0xFF10275D),
                disabledBackgroundColor: const Color(0xFFB8D5FF)
                    .withValues(alpha: 0.4),
                disabledForegroundColor: const Color(0xFF10275D)
                    .withValues(alpha: 0.7),
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              key: const ValueKey('vote-error'),
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _restaurantOption(int index, RestaurantOption restaurant) {
    final isSelected = _selectedRestaurant == restaurant.name;

    return Material(
      color: isSelected ? const Color(0xFFEAF1FF) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: ValueKey('restaurant-choice-$index'),
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          setState(() {
            _selectedRestaurant = restaurant.name;
            _selectedDish = null;
          });
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF8CADF2)
                  : const Color(0xFFE1E7F1),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      restaurant.name,
                      style: const TextStyle(
                        color: Color(0xFF172A50),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: const Color(0xFF315EC4),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: restaurant.dishes
                    .map((dish) => _dishLabel(dish))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dishOption(int index, String dish) {
    final isSelected = _selectedDish == dish;
    return Material(
      color: isSelected ? const Color(0xFFEAF1FF) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('dish-choice-$index'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _selectedDish = dish),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF8CADF2)
                  : const Color(0xFFE1E7F1),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  dish,
                  style: const TextStyle(
                    color: Color(0xFF172A50),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: const Color(0xFF315EC4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dishLabel(String dish) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        dish,
        style: const TextStyle(color: Color(0xFF35517D), fontSize: 12),
      ),
    );
  }

  Future<void> _submitVote() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final updatedGroup = await widget.store.recordVote(
        inviteCode: widget.group.inviteCode,
        memberName: widget.memberName,
        restaurantName: _selectedRestaurant!,
        dishName: _selectedDish!,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultsPage(
            store: widget.store,
            group: updatedGroup,
            memberName: widget.memberName,
          ),
        ),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not save your vote: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
