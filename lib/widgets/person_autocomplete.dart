import 'package:flutter/material.dart';
import '../services/contact_service.dart';
import '../services/database_service.dart';

/// A callback for when a person suggestion is selected
/// isFromContacts indicates whether the selected suggestion was from phone contacts
/// existingPersonId is non-null if an existing app person was selected
typedef OnPersonSelected = void Function(String name, String? phoneNumber, bool isFromContacts, String? existingPersonId);

/// Autocomplete widget for person name input
/// Shows suggestions from existing app persons and phone contacts
class PersonAutocomplete extends StatefulWidget {
  final TextEditingController controller;
  final DatabaseService databaseService;
  final ContactService contactService;
  final OnPersonSelected? onSelected;
  final String? Function(String?)? validator;

  const PersonAutocomplete({
    super.key,
    required this.controller,
    required this.databaseService,
    required this.contactService,
    this.onSelected,
    this.validator,
  });

  @override
  State<PersonAutocomplete> createState() => _PersonAutocompleteState();
}

class _PersonAutocompleteState extends State<PersonAutocomplete> {
  List<PersonSuggestion> _suggestions = [];
  bool _isLoading = false;
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final FocusNode _focusNode = FocusNode();
  bool _isSelecting = false; // Flag to prevent re-fetching after selection

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      // Delay removal to allow tap events to register
      Future.delayed(const Duration(milliseconds: 150), () {
        if (!_focusNode.hasFocus) {
          _removeOverlay();
        }
      });
    }
  }

  void _onTextChanged() {
    // Don't fetch if we just selected something
    if (_isSelecting) return;
    
    final text = widget.controller.text;
    if (text.isNotEmpty && _focusNode.hasFocus) {
      _fetchSuggestions(text);
    } else {
      _removeOverlay();
    }
  }

  Future<void> _fetchSuggestions(String query) async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final suggestions = await widget.contactService.getSuggestions(
        query,
        widget.databaseService,
      );

      if (mounted && _focusNode.hasFocus && !_isSelecting) {
        setState(() {
          _suggestions = suggestions;
          _isLoading = false;
        });

        if (suggestions.isNotEmpty) {
          _showOverlay();
        } else {
          _removeOverlay();
        }
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showOverlay() {
    _removeOverlay();

    final renderBox = context.findRenderObject() as RenderBox?;
    final width = renderBox?.size.width ?? 300;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        width: width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 60),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 250),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).dividerColor,
                ),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _suggestions.length,
                itemBuilder: (ctx, index) {
                  final suggestion = _suggestions[index];
                  return _buildSuggestionTile(suggestion);
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry?.dispose();
    _overlayEntry = null;
  }

  void _selectSuggestion(PersonSuggestion suggestion) {
    // Set flag to prevent re-fetching
    _isSelecting = true;
    
    // Remove overlay first
    _removeOverlay();
    
    // Update controller
    widget.controller.text = suggestion.name;
    widget.controller.selection = TextSelection.fromPosition(
      TextPosition(offset: suggestion.name.length),
    );
    
    // Clear suggestions
    setState(() {
      _suggestions = [];
    });
    
    // Unfocus the text field to dismiss keyboard
    _focusNode.unfocus();
    
    // Notify callback with isFromContacts flag and existingPersonId
    widget.onSelected?.call(suggestion.name, suggestion.phoneNumber, suggestion.isFromContacts, suggestion.existingPersonId);
    
    // Reset selection flag after a short delay
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _isSelecting = false;
      }
    });
  }

  Widget _buildSuggestionTile(PersonSuggestion suggestion) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => _selectSuggestion(suggestion),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Icon indicator
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: suggestion.isFromContacts
                    ? Colors.blue.withValues(alpha: 0.1)
                    : Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                suggestion.isFromContacts
                    ? Icons.contact_phone
                    : Icons.person,
                size: 18,
                color: suggestion.isFromContacts
                    ? Colors.blue
                    : Colors.green,
              ),
            ),
            const SizedBox(width: 12),

            // Name and subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    suggestion.name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (suggestion.subtitle != null)
                    Text(
                      suggestion.subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),

            // Badge
            if (suggestion.isFromContacts)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Contact',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.blue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focusNode,
        decoration: InputDecoration(
          labelText: 'Person Name',
          hintText: 'Type to search contacts...',
          prefixIcon: const Icon(Icons.person),
          suffixIcon: _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        textCapitalization: TextCapitalization.words,
        onTap: () {
          if (widget.controller.text.isNotEmpty && _suggestions.isNotEmpty && !_isSelecting) {
            _showOverlay();
          }
        },
        onFieldSubmitted: (_) => _removeOverlay(),
        validator: widget.validator,
      ),
    );
  }
}
