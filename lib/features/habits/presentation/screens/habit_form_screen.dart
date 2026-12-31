import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/habit_frequency.dart';
import '../../domain/models/habit_input.dart';
import '../providers/habit_controller.dart';
import '../providers/habit_providers.dart';
import '../widgets/habit_presets.dart';

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.habitId});

  final int? habitId;

  bool get isEditing => habitId != null;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late HabitFrequency _frequency;
  late int _color;
  late String _iconKey;
  bool _initialized = false;
  bool _loadingExisting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _frequency = HabitFrequency.daily;
    _color = HabitPresets.defaultColor;
    _iconKey = HabitPresets.defaultIconKey;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (widget.isEditing) _loadHabit();
    }
  }

  Future<void> _loadHabit() async {
    setState(() => _loadingExisting = true);
    try {
      final habit = await ref
          .read(habitRepositoryProvider)
          .getHabitById(widget.habitId!);
      if (!mounted) return;
      if (habit == null) {
        setState(() {
          _loadError = 'This habit no longer exists.';
          _loadingExisting = false;
        });
        return;
      }
      setState(() {
        _titleController.text = habit.title;
        _descriptionController.text = habit.description ?? '';
        _frequency = habit.frequency;
        _color = habit.color;
        _iconKey = habit.iconKey;
        _loadingExisting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Unable to load this habit. Please try again.';
        _loadingExisting = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final input = HabitInput(
      title: _titleController.text,
      description: _descriptionController.text,
      frequency: _frequency,
      color: _color,
      iconKey: _iconKey,
    );

    final controller = ref.read(habitControllerProvider.notifier);
    if (widget.isEditing) {
      final success = await controller.updateHabit(widget.habitId!, input);
      if (!mounted || !success) return;
      Navigator.of(context).pop('Habit updated.');
      return;
    }

    final createdId = await controller.createHabit(input);
    if (!mounted || createdId == null) return;
    Navigator.of(context).pop('Habit added.');
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(habitControllerProvider.notifier);
    final controllerState = ref.watch(habitControllerProvider);
    final isSaving = controllerState.isSaving;
    final title = widget.isEditing ? 'Edit Habit' : 'Add Habit';
    final actionLabel = widget.isEditing ? 'Save Changes' : 'Save Habit';

    ref.listen(habitControllerProvider, (previous, next) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        controller.clearError();
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: _loadingExisting
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? _ErrorState(message: _loadError!)
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _titleController,
                            enabled: !isSaving,
                            maxLength: HabitInput.maxTitleLength,
                            decoration: const InputDecoration(
                              labelText: 'Habit title',
                              border: OutlineInputBorder(),
                              hintText: 'e.g. Read for 20 minutes',
                            ),
                            textInputAction: TextInputAction.next,
                            validator: (_) => HabitInput(
                              title: _titleController.text,
                              description: _descriptionController.text,
                              frequency: _frequency,
                              color: _color,
                              iconKey: _iconKey,
                            ).validateTitle(),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _descriptionController,
                            enabled: !isSaving,
                            maxLength: HabitInput.maxDescriptionLength,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Description (optional)',
                              border: OutlineInputBorder(),
                              hintText: 'Add a short note about this habit',
                            ),
                            validator: (_) => HabitInput(
                              title: _titleController.text,
                              description: _descriptionController.text,
                              frequency: _frequency,
                              color: _color,
                              iconKey: _iconKey,
                            ).validateDescription(),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Frequency',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<HabitFrequency>(
                            segments: const [
                              ButtonSegment(
                                value: HabitFrequency.daily,
                                label: Text('Daily'),
                                icon: Icon(Icons.today_outlined),
                              ),
                              ButtonSegment(
                                value: HabitFrequency.weekly,
                                label: Text('Weekly'),
                                icon: Icon(Icons.calendar_view_week_outlined),
                              ),
                            ],
                            selected: {_frequency},
                            onSelectionChanged: (selection) {
                              setState(() => _frequency = selection.first);
                            },
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Color',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            children: [
                              for (final preset in HabitPresets.colors)
                                _ColorOption(
                                  color: Color(preset.value),
                                  selected: _color == preset.value,
                                  enabled: !isSaving,
                                  label: preset.label,
                                  onTap: () =>
                                      setState(() => _color = preset.value),
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Icon',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final preset in HabitPresets.icons)
                                _IconOption(
                                  icon: preset.icon,
                                  label: preset.label,
                                  selected: _iconKey == preset.key,
                                  enabled: !isSaving,
                                  color: Color(_color),
                                  onTap: () =>
                                      setState(() => _iconKey = preset.key),
                                ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          FilledButton(
                            onPressed: isSaving ? null : _save,
                            child: isSaving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(actionLabel),
                          ),
                          TextButton(
                            onPressed: isSaving ? null : () => context.pop(),
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.selected,
    required this.enabled,
    required this.label,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final bool enabled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: '$label color${selected ? ', selected' : ''}',
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 2,
            ),
          ),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        ),
      ),
    );
  }
}

class _IconOption extends StatelessWidget {
  const _IconOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      label: '$label icon${selected ? ', selected' : ''}',
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : null,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? color : theme.colorScheme.onSurface),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.pop(),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
