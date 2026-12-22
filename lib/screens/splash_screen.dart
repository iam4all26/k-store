import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ShellScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.homeGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              Image.asset('assets/images/logo.png', width: 230, height: 230),
              const SizedBox(height: 14),
              const Text(
                'Your Ultimate App Store',
                style: TextStyle(
                  color: Color(0xFFFFC83D),
                  fontSize: 17,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 26),
              const SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
              ),
              const SizedBox(height: 10),
              const Text('Loading your world...',
                  style: TextStyle(color: Color(0xFFD8CFFF))),
              const Spacer(flex: 2),
              const Text('Powered by',
                  style: TextStyle(color: Color(0xFFD8CFFF), fontSize: 12)),
              const Text('Kainuwa',
                  style: TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
