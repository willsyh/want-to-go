import 'dart:async';

import 'package:flutter/material.dart';

import '../services/location_service.dart';
import '../theme/app_theme.dart';

class PlaceSearchField extends StatefulWidget {
  const PlaceSearchField({
    super.key,
    required this.onPlaceSelected,
    this.initialText,
  });

  final ValueChanged<PlaceDetails> onPlaceSelected;
  final String? initialText;

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialText ?? '';
  }

  @override
  void didUpdateWidget(covariant PlaceSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialText != oldWidget.initialText &&
        widget.initialText != _controller.text) {
      _controller.text = widget.initialText ?? '';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    setState(() {
      _errorMessage = null;
      if (value.trim().isEmpty) _suggestions = [];
    });

    if (value.trim().isEmpty) return;

    _debounce = Timer(const Duration(milliseconds: 450), () {
      _search(value);
    });
  }

  Future<void> _search(String value) async {
    setState(() => _isLoading = true);

    try {
      final suggestions = await LocationService.search(value);
      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _errorMessage = suggestions.isEmpty ? 'No places found' : null;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _errorMessage = error.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (mounted) {
        _controller.text = suggestion.placeName;
        setState(() {
          _suggestions = [];
          _isLoading = false;
        });
        widget.onPlaceSelected(suggestion);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Search Destination',
            hintText: 'Search for a place',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  )
                : null,
          ),
          onChanged: _onChanged,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _errorMessage!,
            style: textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (final suggestion in _suggestions)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: const Icon(
                        Icons.place_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        suggestion.displayName,
                        style: textTheme.bodyMedium,
                      ),
                      subtitle: suggestion.category == null ||
                              suggestion.category!.isEmpty
                          ? null
                          : Text(suggestion.category!),
                      onTap: () => _selectSuggestion(suggestion),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
