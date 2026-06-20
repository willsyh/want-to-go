import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';

class AddDestinationPage extends StatefulWidget {
  const AddDestinationPage({super.key});

  @override
  State<AddDestinationPage> createState() => _AddDestinationPageState();
}

class _AddDestinationPageState extends State<AddDestinationPage> {
  final _formKey = GlobalKey<FormState>();

  final _placeNameController = TextEditingController();
  final _memoController = TextEditingController();
  final _budgetController = TextEditingController();
  
  DateTime? _visitDate;
  bool _isLoadingGender = true;
  bool _isMale = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadUserGender();
  }

  @override
  void dispose() {
    _placeNameController.dispose();
    _memoController.dispose();
    _budgetController.dispose();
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
      // Default to hiding budget on error to be safe
      if (mounted) {
        setState(() => _isLoadingGender = false);
      }
    }
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate ?? now,
      firstDate: now, // cannot plan past visits
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null && mounted) {
      setState(() => _visitDate = picked);
    }
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_visitDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a visit date')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      double? budget;
      if (_isMale && _budgetController.text.trim().isNotEmpty) {
        budget = double.tryParse(_budgetController.text.trim());
      }

      await DestinationService.createDestination(
        placeName: _placeNameController.text.trim(),
        visitDate: _visitDate!,
        memo: _memoController.text.trim().isEmpty ? null : _memoController.text.trim(),
        budget: budget,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Destination added successfully!'),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
        Navigator.pop(context); // Return to HomePage
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to save destination. Please check your connection.'),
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
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Place Name ───────────────────────────────────────────
                      TextFormField(
                        controller: _placeNameController,
                        style: textTheme.titleMedium,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Place Name',
                          hintText: 'e.g. Bali, Japan, Eiffel Tower',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Place name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // ── Visit Date ───────────────────────────────────────────
                      InkWell(
                        onTap: _selectDate,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Visit Date',
                            prefixIcon: const Icon(Icons.calendar_today_rounded),
                            errorText: _visitDate == null ? null : null, // Handled manually on save
                          ),
                          child: Text(
                            _visitDate == null
                                ? 'Select Date'
                                : DateFormat('MMM d, yyyy').format(_visitDate!),
                            style: textTheme.titleMedium?.copyWith(
                              color: _visitDate == null
                                  ? Theme.of(context).hintColor
                                  : Theme.of(context).textTheme.titleMedium?.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Memo ─────────────────────────────────────────────────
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

                      // ── Budget (Male Only) ───────────────────────────────────
                      if (_isMale) ...[
                        TextFormField(
                          controller: _budgetController,
                          style: textTheme.titleMedium,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Budget (Optional)',
                            hintText: '0.00',
                            prefixIcon: Icon(Icons.attach_money_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      const SizedBox(height: 32),

                      // ── Save Button ──────────────────────────────────────────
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
