import 'package:material_ui/material_ui.dart';

import '../alerts/alerts_screen.dart';
import '../alerts/alerts_view_model.dart';
import '../approvals/approvals_screen.dart';
import '../approvals/approvals_view_model.dart';
import '../auth/auth_view_model.dart';
import '../students/students_screen.dart';
import '../students/students_view_model.dart';

/// Root authenticated shell holding the 3 admin tabs (Approvals, Students, Alerts).
class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({
    super.key,
    required this.authViewModel,
    required this.approvalsViewModel,
    required this.studentsViewModel,
    required this.alertsViewModel,
  });

  final AuthViewModel authViewModel;
  final ApprovalsViewModel approvalsViewModel;
  final StudentsViewModel studentsViewModel;
  final AlertsViewModel alertsViewModel;

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  static const _tabAnimation = Duration(milliseconds: 280);

  int _selectedIndex = 0;
  late final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait<void>(<Future<void>>[
      widget.approvalsViewModel.load(),
      widget.studentsViewModel.load(),
      widget.alertsViewModel.load(),
    ]);
  }

  void _loadTab(int index) {
    if (index == 0) {
      widget.approvalsViewModel.load();
    } else if (index == 1) {
      widget.studentsViewModel.load();
    } else if (index == 2) {
      widget.alertsViewModel.load();
    }
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) {
      _loadTab(index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: _tabAnimation,
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _selectedIndex = index);
    _loadTab(index);
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need a new /app code from Telegram to sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.authViewModel.logout();
    }
  }

  String get _title {
    switch (_selectedIndex) {
      case 0:
        return 'Approvals';
      case 1:
        return 'Students';
      case 2:
      default:
        return 'Unpaid Alerts';
    }
  }

  @override
  Widget build(BuildContext context) {
    final merged = Listenable.merge(<Listenable>[
      widget.approvalsViewModel,
      widget.alertsViewModel,
    ]);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh all',
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAll,
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: <Widget>[
          ApprovalsScreen(viewModel: widget.approvalsViewModel),
          StudentsScreen(viewModel: widget.studentsViewModel),
          AlertsScreen(viewModel: widget.alertsViewModel),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: merged,
        builder: (context, _) {
          final pendingCount = widget.approvalsViewModel.pendingUsers.length;
          final alertCount = widget.alertsViewModel.alertCount;

          return NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _selectTab,
            destinations: <NavigationDestination>[
              NavigationDestination(
                icon: Badge.count(
                  isLabelVisible: pendingCount > 0,
                  count: pendingCount,
                  child: const Icon(Icons.how_to_reg_outlined),
                ),
                selectedIcon: Badge.count(
                  isLabelVisible: pendingCount > 0,
                  count: pendingCount,
                  child: const Icon(Icons.how_to_reg),
                ),
                label: 'Approvals',
              ),
              const NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Students',
              ),
              NavigationDestination(
                icon: Badge.count(
                  isLabelVisible: alertCount > 0,
                  count: alertCount,
                  child: const Icon(Icons.notifications_active_outlined),
                ),
                selectedIcon: Badge.count(
                  isLabelVisible: alertCount > 0,
                  count: alertCount,
                  child: const Icon(Icons.notifications_active),
                ),
                label: 'Alerts',
              ),
            ],
          );
        },
      ),
    );
  }
}
