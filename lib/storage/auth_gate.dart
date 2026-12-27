import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../pages/home_page.dart';
import '../pages/login_page.dart';
import '../state/auth_provider.dart';
import '../state/room_provider.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _loadedUid;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final room = context.read<RoomProvider>();
    final darkMode = context.watch<RoomProvider>().darkMode;
    final user = auth.currentUser;

    if (auth.isLoading) {
      return Scaffold(
        backgroundColor:
            darkMode ? const Color(0xFF0C1212) : const Color(0xFFF4F7F6),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF0F766E)),
        ),
      );
    }

    if (user == null) {
      _loadedUid = null;
      return const LoginPage();
    }

    final uid = user.uid;
    if (_loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        room.loadLocal(uid);
        room.refreshOutdoorWeather();
      });
    }

    return HomePage();
  }
}
