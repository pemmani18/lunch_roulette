import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/group_ready_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/food_photo_picker.dart';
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
  DateTime _deadline = DateTime.now().add(const Duration(hours: 1));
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
            subtitle: 'Give each place a name and a quick reason to choose it.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 28),
          _textField(
            key: const ValueKey('group-name-field'),
            controller: _groupNameController,
            label: 'Group name',
            hint: 'e.g. Friday lunch crew',
            icon: Icons.groups_rounded,
            maxLength: 80,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'RESTAURANTS',
                  style: TextStyle(
                    color: AppPalette.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Text(
                '${_restaurantDrafts.length} options',
                style: const TextStyle(color: AppPalette.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: Column(
              children: List.generate(
                _restaurantDrafts.length,
                (index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _restaurantEditor(index, _restaurantDrafts[index]),
                ),
              ),
            ),
          ),
          TextButton.icon(
            key: const ValueKey('add-restaurant'),
            onPressed: _restaurantDrafts.length >= 20 ? null : _addRestaurant,
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: const Text('Add another restaurant'),
            style: TextButton.styleFrom(
              foregroundColor: AppPalette.cyan,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          _deadlineCard(),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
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
              label: Text(
                _isSubmitting ? 'Preparing poll…' : 'Create group & invite',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.blue,
                foregroundColor: Colors.white,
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
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'OPTION ${index + 1}',
                  style: const TextStyle(
                    color: AppPalette.cyan,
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
                  color: AppPalette.muted,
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
            maxLength: 80,
          ),
          const SizedBox(height: 12),
          _textField(
            key: ValueKey('restaurant-description-$index'),
            controller: draft.description,
            label: 'Why choose this place?',
            hint: 'Fresh noodles, quick service, and cozy booths',
            icon: Icons.short_text_rounded,
            maxLines: 2,
            maxLength: 240,
          ),
          const SizedBox(height: 10),
          FoodPhotoPicker(
            key: ValueKey('restaurant-image-$index'),
            enabled: !_isSubmitting,
            photoName: draft.image?.name,
            preview: draft.image == null
                ? null
                : FutureBuilder<Uint8List>(
                    future: draft.image!.readAsBytes(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Icon(
                          Icons.broken_image_outlined,
                          color: AppPalette.muted,
                        );
                      }
                      if (snapshot.data == null) {
                        return const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      return Image.memory(
                        snapshot.data!,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
            onPick: () => _pickImage(draft),
            onRemove: draft.image == null
                ? null
                : () => setState(() => draft.image = null),
          ),
        ],
      ),
    );
  }

  Widget _deadlineCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radius),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: AppPalette.cyan),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VOTING DEADLINE',
                  style: TextStyle(
                    color: AppPalette.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  MaterialLocalizations.of(context).formatFullDate(_deadline),
                  style: const TextStyle(color: AppPalette.text),
                ),
                Text(
                  MaterialLocalizations.of(context)
                      .formatTimeOfDay(TimeOfDay.fromDateTime(_deadline)),
                  style: const TextStyle(color: AppPalette.textSoft),
                ),
              ],
            ),
          ),
          TextButton(
            key: const ValueKey('edit-deadline'),
            onPressed: _isSubmitting ? null : _selectDeadline,
            child: const Text('Change'),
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
    int? maxLength,
  }) {
    return TextField(
      key: key,
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) {
        if (_errorMessage != null) setState(() => _errorMessage = null);
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppPalette.navy,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppPalette.border),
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

  Future<void> _pickImage(_RestaurantDraft draft) async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 86,
      );
      if (image != null && mounted) setState(() => draft.image = image);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open images: $error');
      }
    }
  }

  Future<void> _selectDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );
    if (time == null || !mounted) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!selected.isAfter(DateTime.now())) {
      setState(() => _errorMessage = 'Choose a deadline in the future.');
      return;
    }
    setState(() {
      _deadline = selected;
      _errorMessage = null;
    });
  }

  Future<void> _createGroup() async {
    final groupName = _groupNameController.text.trim();
    final restaurantNames = <String>{};

    if (groupName.isEmpty) {
      setState(() => _errorMessage = 'Give your lunch group a name.');
      return;
    }
    if (!_deadline.isAfter(DateTime.now())) {
      setState(() => _errorMessage = 'Choose a deadline in the future.');
      return;
    }

    for (final draft in _restaurantDrafts) {
      final name = draft.name.text.trim();
      final description = draft.description.text.trim();
      if (name.isEmpty || description.isEmpty) {
        setState(
          () => _errorMessage =
              'Each restaurant needs a name and a short description.',
        );
        return;
      }
      if (!restaurantNames.add(name.toLowerCase())) {
        setState(() => _errorMessage = 'Restaurant names must be different.');
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final uploadedPaths = <String>[];
    try {
      final restaurants = <RestaurantOption>[];
      for (final draft in _restaurantDrafts) {
        String? imagePath;
        if (draft.image != null) {
          final extension = draft.image!.name.split('.').last.toLowerCase();
          final contentType = switch (extension) {
            'jpg' || 'jpeg' => 'image/jpeg',
            'png' => 'image/png',
            'webp' => 'image/webp',
            _ => throw const FormatException(
              'Choose a JPG, PNG, or WebP restaurant image.',
            ),
          };
          final bytes = await draft.image!.readAsBytes();
          if (bytes.length > 5 * 1024 * 1024) {
            throw const FormatException(
              'Restaurant images must be 5 MB or smaller.',
            );
          }
          imagePath = await widget.store.uploadRestaurantImage(
            fileName: draft.image!.name,
            bytes: bytes,
            contentType: contentType,
          );
          uploadedPaths.add(imagePath);
        }
        restaurants.add(
          RestaurantOption(
            name: draft.name.text.trim(),
            description: draft.description.text.trim(),
            imagePath: imagePath,
          ),
        );
      }

      final group = await widget.store.createGroup(
        name: groupName,
        restaurants: restaurants,
        deadline: _deadline,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupReadyPage(store: widget.store, group: group),
        ),
      );
    } on Exception catch (error) {
      String? cleanupError;
      for (final imagePath in uploadedPaths) {
        try {
          await widget.store.deleteRestaurantImage(imagePath);
        } on Exception catch (deleteError) {
          cleanupError = deleteError.toString();
        }
      }
      if (mounted) {
        setState(
          () => _errorMessage = cleanupError == null
              ? 'Could not create group: $error'
              : 'Could not create group: $error. Temporary image cleanup also failed: $cleanupError',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _RestaurantDraft {
  final name = TextEditingController();
  final description = TextEditingController();
  XFile? image;

  void dispose() {
    name.dispose();
    description.dispose();
  }
}
