import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';

/// Screen 1: Splash Screen shown during Firebase initialization or init failure.
class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    required this.isInitializing,
    this.errorMessage,
    this.onRetry,
  });

  final bool isInitializing;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    size: 52,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppConfig.appName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        color: AppTheme.primaryBlue,
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Smart Water Tank Monitoring',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textMutedGray,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 36),
                if (isInitializing) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text(
                    'Initializing Firebase services...',
                    style: TextStyle(color: AppTheme.textMutedGray),
                  ),
                ] else if (errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.errorRed.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          color: AppTheme.errorRed,
                          size: 36,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Initialization Failed',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.errorRed,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.textDarkGray),
                        ),
                        if (onRetry != null) ...[
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: onRetry,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry Initialization'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

