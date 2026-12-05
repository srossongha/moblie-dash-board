import 'package:material_ui/material_ui.dart';

import '../../core/widgets/state_empty_view.dart';
import 'student_detail_screen.dart';
import 'students_view_model.dart';

/// Tab 2: Fast student lookup with search, status chips, quick add, and tap-to-inspect.
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key, required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen>
    with AutomaticKeepAliveClientMixin<StudentsScreen> {
  final _searchController = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddStudentSheet() async {
    final nameController = TextEditingController();
    final contactController = TextEditingController();

    final created = await showModalBottomSheet<bool>(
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
                    'Add Student',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'e.g. Sokha Dara',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contactController,
                    decoration: const InputDecoration(
                      labelText: 'Contact (optional)',
                      hintText: 'Phone or parent contact',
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
                            final ok = await widget.viewModel.createStudent(
                              fullName: nameController.text.trim(),
                              contact: contactController.text.trim(),
                            );
                            if (context.mounted) {
                              Navigator.of(context).pop(ok);
                            }
                          },
                    child: Text(saving ? 'Adding...' : 'Save Student'),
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

    if (created == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Student added')));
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
        final items = vm.filteredStudents;

        if (vm.isLoading && vm.allStudents.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (vm.errorMessage != null && vm.allStudents.isEmpty) {
          return StateEmptyView(
            icon: Icons.cloud_off_outlined,
            iconColor: scheme.error,
            title: 'Could not load students',
            subtitle: vm.errorMessage!,
            actionLabel: 'Retry',
            onAction: vm.load,
          );
        }

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openAddStudentSheet,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Add Student'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: vm.setSearch,
                      decoration: InputDecoration(
                        hintText: 'Search name, contact, or @username...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: vm.search.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  vm.setSearch('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final entry in <(StudentStatusFilter, String)>[
                          (StudentStatusFilter.all, 'All'),
                          (StudentStatusFilter.active, 'Active'),
                          (StudentStatusFilter.inactive, 'Inactive'),
                        ]) ...[
                          FilterChip(
                            label: Text(entry.$2),
                            selected: vm.filter == entry.$1,
                            onSelected: (_) => vm.setFilter(entry.$1),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: vm.load,
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48),
                              child: StateEmptyView(
                                icon: Icons.people_outline,
                                title: vm.search.isNotEmpty
                                    ? 'No matching students'
                                    : 'No students yet',
                                subtitle: vm.search.isNotEmpty
                                    ? 'Try a different name or contact.'
                                    : 'Tap Add Student to create your first student.',
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final student = items[index];
                            return Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: student.active
                                      ? scheme.primaryContainer
                                      : scheme.surfaceContainerHighest,
                                  foregroundColor: student.active
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                  child: Text(
                                    student.fullName.isNotEmpty
                                        ? student.fullName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  student.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${student.contact?.isNotEmpty == true ? student.contact! : 'No contact'}'
                                  '${student.linkedUser != null ? ' · ${student.linkedUser!.displayLabel}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: student.active
                                            ? const Color(0xFF10B981)
                                                  .withValues(alpha: 0.14)
                                            : scheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        student.active ? 'Active' : 'Inactive',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: student.active
                                              ? const Color(0xFF047857)
                                              : scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => StudentDetailScreen(
                                        studentId: student.id,
                                        viewModel: vm,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
