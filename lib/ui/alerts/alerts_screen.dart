import 'package:material_ui/material_ui.dart';

import '../../core/widgets/animated_money_bar.dart';
import '../../core/widgets/state_empty_view.dart';
import '../../data/models/payment_models.dart';
import 'alerts_view_model.dart';
import 'partial_pay_sheet.dart';

/// Tab 3: Unpaid & partial payment alerts with 1-tap Pay Full and Partial Pay.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.viewModel});

  final AlertsViewModel viewModel;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen>
    with AutomaticKeepAliveClientMixin<AlertsScreen> {
  @override
  bool get wantKeepAlive => true;
  Future<void> _openPartialPay(PaymentItem item) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => PartialPaySheet(
        item: item,
        month: widget.viewModel.month,
        viewModel: widget.viewModel,
      ),
    );

    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _markFullPaid(PaymentItem item) async {
    final ok = await widget.viewModel.markFullPaid(item);
    if (!mounted) {
      return;
    }
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.fullName} marked as fully paid')),
      );
    } else if (widget.viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final alerts = vm.alerts;

        if (vm.isLoading && vm.data == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (vm.errorMessage != null && vm.data == null) {
          return StateEmptyView(
            icon: Icons.cloud_off_outlined,
            iconColor: scheme.error,
            title: 'Could not load alerts',
            subtitle: vm.errorMessage!,
            actionLabel: 'Retry',
            onAction: vm.load,
          );
        }

        return RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.outlined(
                    tooltip: 'Previous month',
                    onPressed: vm.isLoading ? null : () => vm.shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    vm.month,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  IconButton.outlined(
                    tooltip: 'Next month',
                    onPressed: vm.isLoading ? null : () => vm.shiftMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Remaining to Collect',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          Text(
                            '${alerts.length} student(s)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: alerts.isEmpty
                                  ? const Color(0xFF059669)
                                  : scheme.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatUsd(vm.totalRemaining),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: alerts.isEmpty
                                  ? const Color(0xFF059669)
                                  : scheme.error,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Collected ${formatUsd(vm.totalPaid)} of ${formatUsd(vm.totalExpected)}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      AnimatedMoneyBar(
                        value: vm.totalPaid,
                        max: vm.totalExpected,
                        color: const Color(0xFF10B981),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (alerts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: StateEmptyView(
                    icon: Icons.check_circle_outline,
                    iconColor: const Color(0xFF10B981),
                    title: 'Everyone paid in full!',
                    subtitle:
                        'No unpaid or partial tuition balances remain for ${vm.month}.',
                  ),
                )
              else
                for (final item in alerts) ...[
                  _AlertStudentCard(
                    item: item,
                    busy: vm.busyStudentId == item.studentId,
                    onPayFull: () => _markFullPaid(item),
                    onPartialPay: () => _openPartialPay(item),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _AlertStudentCard extends StatelessWidget {
  const _AlertStudentCard({
    required this.item,
    required this.busy,
    required this.onPayFull,
    required this.onPartialPay,
  });

  final PaymentItem item;
  final bool busy;
  final VoidCallback onPayFull;
  final VoidCallback onPartialPay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPartial = item.status == 'partial';
    final statusColor = isPartial ? Colors.amber.shade700 : scheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fullName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.contact?.isNotEmpty == true
                            ? item.contact!
                            : 'No contact on file',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isPartial ? 'Partial' : 'Unpaid',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Paid ${formatUsd(item.paidAmount)} / ${formatUsd(item.amount)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${formatUsd(item.remaining)} left',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            AnimatedMoneyBar(
              value: item.paidAmount,
              max: item.amount,
              color: statusColor,
            ),
            if (item.note.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item.note,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onPayFull,
                    child: Text(busy ? 'Updating...' : 'Pay Full'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onPartialPay,
                    child: const Text('Partial Pay'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
