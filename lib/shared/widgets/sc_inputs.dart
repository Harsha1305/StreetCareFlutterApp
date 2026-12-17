import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/theme/sc_colors.dart';
import '../../features/interaction_log/domain/support_type.dart';

/// Text field that owns its controller and reports every change.
/// Give it a Key that changes when the edited object changes, so it re-seeds.
class ScTextField extends StatefulWidget {
  const ScTextField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.error,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.suffix,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? error;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final Widget? suffix;

  @override
  State<ScTextField> createState() => _ScTextFieldState();
}

class _ScTextFieldState extends State<ScTextField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: _controller,
          onChanged: widget.onChanged,
          keyboardType: widget.keyboardType,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          decoration: InputDecoration(labelText: widget.label, errorText: widget.error, suffixIcon: widget.suffix),
        ),
      );
}

/// Date + time picker row.
class ScDateTimeField extends StatelessWidget {
  const ScDateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.error,
    this.lastDate,
    this.pickFrom,
  });

  final String label;
  final DateTime? value;

  /// Where the picker opens while [value] is empty (for example End opens at Start).
  final DateTime? pickFrom;
  final ValueChanged<DateTime> onChanged;
  final String? error;

  /// Latest selectable day (for example now + 12 h for Q1).
  final DateTime? lastDate;

  Future<void> _pick(BuildContext context) async {
    final last = lastDate ?? DateTime.now().add(const Duration(days: 365));
    final base = value ?? pickFrom ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: base.isAfter(last) ? last : base,
      firstDate: DateTime(2020),
      lastDate: last,
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (time == null) return;
    onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final text = value == null ? 'Choose date and time' : DateFormat('EEE, MMM d, y · h:mm a').format(value!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pick(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: error,
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
          child: Text(text),
        ),
      ),
    );
  }
}

/// − value + stepper with min and max. Tap the number to type it
/// (stepping to 50 people one tap at a time is slow).
class ScCounter extends StatelessWidget {
  const ScCounter({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    this.error,
  });

  final String label;
  final int value;
  final int min;
  final int max;

  /// Always called with a value between [min] and [max].
  final ValueChanged<int> onChanged;
  final String? error;

  Future<void> _type(BuildContext context) async {
    final typed = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(label: label, value: value, min: min, max: max),
    );
    if (typed != null && typed != value) onChanged(typed.clamp(min, max));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: ScColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: error == null ? ScColors.border : ScColors.error),
          ),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
            IconButton.outlined(
              tooltip: 'Decrease',
              onPressed: value > min ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            Tooltip(
              message: 'Type a number',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _type(context),
                child: SizedBox(
                  width: 52,
                  height: 40,
                  child: Center(
                    child: Text(
                      '$value',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationStyle: TextDecorationStyle.dotted,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton.filled(
              tooltip: 'Increase',
              onPressed: value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add),
            ),
          ]),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(error!, style: const TextStyle(color: ScColors.error, fontSize: 12)),
          ),
      ]),
    );
  }
}

/// Number entry for [ScCounter]. Owns its controller so it is disposed with the dialog.
class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.label, required this.value, required this.min, required this.max});
  final String label;
  final int value;
  final int min;
  final int max;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final _text = TextEditingController(text: '${widget.value}');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() => Navigator.pop(context, int.tryParse(_text.text));

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.label),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: '${widget.max}'.length,
          decoration: InputDecoration(helperText: 'From ${widget.min} to ${widget.max}'),
          onSubmitted: (_) => _done(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _done, child: const Text('OK')),
        ],
      );
}

/// The 8 support types as a multi-select list, with "Other" text when ticked.
class ScSupportChecklist extends StatelessWidget {
  const ScSupportChecklist({
    super.key,
    required this.selected,
    required this.onToggle,
    required this.otherText,
    required this.onOtherChanged,
    this.otherError,
  });

  final Set<SupportType> selected;
  final void Function(SupportType type, bool checked) onToggle;
  final String otherText;
  final ValueChanged<String> onOtherChanged;
  final String? otherError;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final t in SupportType.values)
            CheckboxListTile(
              value: selected.contains(t),
              onChanged: (v) => onToggle(t, v ?? false),
              title: Text(t.label),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
          if (selected.contains(SupportType.other))
            ScTextField(
              label: 'If Other, please specify here.',
              initialValue: otherText,
              onChanged: onOtherChanged,
              error: otherError,
            ),
        ],
      );
}

/// Yes / No choice (Q7). The selected answer is filled yellow.
class ScYesNo extends StatelessWidget {
  const ScYesNo({super.key, required this.value, required this.onChanged, this.error});

  final bool? value;
  final ValueChanged<bool> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    Widget choice(String label, bool v) => Expanded(
          child: value == v
              ? FilledButton(onPressed: () => onChanged(v), child: Text(label))
              : OutlinedButton(onPressed: () => onChanged(v), child: Text(label)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [choice('Yes', true), const SizedBox(width: 12), choice('No', false)]),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(error!, style: const TextStyle(color: ScColors.error, fontSize: 12)),
        ),
    ]);
  }
}
