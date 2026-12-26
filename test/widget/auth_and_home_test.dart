import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_room/pages/home_page.dart';
import 'package:smart_room/pages/login_page.dart';
import 'package:smart_room/state/auth_provider.dart';
import 'package:smart_room/state/room_provider.dart';

Widget _wrapWithProviders(Widget child, RoomProvider room) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
      ChangeNotifierProvider<RoomProvider>.value(value: room),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('LoginPage menampilkan validasi saat form kosong', (tester) async {
    final room = RoomProvider(firestore: null);
    await tester.pumpWidget(_wrapWithProviders(const LoginPage(), room));

    await tester.tap(find.text('Masuk ke SmartRoom'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
  });

  testWidgets('LoginPage dapat berpindah ke mode Daftar', (tester) async {
    final room = RoomProvider(firestore: null);
    await tester.pumpWidget(_wrapWithProviders(const LoginPage(), room));

    await tester.tap(find.text('Daftar'));
    await tester.pump();

    expect(find.text('Buat Akun'), findsOneWidget);
  });

  testWidgets('HomePage menampilkan pesan sesi jika belum login',
      (tester) async {
    final room = RoomProvider(firestore: null);
    await tester.pumpWidget(_wrapWithProviders(const HomePage(), room));

    expect(find.text('Sesi pengguna tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('HomePage tombol mode gelap dapat ditekan tanpa error',
      (tester) async {
    final room = RoomProvider(firestore: null);
    await tester.pumpWidget(_wrapWithProviders(const HomePage(), room));

    await tester.tap(find.byTooltip('Mode Gelap'));
    await tester.pump();

    expect(room.darkMode, isTrue);
  });
}
