import 'package:flutter/material.dart';

/// Text field whose content is owned by the bloc.
///
/// The controller is only rewritten when the bloc's value genuinely differs —
/// otherwise typing would fight with every rebuild and the caret would jump.
class PromptField extends StatefulWidget {
  const PromptField({
    required this.value,
    required this.onChanged,
    required this.hintText,
    this.maxLines = 4,
    this.minLines = 3,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String hintText;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final bool enabled;
  final bool autofocus;

  @override
  State<PromptField> createState() => _PromptFieldState();
}

class _PromptFieldState extends State<PromptField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(PromptField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller
        ..text = widget.value
        ..selection = TextSelection.collapsed(offset: widget.value.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      textCapitalization: TextCapitalization.sentences,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      style: const TextStyle(fontSize: 15.5, height: 1.35),
      decoration: InputDecoration(
        hintText: widget.hintText,
        counterStyle: TextStyle(
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
