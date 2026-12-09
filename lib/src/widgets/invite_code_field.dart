import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../invite_code.dart';

/// Formats raw input as `ABCD-EFGH-A` (groups of four, max9 characters).
String _formatInvite(String letters) {
  final capped = letters.length > InviteCode.length
      ? letters.substring(0, InviteCode.length)
      : letters;
  final groups = <String>[];
  for (var i = 0; i < capped.length; i += 4) {
    final end = i + 4 > capped.length ? capped.length : i + 4;
    groups.add(capped.substring(i, end));
  }
  return groups.join('-');
}

class _InviteCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final letters = next.text
        .toUpperCase()
        .replaceAll(RegExp('[^0-9A-Z*~\$=+]'), '');
    final formatted = _formatInvite(letters);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Formatted, validating invite-code input.
///
/// Keeps the value as `ABCD-EFGH-A`, validates through [InviteCode.tryParse]
/// while the user types, and calls [onSubmit] with the parsed code when the
/// field is submitted and valid. Colours come entirely from the theme.
class InviteCodeField extends StatefulWidget {
  const InviteCodeField({
    super.key,
    required this.onSubmit,
    this.initialValue,
    this.labelText = 'Invite code',
    this.autofocus = false,
  });

  /// Called on submit with the checksum-valid code.
  final void Function(InviteCode code) onSubmit;

  /// Optional starting code (will be normalized and formatted).
  final String? initialValue;

  final String labelText;
  final bool autofocus;

  @override
  State<InviteCodeField> createState() => _InviteCodeFieldState();
}

class _InviteCodeFieldState extends State<InviteCodeField> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == null
          ? ''
          : _formatInvite(InviteCode.normalize(widget.initialValue!)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: TextFormField(
        controller: _controller,
        autofocus: widget.autofocus,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.characters,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z*~\$=+\\-\\s]')),
          _InviteCodeFormatter(),
        ],
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: 'ABCD-EFGH-A',
          border: const OutlineInputBorder(),
        ),
        validator: (value) => InviteCode.tryParse(value ?? '') == null
            ? 'Enter a valid invite code'
            : null,
        onFieldSubmitted: (_) {
          final parsed = _formKey.currentState!.validate()
              ? InviteCode.tryParse(_controller.text)
              : null;
          if (parsed != null) {
            widget.onSubmit(parsed);
          }
        },
      ),
    );
  }
}
