import 'package:flutter/material.dart';
import '../main.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future _initApp() async {
    await Future.delayed(const Duration(milliseconds: 700));
    await _authService.getCurrentUser();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRouting.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: const Icon(
                Icons.layers_outlined,
                size: 44,
                color: AppTheme.accentGold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'PcGameBlok',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Discover, collect, track your PC games.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppTheme.accentGold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}