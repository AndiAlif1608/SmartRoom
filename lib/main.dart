import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/firestore_service.dart';
import 'services/messaging_service.dart';
import 'state/auth_provider.dart';
import 'state/room_provider.dart';
import 'storage/auth_gate.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  bool firebaseReady = false;
  RoomProvider? roomProvider;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 10));
    firebaseReady = true;

    roomProvider = RoomProvider(firestore: FirestoreService());
    await roomProvider.loadPreferences().timeout(const Duration(seconds: 5));
  } on TimeoutException catch (e) {
    debugPrint('Startup init timeout: $e');
  } catch (e, stack) {
    debugPrint('Startup init error: $e\n$stack');
  } finally {
    FlutterNativeSplash.remove();
  }

  final resolvedRoomProvider = roomProvider ?? RoomProvider();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<RoomProvider>.value(value: resolvedRoomProvider),
      ],
      child: const SmartRoomApp(),
    ),
  );

  if (firebaseReady) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        MessagingService()
            .init()
            .timeout(const Duration(seconds: 10))
            .catchError((Object e) {
          debugPrint('Messaging init error: $e');
        }),
      );
    });
  }
}

class SmartRoomApp extends StatelessWidget {
  const SmartRoomApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      brightness: brightness,
    );
    final isLight = brightness == Brightness.light;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isLight ? const Color(0xFFF4F7F6) : const Color(0xFF0C1212),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        systemOverlayStyle: isLight
            ? SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: const Color(0xFFF4F7F6),
                systemNavigationBarIconBrightness: Brightness.dark,
              )
            : SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: const Color(0xFF0C1212),
                systemNavigationBarIconBrightness: Brightness.light,
              ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = context.watch<RoomProvider>().darkMode;

    return MaterialApp(
      title: 'SmartRoom',
      debugShowCheckedModeBanner: false,
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: const AuthGate(),
    );
  }
}
