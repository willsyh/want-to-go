import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/place_search_field.dart';

class AddDestinationPage extends StatefulWidget {
  const AddDestinationPage({super.key, this.initialDate});

  /// Optional date to prefill (e.g. when opened from the calendar).
  /// Must be today or later; past dates are ignored.
  final DateTime? initialDate;

  @override
  State<AddDestinationPage> createState() => _AddDestinationPageState();
}

class _AddDestinationPageState extends State<AddDestinationPage> {
  static const _budgetOptions = <int>[
    50000,
    100000,
    250000,
    500000,
    1000000,
    2500000,
    5000000,
  ];
  static const _minimumBudget = 50000;

  final _formKey = GlobalKey<FormState>();

  final _placeNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _memoController = TextEditingController();
  final _budgetController = TextEditingController();
  final List<TextEditingController> _todoControllers = [
    TextEditingController(),
  ];

  DateTime? _visitDateTime;
  PlaceDetails? _selectedPlace;
  int? _selectedBudget;
  bool _isCustomBudgetSelected = false;
  bool _isLoadingGender = true;
  bool _isMale = false;
  bool _isSaving = false;

  /// Errors are only shown after the first save attempt, so typing in the
  /// place search doesn't flag the still-empty address field.
  bool _submitAttempted = false;

  @override
  void initState() {
    super.initState();
    _visitDateTime = _prefillVisitDateTime(widget.initialDate);
    _loadUserGender();
  }

  /// Today → next full hour (must be today; otherwise leave empty).
  /// Future date → 09:00 on that day. Past date → null.
  static DateTime? _prefillVisitDateTime(DateTime? date) {
    if (date == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day.isBefore(today)) return null;
    if (day == today) {
      final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
      return nextHour.day == now.day ? nextHour : null;
    }
    return DateTime(day.year, day.month, day.day, 9);
  }

  @override
  void dispose() {
    _placeNameController.dispose();
    _addressController.dispose();
    _memoController.dispose();
    _budgetController.dispose();
    for (final controller in _todoControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadUserGender() async {
    try {
      final profile = await AuthService.getUserProfile();
      if (mounted) {
        setState(() {
          final gender = (profile['gender'] as String?)?.toLowerCase();
          _isMale = gender == 'male';
          _isLoadingGender = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingGender = false);
      }
    }
  }

  Future<void> _selectDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _visitDateTime ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _visitDateTime == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(_visitDateTime!),
    );

    if (pickedTime != null && mounted) {
      setState(() {
        _visitDateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      });
    }
  }

  String _formatVisitDateTime() {
    final visitDateTime = _visitDateTime;
    if (visitDateTime == null) return 'Pick a date & time';

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final selectedDate = DateTime(
      visitDateTime.year,
      visitDateTime.month,
      visitDateTime.day,
    );
    final time = DateFormat('hh:mm a').format(visitDateTime);

    if (selectedDate == tomorrow) {
      return 'Tomorrow, $time';
    }

    return '${DateFormat('d MMMM yyyy').format(visitDateTime)}, $time';
  }

  String _formatRupiah(int value) {
    return 'Rp ${NumberFormat.decimalPattern('id_ID').format(value)}';
  }

  int? _parseBudget(String value) {
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }

  void _formatCustomBudget(String value) {
    final parsed = _parseBudget(value);
    final formatted = parsed == null
        ? ''
        : NumberFormat.decimalPattern('id_ID').format(parsed);

    if (formatted == _budgetController.text) return;

    _budgetController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  double? _selectedBudgetValue() {
    if (!_isMale) return null;
    if (_isCustomBudgetSelected) {
      final customBudget = _parseBudget(_budgetController.text);
      return customBudget?.toDouble();
    }
    return _selectedBudget?.toDouble();
  }

  void _addTodoItem() {
    setState(() {
      _todoControllers.add(TextEditingController());
    });
  }

  void _deleteTodoItem(int index) {
    setState(() {
      final controller = _todoControllers.removeAt(index);
      controller.dispose();
    });
  }

  List<String> _todoItems() {
    return _todoControllers
        .map((controller) => controller.text.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Future<void> _onSave() async {
    if (!_submitAttempted) setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    final selectedPlace = _selectedPlace;
    if (selectedPlace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a destination')),
      );
      return;
    }
    if (_visitDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a visit date and time')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final budget = _selectedBudgetValue();

      debugPrint('Place Name: ${_placeNameController.text.trim()}');
      debugPrint('Address: ${_addressController.text.trim()}');
      debugPrint('Visit DateTime: $_visitDateTime');
      debugPrint('Memo: ${_memoController.text.trim()}');
      debugPrint('Budget: $budget');
      debugPrint('Things To Do: ${_todoItems()}');

      final destinationId = await DestinationService.createDestination(
        placeName: selectedPlace.placeName,
        address: selectedPlace.address,
        placeId: selectedPlace.placeId,
        latitude: selectedPlace.latitude,
        longitude: selectedPlace.longitude,
        visitDateTime: _visitDateTime!,
        memo: _memoController.text.trim().isEmpty
            ? null
            : _memoController.text.trim(),
        budget: budget,
      );
      await DestinationService.createActivities(
        destinationId: destinationId,
        items: _todoItems(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Destination added successfully'),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
        debugPrint('Destination created, refreshing HomePage');
        Navigator.pop(context, true);
      }
    } on PostgrestException catch (e) {
      debugPrint(
        'Supabase error while saving destination: '
        'message=${e.message}, code=${e.code}, details=${e.details}, hint=${e.hint}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save destination: ${e.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Error while saving destination: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save destination: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Destination'),
      ),
      body: _isLoadingGender
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _submitAttempted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PlaceSearchField(
                        onPlaceSelected: (place) {
                          setState(() {
                            _selectedPlace = place;
                            _placeNameController.text = place.placeName;
                            _addressController.text = place.address;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _addressController,
                        style: textTheme.titleMedium,
                        readOnly: true,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          hintText: 'Select a destination first',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Address is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _selectDateTime,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Pick a date & time',
                            prefixIcon:
                                const Icon(Icons.calendar_today_rounded),
                          ),
                          child: Text(
                            _formatVisitDateTime(),
                            style: textTheme.titleMedium?.copyWith(
                              color: _visitDateTime == null
                                  ? Theme.of(context).hintColor
                                  : Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _memoController,
                        style: textTheme.titleMedium,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.newline,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Memo (Optional)',
                          hintText: 'Any notes for this trip?',
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Things To Do (Optional)',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (var index = 0;
                          index < _todoControllers.length;
                          index++) ...[
                        TextFormField(
                          controller: _todoControllers[index],
                          style: textTheme.titleMedium,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Item ${index + 1}',
                            hintText: 'e.g. Buy train ticket',
                            prefixIcon: const Icon(Icons.check_box_outlined),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              color: Theme.of(context).colorScheme.error,
                              tooltip: 'Delete item',
                              onPressed: () => _deleteTodoItem(index),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _addTodoItem,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('+ Add Item'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 0,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_isMale) ...[
                        Text(
                          'Estimated Budget (Optional)',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final value in _budgetOptions)
                              ChoiceChip(
                                label: Text(_formatRupiah(value)),
                                selected: !_isCustomBudgetSelected &&
                                    _selectedBudget == value,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: !_isCustomBudgetSelected &&
                                          _selectedBudget == value
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                                side: BorderSide(
                                  color: !_isCustomBudgetSelected &&
                                          _selectedBudget == value
                                      ? AppColors.primary
                                      : Theme.of(context).dividerColor,
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    _selectedBudget = selected ? value : null;
                                    _isCustomBudgetSelected = false;
                                    _budgetController.clear();
                                  });
                                },
                              ),
                            ChoiceChip(
                              label: const Text('Custom'),
                              selected: _isCustomBudgetSelected,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: _isCustomBudgetSelected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              side: BorderSide(
                                color: _isCustomBudgetSelected
                                    ? AppColors.primary
                                    : Theme.of(context).dividerColor,
                              ),
                              onSelected: (selected) {
                                setState(() {
                                  _isCustomBudgetSelected = selected;
                                  _selectedBudget = null;
                                  if (!selected) _budgetController.clear();
                                });
                              },
                            ),
                          ],
                        ),
                        if (_isCustomBudgetSelected) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _budgetController,
                            style: textTheme.titleMedium,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'Custom Budget',
                              hintText: '50.000',
                              prefixText: 'Rp ',
                            ),
                            onChanged: _formatCustomBudget,
                            validator: (value) {
                              if (!_isCustomBudgetSelected) return null;

                              final budget = _parseBudget(value ?? '');
                              if (budget == null || budget <= 0) {
                                return 'Please enter a valid budget amount';
                              }
                              if (budget < _minimumBudget) {
                                return 'Minimum budget is Rp 50.000';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                      ],
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _onSave,
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save Destination'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
