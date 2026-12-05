import 'package:material_ui/material_ui.dart';

import '../../core/widgets/state_empty_view.dart';
import '../../data/models/approval_models.dart';
import 'approvals_view_model.dart';
import 'approve_student_sheet.dart';

/// Tab 1: Pending Telegram approval queue with one-tap "Fill Info & Approve".
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, required this.viewModel});

  final ApprovalsViewModel viewModel;

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen>
    with AutomaticKeepAliveClientMixin<ApprovalsScreen> {
  bool _showProcessed = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _openApproveSheet(AppUserItem user) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ApproveStudentSheet(
        user: user,
        students: widget.viewModel.students,
        viewModel: widget.viewModel,
      ),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
    }
  }

  Future<void> _confirmReject(AppUserItem user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request?'),
        content: Text(
          'Block ${user.displayName} from accessing the class portal?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final ok = await widget.viewModel.rejectUser(user.id);
    if (!mounted) {
      return;
    }
    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Rejected ${user.displayName}')));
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
        final pending = vm.pendingUsers;
        final processed = vm.processedUsers;

        if (vm.isLoading && vm.bundle == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (vm.errorMessage != null && vm.bundle == null) {
          return StateEmptyView(
            icon: Icons.cloud_off_outlined,
            iconColor: scheme.error,
            title: 'Could not load approvals',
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
              if (vm.errorMessage != null) ...[
                Card(
                  color: scheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      vm.errorMessage!,
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (pending.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: StateEmptyView(
                    icon: Icons.verified_user_outlined,
                    iconColor: Color(0xFF10B981),
                    title: 'No pending approvals',
                    subtitle: 'New students or teachers who log in with Telegram will show up here.',
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Pending Requests (${pending.length})',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                for (final user in pending) ...[
                  _PendingUserCard(
                    user: user,
                    linkedStudent: vm.bundle?.linkedStudentFor(user.id),
                    busy: vm.busyUserId == user.id,
                    onApprovePressed: () => _openApproveSheet(user),
                    onRejectPressed: () => _confirmReject(user),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              if (processed.isNotEmpty) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _showProcessed = !_showProcessed),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'All Telegram Accounts (${processed.length})',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        Icon(
                          _showProcessed
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showProcessed)
                  for (final user in processed) ...[
                    _ProcessedUserCard(
                      user: user,
                      isCurrentUser: user.id == vm.bundle?.currentUserId,
                      linkedStudent: vm.bundle?.linkedStudentFor(user.id),
                      busy: vm.busyUserId == user.id,
                      onEditPressed: () => _openApproveSheet(user),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PendingUserCard extends StatelessWidget {
  const _PendingUserCard({
    required this.user,
    required this.linkedStudent,
    required this.busy,
    required this.onApprovePressed,
    required this.onRejectPressed,
  });

  final AppUserItem user;
  final StudentLinkOption? linkedStudent;
  final bool busy;
  final VoidCallback onApprovePressed;
  final VoidCallback onRejectPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    user.displayName.isNotEmpty
                        ? user.displayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${user.username != null ? '@${user.username} · ' : ''}'
                        'ID ${user.telegramId}',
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
                    color: Colors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Pending',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            if (linkedStudent != null) ...[
              const SizedBox(height: 10),
              Text(
                'Currently linked: ${linkedStudent!.fullName}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: busy ? null : onApprovePressed,
                    icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                    label: const Text('Fill Info & Approve'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                  ),
                  onPressed: busy ? null : onRejectPressed,
                  child: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcessedUserCard extends StatelessWidget {
  const _ProcessedUserCard({
    required this.user,
    required this.isCurrentUser,
    required this.linkedStudent,
    required this.busy,
    required this.onEditPressed,
  });

  final AppUserItem user;
  final bool isCurrentUser;
  final StudentLinkOption? linkedStudent;
  final bool busy;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isApproved = user.status == 'approved';

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        title: Row(
          children: [
            Flexible(
              child: Text(
                user.displayName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (isCurrentUser) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'You',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${user.role.toUpperCase()} · ${user.status.toUpperCase()}'
          '${linkedStudent != null ? ' · Student: ${linkedStudent!.fullName}' : ''}',
          style: TextStyle(
            color: isApproved ? scheme.onSurfaceVariant : scheme.error,
            fontSize: 12,
          ),
        ),
        trailing: isCurrentUser
            ? null
            : IconButton(
                tooltip: 'Link or update student info',
                icon: const Icon(Icons.edit_outlined),
                onPressed: busy ? null : onEditPressed,
              ),
      ),
    );
  }
}
