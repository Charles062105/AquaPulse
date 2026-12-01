import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/history_provider.dart';
import 'providers/monitoring_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'utils/app_config.dart';
import 'utils/app_theme.dart';
import 'utils/error_mapper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AquaPulseApp());
}

/// Root widget that initializes Firebase on the Splash Screen before wiring
/// authenticated real-time monitoring providers.
class AquaPulseApp extends StatefulWidget {
  const AquaPulseApp({super.key});

  @override
  State<AquaPulseApp> createState() => _AquaPulseAppState();
}

class _AquaPulseAppState extends State<AquaPulseApp> {
  final NotificationService _notificationService = NotificationService();

  bool _isInitializing = true;
  bool _isInitialized = false;
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    setState(() {
      _isInitializing = true;
      _initError = null;
    });

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      await _notificationService.initialize();

      if (!mounted) return;
      setState(() {
        _isInitialized = true;
        _isInitializing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitialized = false;
        _isInitializing = false;
        _initError =
            '${ErrorMapper.mapGeneralError(error)} Ensure google-services.json is placed in android/app/.';
      });
    }
  }

  @override
  void dispose() {
    _notificationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: SplashScreen(
          isInitializing: _isInitializing,
          errorMessage: _initError,
          onRetry: _initializeApp,
        ),
      );
    }

    final authService = AuthService();
    final databaseService = DatabaseService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            authService: authService,
            databaseService: databaseService,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(
            databaseService: databaseService,
            notificationService: _notificationService,
          ),
          update: (_, auth, notifications) {
            final provider = notifications ??
                NotificationProvider(
                  databaseService: databaseService,
                  notificationService: _notificationService,
                );
            provider.updateAuthContext(
              uid: auth.firebaseUser?.uid,
              preferences: auth.notificationPreferences,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider2<AuthProvider, NotificationProvider,
            MonitoringProvider>(
          create: (_) => MonitoringProvider(databaseService: databaseService),
          update: (_, auth, notifications, monitoring) {
            final provider = monitoring ??
                MonitoringProvider(databaseService: databaseService);
            provider.updateDependencies(
              uid: auth.firebaseUser?.uid,
              notificationProvider: notifications,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, HistoryProvider>(
          create: (_) => HistoryProvider(databaseService: databaseService),
          update: (_, auth, history) {
            final provider =
                history ?? HistoryProvider(databaseService: databaseService);
            provider.updateAuthUid(auth.firebaseUser?.uid);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

/// Prevents unauthenticated users from accessing protected monitoring screens.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isAuthenticated =
        context.select<AuthProvider, bool>((auth) => auth.isAuthenticated);
    return isAuthenticated ? const MainShell() : const LoginScreen();
  }
}
