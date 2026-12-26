import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_room/models/device_model.dart';
import 'package:smart_room/pages/event_logs_page.dart';
import 'package:smart_room/pages/home_page.dart';
import 'package:smart_room/pages/login_page.dart';
import 'package:smart_room/state/auth_provider.dart';
import 'package:smart_room/state/room_provider.dart';
import 'package:smart_room/storage/local_db_helper.dart';
import 'package:smart_room/models/event_log_model.dart';


class _FakeLocalDbHelper extends LocalDbHelper {
  final Map<String, DeviceModel> _devices = {};
  final List<EventLogModel> _logs = [];

  @override
  Future<void> upsertDevice(DeviceModel device) async {
    _devices[device.id] = device;
  }

  @override
  Future<List<DeviceModel>> getDevices(String uid) async {
    return _devices.values.where((d) => d.uid == uid).toList();
  }

  @override
  Future<void> insertEventLog(EventLogModel log) async {
    final idx = _logs.indexWhere((e) => e.id == log.id);
    if (idx >= 0) {
      _logs[idx] = log;
    } else {
      _logs.add(log);
    }
  }

  @override
  Future<List<EventLogModel>> getEventLogs(String uid) async {
    return _logs.where((e) => e.uid == uid).toList();
  }
}


Widget _buildTestApp({
  required Widget home,
  required RoomProvider roomProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
      ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: home,
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'set_point': 24.0,
      'use_fahrenheit': false,
      'dark_mode': false,
    });
  });

  testWidgets('1. LoginPage tampil dan validasi form kosong berjalan',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );

    await tester.pumpWidget(_buildTestApp(home: const LoginPage(), roomProvider: room));
    await tester.pumpAndSettle();

    expect(find.text('SmartRoom'), findsOneWidget);
    await tester.tap(find.text('Masuk ke SmartRoom'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. LoginPage dapat berpindah ke mode Daftar lalu kembali',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );

    await tester.pumpWidget(_buildTestApp(home: const LoginPage(), roomProvider: room));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun'), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke SmartRoom'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. LoginPage menerima input email dan password tanpa overflow',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );

    await tester.pumpWidget(_buildTestApp(home: const LoginPage(), roomProvider: room));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(fields, findsAtLeastNWidgets(2));

    await tester.enterText(fields.at(0), 'alif@gmail.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.pumpAndSettle();

    expect(find.text('alif@gmail.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. HomePage menampilkan pesan sesi & toggle mode gelap',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );
    await room.loadPreferences();

    await tester.pumpWidget(_buildTestApp(home: const HomePage(), roomProvider: room));
    await tester.pumpAndSettle();

    expect(find.text('Sesi pengguna tidak ditemukan.'), findsOneWidget);

    await tester.tap(find.byTooltip('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(room.darkMode, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. EventLogsPage dapat dibuka dan dirender tanpa exception',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );

    await tester.pumpWidget(
      _buildTestApp(home: const EventLogsPage(), roomProvider: room),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('6. Alur simulasi pembacaan sensor memicu alert & antrean offline',
      (tester) async {
    final room = RoomProvider(
      localDb: _FakeLocalDbHelper(),
      firestore: null,
    );
    await room.updateSettings(
      setPoint: 26.0,
      useFahrenheit: false,
      darkMode: false,
    );

    final device = DeviceModel(
      id: 'dev-lab-1',
      uid: 'uid-demo',
      name: 'Sensor Lab Utama',
      location: 'Lab Komputer',
      status: 'online',
      lastValue: 22.0,
      unit: '°C',
      automationEnabled: true,
      updatedAt: DateTime(2026, 12, 25),
      isSynced: true,
    );

    await room.recordDeviceReading(device.copyWith(lastValue: 31.0));

    expect(room.devices.first.status, 'alert');
    expect(room.logs.length, 1);
    expect(room.pendingSyncCount, 1);
  });
}
