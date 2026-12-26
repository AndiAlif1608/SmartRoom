import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_room/models/device_model.dart';
import 'package:smart_room/models/event_log_model.dart';
import 'package:smart_room/models/weather_report_model.dart';
import 'package:smart_room/state/room_provider.dart';
import 'package:smart_room/storage/local_db_helper.dart';

class _FakeLocalDbHelper extends LocalDbHelper {
  final Map<String, DeviceModel> _devicesById = {};
  final List<EventLogModel> _logs = [];

  @override
  Future<void> upsertDevice(DeviceModel device) async {
    _devicesById[device.id] = device;
  }

  @override
  Future<List<DeviceModel>> getDevices(String uid) async {
    return _devicesById.values.where((d) => d.uid == uid).toList();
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Models & Serialization', () {
    test('DeviceModel copyWith dan isOn bekerja sesuai status', () {
      final now = DateTime(2026, 12, 25, 12, 0);
      final original = DeviceModel(
        id: 'dev-ac-1',
        uid: 'uid-1',
        name: 'AC Lab',
        location: 'Lab Utama',
        status: 'offline',
        lastValue: 23.5,
        unit: '°C',
        automationEnabled: true,
        updatedAt: now,
        isSynced: true,
      );

      final turnedOn = original.copyWith(status: 'online', isSynced: false);
      expect(turnedOn.id, original.id);
      expect(turnedOn.name, original.name);
      expect(turnedOn.lastValue, 23.5);
      expect(original.isOn, isFalse);
      expect(turnedOn.isOn, isTrue);
      expect(turnedOn.isSynced, isFalse);
    });

    test('EventLogModel copyWith mengubah status isSynced', () {
      final log = EventLogModel(
        id: 'log-1',
        uid: 'uid-1',
        deviceId: 'dev-ac',
        deviceName: 'AC Lab',
        message: 'Overheat',
        recordedValue: 32.0,
        setPoint: 27.0,
        createdAt: DateTime(2026, 12, 25),
        isSynced: false,
      );

      final synced = log.copyWith(isSynced: true);
      expect(synced.isSynced, isTrue);
      expect(synced.id, 'log-1');
    });

    test('WeatherReportModel fallback saat field current kosong', () {
      final report = WeatherReportModel.fromJson({
        'latitude': -4.0,
        'longitude': 119.6,
        'temperature_c': 28.4,
      });

      expect(report.temperatureC, 28.4);
      expect(report.toJson()['latitude'], -4.0);
    });
  });

  group('RoomProvider Alert & Sync Logic', () {
    test('recordDeviceReading mengubah status jadi alert dan menambah log',
        () async {
      final fakeDb = _FakeLocalDbHelper();
      final provider = RoomProvider(localDb: fakeDb, firestore: null);
      await provider.updateSettings(
        setPoint: 26.0,
        useFahrenheit: false,
        darkMode: false,
      );

      final device = DeviceModel(
        id: 'dev-ac',
        uid: 'uid-1',
        name: 'AC Lab',
        location: 'Lab Utama',
        status: 'online',
        lastValue: 20.0,
        unit: '°C',
        automationEnabled: true,
        updatedAt: DateTime(2026, 12, 25),
        isSynced: true,
      );

      await provider.recordDeviceReading(device.copyWith(lastValue: 31.5));

      expect(provider.devices.first.status, 'alert');
      expect(provider.logs.length, 1);
      expect(provider.pendingSyncCount, 1);
      expect((await fakeDb.getEventLogs('uid-1')).length, 1);
    });

    test('recordDeviceReading tetap online jika suhu di bawah set point',
        () async {
      final fakeDb = _FakeLocalDbHelper();
      final provider = RoomProvider(localDb: fakeDb, firestore: null);
      await provider.updateSettings(
        setPoint: 28.0,
        useFahrenheit: false,
        darkMode: false,
      );

      final device = DeviceModel(
        id: 'dev-ac',
        uid: 'uid-1',
        name: 'AC Lab',
        location: 'Lab Utama',
        status: 'online',
        lastValue: 20.0,
        unit: '°C',
        automationEnabled: true,
        updatedAt: DateTime(2026, 12, 25),
        isSynced: true,
      );

      await provider.recordDeviceReading(device.copyWith(lastValue: 24.0));

      expect(provider.devices.first.status, 'online');
      expect(provider.logs, isEmpty);
      expect(provider.pendingSyncCount, 0);
    });
  });
}
