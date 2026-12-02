import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/auth/phone_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/currency/currency_screen.dart';
import 'screens/deals/deals_screen.dart';
import 'screens/loans/loans_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/projects/projects_screen.dart';
import 'screens/scanner/scanner_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait-up only.
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Dark status bar icons on brand background.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark, // iOS
    ),
  );

  runApp(const SmartRiyalApp());
}

class SmartRiyalApp extends StatelessWidget {
  const SmartRiyalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'Smart Riyal',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark, // Default to dark — brand-forward
        initialRoute: '/splash',
        routes: {
          '/splash': (_) => const SplashScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/phone': (_) => const PhoneScreen(),
          '/otp': (_) => const OtpScreen(),
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/dashboard': (_) => const DashboardScreen(),
          '/scanner': (_) => const ScannerScreen(),
          '/deals': (_) => const DealsScreen(),
          '/settings': (_) => const SettingsScreen(),
          '/projects': (_) => const ProjectsScreen(),
          '/loans': (_) => const LoansScreen(),
          '/currency': (_) => const CurrencyScreen(),
        },
      ),
    );
  }
}
