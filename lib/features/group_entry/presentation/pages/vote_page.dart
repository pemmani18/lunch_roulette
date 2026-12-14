import 'dart:async';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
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
  var _isSubmitting = false;
  String? _errorMessage;
  Timer? _deadlineTimer;

  @override
  void initState() {
    super.initState();
    _selectedRestaurant = widget.group.myVote?.restaurantName;
    if (!widget.group.isClosed) {
      _deadlineTimer = Timer(
        widget.group.deadline.difference(DateTime.now()),
        () {
          if (mounted) setState(() {});
        },
      );
    }
  }

  @override
  void dispose() {
    _deadlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isClosed = widget.group.isClosed;
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: isClosed ? 'POLL CLOSED' : 'YOUR LUNCH VOTE',
            title: isClosed ? 'The table is set.' : 'Pick the place.',
            subtitle: widget.group.myVote == null
                ? 'Hey ${widget.memberName}, choose the restaurant you’d be happy to eat at.'
                : 'You can change your choice until voting closes.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 12),
          Text(
            '${widget.group.name.toUpperCase()} · ${widget.group.restaurants.length} OPTIONS',
            style: const TextStyle(
              color: AppPalette.cyan,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Voting closes ${MaterialLocalizations.of(context).formatFullDate(widget.group.deadline)} at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(widget.group.deadline))}',
            style: const TextStyle(color: AppPalette.textSoft),
          ),
          const SizedBox(height: 18),
          ...widget.group.restaurants.indexed.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _restaurantOption(entry.$1, entry.$2),
            ),
          ),
          if (isClosed) ...[
            const SizedBox(height: 12),
            const Text(
              'This poll is closed. The final results are ready to view.',
              style: TextStyle(color: AppPalette.text),
            ),
            const SizedBox(height: 12),
            _resultsButton(),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('vote-submit'),
                onPressed: _isSubmitting || _selectedRestaurant == null
                    ? null
                    : _submitVote,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _isSubmitting
                      ? 'Saving…'
                      : widget.group.myVote == null
                      ? 'Lock in my vote'
                      : 'Update my vote',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.blue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                ),
              ),
            ),
          ],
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
    final imageUrl = widget.store.restaurantImageUrl(restaurant.imagePath);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isSelected ? AppPalette.surfaceRaised : AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        border: Border.all(
          color: isSelected ? AppPalette.cyan : AppPalette.border,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('restaurant-choice-$index'),
          borderRadius: BorderRadius.circular(18),
          onTap: widget.group.isClosed
              ? null
              : () => setState(() {
                  _selectedRestaurant = restaurant.name;
                  _errorMessage = null;
                }),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl != null)
                Image.network(
                  imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _imagePlaceholder(),
                )
              else
                _imagePlaceholder(),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            restaurant.name,
                            style: const TextStyle(
                              color: AppPalette.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            restaurant.description,
                            style: const TextStyle(
                              color: AppPalette.textSoft,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: AppPalette.cyan,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 100,
      width: double.infinity,
      color: AppPalette.surfaceRaised,
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_rounded,
        size: 40,
        color: AppPalette.food,
      ),
    );
  }

  Widget _resultsButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: const ValueKey('closed-poll-results'),
        onPressed: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ResultsPage(
              store: widget.store,
              group: widget.group,
              memberName: widget.memberName,
            ),
          ),
        ),
        icon: const Icon(Icons.poll_rounded),
        label: const Text('See poll results'),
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
