import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_room/models/device_model.dart';
import 'package:smart_room/models/weather_report_model.dart';
import 'package:smart_room/state/room_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WeatherReportModel', () {
    test('fromJson dan toJson mempertahankan suhu dan koordinat', () {
      final report = WeatherReportModel.fromJson({
        'latitude': -4.0135,
        'longitude': 119.6255,
        'current': {'temperature_2m': 27.5},
        'fetched_at': '2026-12-25T10:00:00.000Z',
        'note': 'parepare',
      });

      expect(report.temperatureC, 27.5);
      expect(report.toJson()['temperature_c'], 27.5);
      expect(report.toJson()['note'], 'parepare');
    });
  });

  group('RoomProvider state & alert logic', () {
    test('updateSettings memperbarui setPoint dan darkMode', () async {
      final provider = RoomProvider(firestore: null);

      await provider.updateSettings(
        setPoint: 25.0,
        useFahrenheit: true,
        darkMode: true,
      );

      expect(provider.setPoint, 25.0);
      expect(provider.useFahrenheit, isTrue);
      expect(provider.darkMode, isTrue);
    });

    test('DeviceModel copyWith menjaga id dan uid', () {
      final now = DateTime(2026, 12, 25);
      final device = DeviceModel(
        id: 'dev-1',
        uid: 'user-1',
        name: 'AC Lab',
        location: 'Lab Utama',
        status: 'offline',
        lastValue: 24.0,
        unit: '°C',
        automationEnabled: true,
        updatedAt: now,
        isSynced: true,
      );

      final updated = device.copyWith(status: 'online', isSynced: false);
      expect(updated.id, 'dev-1');
      expect(updated.uid, 'user-1');
      expect(updated.isOn, isTrue);
      expect(updated.isSynced, isFalse);
    });
  });
}
