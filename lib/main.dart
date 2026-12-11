import 'package:flutter/material.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/core/app_theme.dart';
import 'package:workdo/views/admin/admin_hq_view.dart';
import 'package:workdo/views/customer/customer_root_view.dart';
import 'package:workdo/views/partner/partner_dashboard_view.dart';
import 'package:workdo/widgets/role_switcher_bar.dart';

// Top-level aliases for backward compatibility
ValueNotifier<bool> get isDarkModeNotifier => AppState.isDarkModeNotifier;
ValueNotifier<String> get currentLocationNotifier => AppState.currentLocationNotifier;

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFFFAF7F2),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF2ECE1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.refresh_rounded, size: 40, color: Color(0xFFD96B43)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'WorkDo Super-App',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF231F1E)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Click Karo, WorkDo Karo!',
                  style: TextStyle(fontSize: 13, color: Color(0xFF787067), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  runApp(const WorkDoApp());
}

/// Root Application Widget for WorkDo Super-App
class WorkDoApp extends StatelessWidget {
  const WorkDoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppState.isDarkModeNotifier,
      builder: (context, isDark, child) {
        return MaterialApp(
          title: 'WorkDo • Click Karo, WorkDo Karo!',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const AppShellScreen(),
        );
      },
    );
  }
}

/// App Shell hosting active role view and persistent floating Role Switcher Bar
class AppShellScreen extends StatelessWidget {
  const AppShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppRole>(
      valueListenable: AppState.currentRoleNotifier,
      builder: (context, currentRole, child) {
        Widget activeView;
        switch (currentRole) {
          case AppRole.customer:
            activeView = const CustomerRootView();
            break;
          case AppRole.partner:
            activeView = const PartnerDashboardView();
            break;
          case AppRole.admin:
            activeView = const AdminHqView();
            break;
        }

        return Scaffold(
          body: Stack(
            children: [
              // Active Role View
              activeView,

              // Persistent Floating Role Switcher Bar (1-Tap tester across roles)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: const SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: RoleSwitcherBar(),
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