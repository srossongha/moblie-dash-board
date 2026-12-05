import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'data/repositories/approvals_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/payments_repository.dart';
import 'data/repositories/students_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/session_storage.dart';
import 'ui/alerts/alerts_view_model.dart';
import 'ui/approvals/approvals_view_model.dart';
import 'ui/auth/auth_view_model.dart';
import 'ui/auth/login_screen.dart';
import 'ui/shell/admin_shell_screen.dart';
import 'ui/students/students_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = PrefsSessionStorage();
  final apiClient = ApiClient();

  final authRepository = ApiAuthRepository(
    apiClient: apiClient,
    storage: storage,
  );
  final approvalsRepository = ApiApprovalsRepository(apiClient: apiClient);
  final studentsRepository = ApiStudentsRepository(apiClient: apiClient);
  final paymentsRepository = ApiPaymentsRepository(apiClient: apiClient);

  final authViewModel = AuthViewModel(authRepository: authRepository);
  apiClient.onUnauthorized = authViewModel.handleUnauthorized;
  authViewModel.initialize();

  runApp(
    ClassAdminApp(
      authViewModel: authViewModel,
      approvalsRepository: approvalsRepository,
      studentsRepository: studentsRepository,
      paymentsRepository: paymentsRepository,
    ),
  );
}

class ClassAdminApp extends StatefulWidget {
  const ClassAdminApp({
    super.key,
    required this.authViewModel,
    required this.approvalsRepository,
    required this.studentsRepository,
    required this.paymentsRepository,
  });

  final AuthViewModel authViewModel;
  final ApprovalsRepository approvalsRepository;
  final StudentsRepository studentsRepository;
  final PaymentsRepository paymentsRepository;

  @override
  State<ClassAdminApp> createState() => _ClassAdminAppState();
}

class _ClassAdminAppState extends State<ClassAdminApp> {
  ApprovalsViewModel? _approvalsVm;
  StudentsViewModel? _studentsVm;
  AlertsViewModel? _alertsVm;

  ApprovalsViewModel get _approvalsViewModel => _approvalsVm ??=
      ApprovalsViewModel(repository: widget.approvalsRepository);

  StudentsViewModel get _studentsViewModel =>
      _studentsVm ??= StudentsViewModel(repository: widget.studentsRepository);

  AlertsViewModel get _alertsViewModel =>
      _alertsVm ??= AlertsViewModel(repository: widget.paymentsRepository);

  @override
  void dispose() {
    _approvalsVm?.dispose();
    _studentsVm?.dispose();
    _alertsVm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Class Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: ListenableBuilder(
        listenable: widget.authViewModel,
        builder: (context, _) {
          if (widget.authViewModel.isRestoring) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (!widget.authViewModel.isAuthenticated) {
            _approvalsVm?.dispose();
            _studentsVm?.dispose();
            _alertsVm?.dispose();
            _approvalsVm = null;
            _studentsVm = null;
            _alertsVm = null;
            return LoginScreen(viewModel: widget.authViewModel);
          }

          return AdminShellScreen(
            authViewModel: widget.authViewModel,
            approvalsViewModel: _approvalsViewModel,
            studentsViewModel: _studentsViewModel,
            alertsViewModel: _alertsViewModel,
          );
        },
      ),
    );
  }
}
