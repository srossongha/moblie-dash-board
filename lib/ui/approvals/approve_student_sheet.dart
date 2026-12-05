import 'package:material_ui/material_ui.dart';

import '../../data/models/approval_models.dart';
import 'approvals_view_model.dart';

enum _ApproveMode { newStudent, existingStudent }

/// Modal bottom sheet letting the admin fill student info (or link an existing student)
/// and approve the Telegram account in a single tap.
class ApproveStudentSheet extends StatefulWidget {
  const ApproveStudentSheet({
    super.key,
    required this.user,
    required this.students,
    required this.viewModel,
  });

  final AppUserItem user;
  final List<StudentLinkOption> students;
  final ApprovalsViewModel viewModel;

  @override
  State<ApproveStudentSheet> createState() => _ApproveStudentSheetState();
}

class _ApproveStudentSheetState extends State<ApproveStudentSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  _ApproveMode _mode = _ApproveMode.newStudent;
  String? _selectedStudentId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final initialName = widget.user.name?.trim().isNotEmpty == true
        ? widget.user.name!.trim()
        : (widget.user.username?.trim().isNotEmpty == true
              ? '@${widget.user.username!.trim()}'
              : '');
    final initialContact = widget.user.username?.trim().isNotEmpty == true
        ? '@${widget.user.username!.trim()}'
        : '';

    _nameController = TextEditingController(text: initialName);
    _contactController = TextEditingController(text: initialContact);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _approveWithNewStudent() async {
    final fullName = _nameController.text.trim();
    if (fullName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the student full name.')),
      );
      return;
    }

    setState(() => _submitting = true);
    final ok = await widget.viewModel.approveWithNewStudent(
      userId: widget.user.id,
      fullName: fullName,
      contact: _contactController.text.trim(),
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop('Created "$fullName" & approved account');
    } else if (widget.viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.errorMessage!)));
    }
  }

  Future<void> _approveWithExistingStudent({bool skipLink = false}) async {
    setState(() => _submitting = true);
    final ok = await widget.viewModel.approveWithExistingStudent(
      userId: widget.user.id,
      studentId: skipLink ? null : _selectedStudentId,
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop(
        skipLink || _selectedStudentId == null
            ? 'Approved as student'
            : 'Linked & approved student',
      );
    } else if (widget.viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.errorMessage!)));
    }
  }

  Future<void> _approveAsAdmin() async {
    setState(() => _submitting = true);
    final ok = await widget.viewModel.approveAsAdmin(widget.user.id);
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop('Approved as admin');
    } else if (widget.viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Text(
              'Approve ${widget.user.displayName}',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Telegram ID: ${widget.user.telegramId}'
              '${widget.user.username != null ? ' · @${widget.user.username}' : ''}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SegmentedButton<_ApproveMode>(
              segments: const <ButtonSegment<_ApproveMode>>[
                ButtonSegment<_ApproveMode>(
                  value: _ApproveMode.newStudent,
                  icon: Icon(Icons.person_add_alt_1_outlined),
                  label: Text('New Student'),
                ),
                ButtonSegment<_ApproveMode>(
                  value: _ApproveMode.existingStudent,
                  icon: Icon(Icons.link_outlined),
                  label: Text('Link Existing'),
                ),
              ],
              selected: <_ApproveMode>{_mode},
              onSelectionChanged: _submitting
                  ? null
                  : (selection) {
                      setState(() => _mode = selection.first);
                    },
            ),
            const SizedBox(height: 16),
            if (_mode == _ApproveMode.newStudent) ...[
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                enabled: !_submitting,
                decoration: const InputDecoration(
                  labelText: 'Student Full Name',
                  hintText: 'e.g. Sokha Dara',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contactController,
                enabled: !_submitting,
                decoration: const InputDecoration(
                  labelText: 'Contact / Parent Phone (optional)',
                  hintText: 'e.g. 012 345 678 or @username',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _submitting ? null : _approveWithNewStudent,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _submitting ? 'Saving...' : 'Create & Approve Student',
                ),
              ),
            ] else ...[
              DropdownButtonFormField<String?>(
                initialValue: _selectedStudentId,
                decoration: const InputDecoration(
                  labelText: 'Select Student Record',
                ),
                items: <DropdownMenuItem<String?>>[
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Do not link yet'),
                  ),
                  ...widget.students.map((student) {
                    final suffix = student.appUserId != null
                        ? ' (linked)'
                        : (!student.active ? ' (inactive)' : '');
                    return DropdownMenuItem<String?>(
                      value: student.id,
                      child: Text('${student.fullName}$suffix'),
                    );
                  }),
                ],
                onChanged: _submitting
                    ? null
                    : (val) => setState(() => _selectedStudentId = val),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _submitting
                    ? null
                    : () => _approveWithExistingStudent(),
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _selectedStudentId == null
                      ? 'Approve Student'
                      : 'Link & Approve Student',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _submitting
                        ? null
                        : () => _approveWithExistingStudent(skipLink: true),
                    child: const Text('Approve Only'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _submitting ? null : _approveAsAdmin,
                    child: const Text('Approve Admin'),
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
