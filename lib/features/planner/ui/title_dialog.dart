import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/presentation.dart';

Future<void> showTitleDialog(
  BuildContext context, {
  required String title,
  required String fieldLabel,
  required String submitLabel,
  required int maxLength,
  required Future<bool> Function(String) onSubmit,
  String? initialValue,
}) => showDialog<void>(
  context: context,
  builder: (_) => _TitleDialog(
    title: title,
    fieldLabel: fieldLabel,
    submitLabel: submitLabel,
    maxLength: maxLength,
    onSubmit: onSubmit,
    initialValue: initialValue,
  ),
);

class _TitleDialog extends StatefulWidget {
  const _TitleDialog({
    required this.title,
    required this.fieldLabel,
    required this.submitLabel,
    required this.maxLength,
    required this.onSubmit,
    required this.initialValue,
  });

  final String title;
  final String fieldLabel;
  final String submitLabel;
  final int maxLength;
  final Future<bool> Function(String) onSubmit;
  final String? initialValue;

  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState extends State<_TitleDialog> {
  final _form = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _saveFailed = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    final saved = await widget.onSubmit(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveFailed = !saved;
    });
    if (saved) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 440),
      scrollable: true,
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          enabled: !_saving,
          textInputAction: TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
          decoration: InputDecoration(
            labelText: widget.fieldLabel,
            border: const OutlineInputBorder(),
            errorText: _saveFailed ? strings.saveFailed : null,
          ),
          validator: (value) =>
              value == null || value.trim().isEmpty ? strings.enterTitle : null,
          onChanged: (_) {
            if (_saveFailed) setState(() => _saveFailed = false);
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}
