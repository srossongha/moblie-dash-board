import 'package:material_ui/material_ui.dart';

import '../../core/widgets/animated_money_bar.dart';
import '../../data/models/payment_models.dart';
import 'alerts_view_model.dart';

/// Bottom sheet for recording full or partial tuition payments.
class PartialPaySheet extends StatefulWidget {
  const PartialPaySheet({
    super.key,
    required this.item,
    required this.month,
    required this.viewModel,
  });

  final PaymentItem item;
  final String month;
  final AlertsViewModel viewModel;

  @override
  State<PartialPaySheet> createState() => _PartialPaySheetState();
}

class _PartialPaySheetState extends State<PartialPaySheet> {
  late final TextEditingController _feeController;
  late final TextEditingController _paidController;
  late final TextEditingController _addController;
  late final TextEditingController _noteController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _feeController = TextEditingController(text: widget.item.amount.toString());
    _paidController = TextEditingController(
      text: widget.item.paidAmount.toString(),
    );
    _addController = TextEditingController();
    _noteController = TextEditingController(text: widget.item.note);
  }

  @override
  void dispose() {
    _feeController.dispose();
    _paidController.dispose();
    _addController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double _parseNum(String text) => double.tryParse(text.trim()) ?? 0.0;

  void _applyQuickAdd() {
    final extra = _parseNum(_addController.text);
    if (extra <= 0) {
      return;
    }
    final nextPaid = _parseNum(_paidController.text) + extra;
    setState(() {
      _paidController.text = nextPaid == nextPaid.roundToDouble()
          ? nextPaid.toInt().toString()
          : nextPaid.toStringAsFixed(2);
      _addController.clear();
    });
  }

  Future<void> _save() async {
    final fee = _parseNum(_feeController.text);
    final paid = _parseNum(_paidController.text);
    setState(() => _saving = true);
    final ok = await widget.viewModel.savePayment(
      studentId: widget.item.studentId,
      amount: fee,
      paidAmount: paid,
      currency: widget.item.currency,
      note: _noteController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop('Saved payment for ${widget.item.fullName}');
    } else if (widget.viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    final scheme = Theme.of(context).colorScheme;
    final preview = resolvePaymentState(
      _parseNum(_feeController.text),
      _parseNum(_paidController.text),
    );
    final statusColor = preview.status == 'paid'
        ? const Color(0xFF10B981)
        : preview.status == 'partial'
        ? Colors.amber.shade700
        : scheme.error;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, inset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Payment — ${widget.item.fullName}',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Month: ${widget.month}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _feeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Fee (USD)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _paidController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Paid So Far'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Quick Add Amount',
                      hintText: 'e.g. 40',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _saving ? null : _applyQuickAdd,
                  child: const Text('+ Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: Text('Set Full (${formatUsd(preview.amount)})'),
                  onPressed: () {
                    setState(() {
                      _paidController.text = _feeController.text;
                    });
                  },
                ),
                ActionChip(
                  label: const Text('Reset \$0'),
                  onPressed: () {
                    setState(() {
                      _paidController.text = '0';
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Status: ${preview.status.toUpperCase()}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        'Remaining: ${formatUsd(preview.remaining)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedMoneyBar(
                    value: preview.paidAmount,
                    max: preview.amount,
                    color: statusColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g. Paid half in cash',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save Payment'),
            ),
          ],
        ),
      ),
    );
  }
}
