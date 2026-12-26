import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/room_provider.dart';
import '../storage/auth_gate.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AuthGate(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<RoomProvider>().darkMode;
    final bgColor = isDark ? const Color(0xFF0C1212) : const Color(0xFFF4F7F6);
    final titleColor =
        isDark ? const Color(0xFF14B8A6) : const Color(0xFF0F766E);
    final subtitleColor =
        isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0D9488);
    final footerColor =
        isDark ? Colors.white.withValues(alpha: 0.35) : Colors.black38;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 220,
                        maxHeight: 180,
                      ),
                      child: Image.asset(
                        'assets/images/splash.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.home_work_rounded,
                          size: 96,
                          color: titleColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'SmartRoom',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kontrol & Otomasi Ruangan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hub_outlined, size: 16, color: footerColor),
                  const SizedBox(width: 8),
                  Text(
                    'Powered by SmartRoom IoT',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 0.3,
                      color: footerColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.memory_outlined, size: 16, color: footerColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
