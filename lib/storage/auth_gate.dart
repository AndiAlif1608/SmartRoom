import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../pages/home_page.dart';
import '../pages/login_page.dart'; // sesuaikan path jika berbeda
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
    final user = auth.currentUser;

    if (auth.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (user == null) {
      _loadedUid = null;
      return const LoginPage();
    }

    if (_loadedUid != user.uid) {
      _loadedUid = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final room = context.read<RoomProvider>();
        room.loadLocal(user.uid);
        room.refreshOutdoorWeather();
      });
    }

    return const HomePage();
  }
}
