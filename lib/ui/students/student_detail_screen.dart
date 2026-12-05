import 'package:material_ui/material_ui.dart';

import '../../core/widgets/animated_money_bar.dart';
import '../../core/widgets/state_empty_view.dart';
import '../../data/models/student_models.dart';
import 'students_view_model.dart';

/// Detail view for checking a student's contact info, Telegram link, and payment history.
class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.studentId,
    required this.viewModel,
  });

  final String studentId;
  final StudentsViewModel viewModel;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late Future<StudentDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = widget.viewModel.fetchDetail(widget.studentId);
  }

  void _reload() {
    setState(() {
      _detailFuture = widget.viewModel.fetchDetail(widget.studentId);
    });
  }

  Future<void> _openEditSheet(StudentItem student) async {
    final nameController = TextEditingController(text: student.fullName);
    final contactController = TextEditingController(
      text: student.contact ?? '',
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        var saving = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final inset = MediaQuery.of(context).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, inset + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Edit Student Info',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contactController,
                    decoration: const InputDecoration(
                      labelText: 'Contact (optional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (nameController.text.trim().isEmpty) {
                              return;
                            }
                            setSheetState(() => saving = true);
                            final ok = await widget.viewModel.updateStudent(
                              studentId: student.id,
                              fullName: nameController.text.trim(),
                              contact: contactController.text.trim(),
                            );
                            if (context.mounted) {
                              Navigator.of(context).pop(ok);
                            }
                          },
                    child: Text(saving ? 'Saving...' : 'Save Changes'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    contactController.dispose();

    if (saved == true && mounted) {
      _reload();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Student updated')));
    }
  }

  Future<void> _toggleActive(StudentItem student) async {
    final ok = await widget.viewModel.updateStudent(
      studentId: student.id,
      active: !student.active,
    );
    if (!mounted) {
      return;
    }
    if (ok) {
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student.active ? 'Student deactivated' : 'Student activated',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Student Info')),
      body: FutureBuilder<StudentDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return StateEmptyView(
              icon: Icons.error_outline,
              iconColor: scheme.error,
              title: 'Failed to load student',
              subtitle: snapshot.error.toString(),
              actionLabel: 'Retry',
              onAction: _reload,
            );
          }

          final detail = snapshot.data!;
          final student = detail.student;
          final payments = detail.payments;

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                student.fullName,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Chip(
                              label: Text(
                                student.active ? 'Active' : 'Inactive',
                              ),
                              backgroundColor: student.active
                                  ? scheme.primaryContainer
                                  : scheme.surfaceContainerHighest,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Contact: ${student.contact?.isNotEmpty == true ? student.contact! : 'None'}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Telegram: ${student.linkedUser?.displayLabel ?? 'Not linked'}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => _openEditSheet(student),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit Info'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () => _toggleActive(student),
                              child: Text(
                                student.active ? 'Deactivate' : 'Activate',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Payment History (${payments.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (payments.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No payment records yet.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  for (final record in payments) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  record.monthLabel,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  record.status.toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: record.status == 'paid'
                                        ? const Color(0xFF059669)
                                        : record.status == 'partial'
                                        ? const Color(0xFFD97706)
                                        : scheme.error,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Paid ${formatUsd(record.paidAmount)} / ${formatUsd(record.amount)}'
                              '${record.remaining > 0 ? ' · ${formatUsd(record.remaining)} left' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            AnimatedMoneyBar(
                              value: record.paidAmount,
                              max: record.amount,
                              color: record.status == 'paid'
                                  ? const Color(0xFF10B981)
                                  : record.status == 'partial'
                                  ? Colors.amber.shade700
                                  : scheme.error,
                            ),
                            if (record.note != null &&
                                record.note!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                record.note!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
