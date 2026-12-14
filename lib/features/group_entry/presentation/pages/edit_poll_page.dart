import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/food_photo_picker.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class EditPollPage extends StatefulWidget {
  const EditPollPage({required this.store, required this.group, super.key});

  final GroupRepository store;
  final LunchGroup group;

  @override
  State<EditPollPage> createState() => _EditPollPageState();
}

class _EditPollPageState extends State<EditPollPage> {
  late final TextEditingController _nameController;
  late final List<_RestaurantDraft> _restaurants;
  late DateTime _deadline;
  String? _errorMessage;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _restaurants = widget.group.restaurants
        .map(_RestaurantDraft.fromOption)
        .toList();
    _deadline = widget.group.isClosed
        ? DateTime.now().add(const Duration(hours: 1))
        : widget.group.deadline;
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final restaurant in _restaurants) {
      restaurant.dispose();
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
            eyebrow: 'POLL CREATOR',
            title: 'Edit the poll.',
            subtitle: widget.group.isClosed
                ? 'Saving reopens voting with a new deadline. Participants will be notified and can vote again.'
                : 'Changes notify everyone who has participated. Votes for removed options will need to be cast again.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 24),
          _textField(
            key: const ValueKey('edit-poll-name'),
            controller: _nameController,
            label: 'Poll name',
            maxLength: 80,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'RESTAURANT OPTIONS',
                  style: TextStyle(
                    color: AppPalette.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              Text(
                '${_restaurants.length} options',
                style: const TextStyle(color: AppPalette.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: Column(
              children: List.generate(
                _restaurants.length,
                (index) => _restaurantEditor(index, _restaurants[index]),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('edit-poll-add-option'),
              onPressed: _restaurants.length == 20
                  ? null
                  : () => setState(() => _restaurants.add(_RestaurantDraft())),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Add option'),
              style: TextButton.styleFrom(foregroundColor: AppPalette.cyan),
            ),
          ),
          const SizedBox(height: 8),
          _deadlineCard(),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              key: const ValueKey('edit-poll-error'),
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('save-poll-changes'),
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Saving changes…' : 'Save poll changes'),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _restaurantEditor(int index, _RestaurantDraft draft) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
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
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (_restaurants.length > 2)
                IconButton(
                  key: ValueKey('edit-poll-remove-option-$index'),
                  tooltip: 'Remove option',
                  onPressed: () => setState(() {
                    _restaurants.remove(draft);
                    draft.dispose();
                  }),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _textField(
            key: ValueKey('edit-poll-option-name-$index'),
            controller: draft.name,
            label: 'Restaurant name',
            maxLength: 80,
          ),
          const SizedBox(height: 10),
          _textField(
            key: ValueKey('edit-poll-option-description-$index'),
            controller: draft.description,
            label: 'Description',
            maxLength: 240,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          FoodPhotoPicker(
            key: ValueKey('edit-poll-option-image-$index'),
            enabled: !_isSaving,
            photoName:
                draft.image?.name ??
                (draft.imagePath != null && !draft.removeImage
                    ? 'Current food photo'
                    : null),
            preview: draft.image != null
                ? FutureBuilder<Uint8List>(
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
                  )
                : draft.imagePath != null && !draft.removeImage
                ? _storedImageThumbnail(draft.imagePath!)
                : null,
            onPick: () => _pickImage(draft),
            onRemove:
                draft.image == null &&
                    (draft.imagePath == null || draft.removeImage)
                ? null
                : () => setState(() {
                    draft.image = null;
                    draft.removeImage = true;
                  }),
          ),
        ],
      ),
    );
  }

  Widget _storedImageThumbnail(String imagePath) {
    final imageUrl = widget.store.restaurantImageUrl(imagePath);
    if (imageUrl == null) {
      return const Icon(Icons.broken_image_outlined, color: AppPalette.muted);
    }
    return Image.network(
      imageUrl,
      width: 58,
      height: 58,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.broken_image_outlined, color: AppPalette.muted),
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
                  '${MaterialLocalizations.of(context).formatFullDate(_deadline)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_deadline))}',
                  style: const TextStyle(color: AppPalette.text),
                ),
              ],
            ),
          ),
          TextButton(
            key: const ValueKey('edit-poll-deadline'),
            onPressed: _isSaving ? null : _selectDeadline,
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
    int maxLines = 1,
    int? maxLength,
  }) {
    return TextField(
      key: key,
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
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

  Future<void> _pickImage(_RestaurantDraft draft) async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 86,
      );
      if (image != null && mounted) {
        setState(() {
          draft.image = image;
          draft.removeImage = false;
        });
      }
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

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Give your poll a name.');
      return;
    }
    if (!_deadline.isAfter(DateTime.now())) {
      setState(() => _errorMessage = 'Choose a deadline in the future.');
      return;
    }
    final names = <String>{};
    for (final restaurant in _restaurants) {
      if (restaurant.name.text.trim().isEmpty ||
          restaurant.description.text.trim().isEmpty) {
        setState(
          () => _errorMessage =
              'Each restaurant needs a name and a short description.',
        );
        return;
      }
      if (!names.add(restaurant.name.text.trim().toLowerCase())) {
        setState(() => _errorMessage = 'Restaurant names must be different.');
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final uploadedPaths = <String>[];
    try {
      final options = <RestaurantOption>[];
      for (final restaurant in _restaurants) {
        var imagePath = restaurant.removeImage ? null : restaurant.imagePath;
        if (restaurant.image != null) {
          final extension = restaurant.image!.name
              .split('.')
              .last
              .toLowerCase();
          final contentType = switch (extension) {
            'jpg' || 'jpeg' => 'image/jpeg',
            'png' => 'image/png',
            'webp' => 'image/webp',
            _ => throw const FormatException(
              'Choose a JPG, PNG, or WebP restaurant image.',
            ),
          };
          final bytes = await restaurant.image!.readAsBytes();
          if (bytes.length > 5 * 1024 * 1024) {
            throw const FormatException(
              'Restaurant images must be 5 MB or smaller.',
            );
          }
          imagePath = await widget.store.uploadRestaurantImage(
            fileName: restaurant.image!.name,
            bytes: bytes,
            contentType: contentType,
          );
          uploadedPaths.add(imagePath);
        }
        options.add(
          RestaurantOption(
            id: restaurant.id,
            name: restaurant.name.text.trim(),
            description: restaurant.description.text.trim(),
            imagePath: imagePath,
          ),
        );
      }

      final updated = await widget.store.updatePoll(
        inviteCode: widget.group.inviteCode,
        name: name,
        restaurants: options,
        deadline: _deadline,
      );
      if (!mounted) return;
      final removedImages = widget.group.restaurants
          .map((restaurant) => restaurant.imagePath)
          .whereType<String>()
          .where((path) => !options.any((option) => option.imagePath == path))
          .toSet();
      String? cleanupError;
      for (final path in removedImages) {
        try {
          await widget.store.deleteRestaurantImage(path);
        } on Exception catch (error) {
          cleanupError = error.toString();
        }
      }
      if (!mounted) return;
      if (cleanupError != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Poll updated, but an unused image could not be removed: $cleanupError',
            ),
          ),
        );
      }
      Navigator.of(context).pop(updated);
    } on Exception catch (error) {
      String? cleanupError;
      for (final path in uploadedPaths) {
        try {
          await widget.store.deleteRestaurantImage(path);
        } on Exception catch (deleteError) {
          cleanupError = deleteError.toString();
        }
      }
      if (mounted) {
        setState(
          () => _errorMessage = cleanupError == null
              ? 'Could not update poll: $error'
              : 'Could not update poll: $error. Temporary image cleanup also failed: $cleanupError',
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _RestaurantDraft {
  _RestaurantDraft({this.id, this.imagePath});

  factory _RestaurantDraft.fromOption(RestaurantOption option) =>
      _RestaurantDraft(id: option.id, imagePath: option.imagePath)
        ..name.text = option.name
        ..description.text = option.description;

  final String? id;
  final name = TextEditingController();
  final description = TextEditingController();
  String? imagePath;
  XFile? image;
  bool removeImage = false;

  void dispose() {
    name.dispose();
    description.dispose();
  }
}
