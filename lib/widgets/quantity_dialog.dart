import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<double?> askQuantity(BuildContext context, {required double current, String? itemName}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _QuantityDialog(current: current, itemName: itemName),
  );
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.current, this.itemName});
  final double current;
  final String? itemName;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final _ctrl = TextEditingController(text: widget.current.toStringAsFixed(0))
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.current.toStringAsFixed(0).length);
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_ctrl.text.trim());
    if (value == null || value < 1) {
      setState(() => _error = 'Enter a whole number of 1 or more');
      return;
    }
    Navigator.of(context).pop(value.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.itemName == null ? 'Quantity' : 'Quantity · ${widget.itemName}'),
      content: TextField(
        key: const ValueKey('quantity-field'),
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
        decoration: InputDecoration(labelText: 'How many?', errorText: _error),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
          onPressed: _submit,
          child: const Text('Set'),
        ),
      ],
    );
  }
}

class TappableQuantity extends StatelessWidget {
  const TappableQuantity({super.key, required this.quantity, required this.onChanged, this.itemName, this.style});
  final double quantity;
  final ValueChanged<double> onChanged;
  final String? itemName;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Tap to type a quantity',
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () async {
          HapticFeedback.selectionClick();
          final value = await askQuantity(context, current: quantity, itemName: itemName);
          if (value != null) onChanged(value);
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 36, minHeight: 32),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.primary.withValues(alpha: 0.6), width: 1.5)),
          ),
          child: Text(quantity.toStringAsFixed(0), style: style),
        ),
      ),
    );
  }
}
