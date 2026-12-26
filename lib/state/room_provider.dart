import 'package:flutter/foundation.dart';
import '../models/device_model.dart';
import '../models/event_log_model.dart';
import '../services/firestore_service.dart';
import '../services/weather_api_service.dart';
import '../storage/local_db_helper.dart';
import '../storage/prefs_helper.dart';

class RoomProvider extends ChangeNotifier {
  RoomProvider({
    LocalDbHelper? localDb,
    PrefsHelper? prefs,
    WeatherApiService? weatherApi,
    FirestoreService? firestore,
  })  : _localDb = localDb ?? LocalDbHelper(),
        _prefs = prefs ?? PrefsHelper(),
        _weatherApi = weatherApi ?? WeatherApiService(),
        _firestore = firestore;

  final LocalDbHelper _localDb;
  final PrefsHelper _prefs;
  final WeatherApiService _weatherApi;
  final FirestoreService? _firestore;

  bool _disposed = false;
  List<DeviceModel> _devices = [];
  List<EventLogModel> _logs = [];
  double _setPoint = 28.0;
  bool _useFahrenheit = false;
  bool _darkMode = false;
  double? _outdoorTemp;
  String? _weatherError;

  List<DeviceModel> get devices => List.unmodifiable(_devices);
  List<EventLogModel> get logs => List.unmodifiable(_logs);
  double get setPoint => _setPoint;
  bool get useFahrenheit => _useFahrenheit;
  bool get darkMode => _darkMode;
  double? get outdoorTemp => _outdoorTemp;
  String? get weatherError => _weatherError;
  int get pendingSyncCount => _logs.where((e) => !e.isSynced).length;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Stream<List<DeviceModel>> watchDevices(String uid) {
    final firestore = _firestore;
    if (firestore == null) return const Stream.empty();
    return firestore.watchDevices(uid);
  }

  Stream<List<EventLogModel>> watchEventLogs(String uid) {
    final firestore = _firestore;
    if (firestore == null) return const Stream.empty();
    return firestore.watchEventLogs(uid);
  }

  Future<void> loadPreferences() async {
    _setPoint = await _prefs.getSetPoint();
    _useFahrenheit = await _prefs.getUseFahrenheit();
    _darkMode = await _prefs.getDarkMode();
    _safeNotify();
  }

  Future<void> loadLocal(String uid) async {
    _devices = await _localDb.getDevices(uid);
    _logs = await _localDb.getEventLogs(uid);
    _safeNotify();
  }

  Future<void> updateSettings({
    required double setPoint,
    required bool useFahrenheit,
    required bool darkMode,
  }) async {
    _setPoint = setPoint;
    _useFahrenheit = useFahrenheit;
    _darkMode = darkMode;
    await _prefs.saveSettings(
      setPoint: setPoint,
      useFahrenheit: useFahrenheit,
      darkMode: darkMode,
    );
    _safeNotify();
  }

  Future<void> updateRoomSetPoint(String uid, double targetTemp) async {
    await updateSettings(
      setPoint: targetTemp,
      useFahrenheit: _useFahrenheit,
      darkMode: _darkMode,
    );
  }

  Future<void> refreshOutdoorWeather({
    double latitude = -4.0135,
    double longitude = 119.6255,
  }) async {
    _weatherError = null;
    try {
      _outdoorTemp = await _weatherApi.fetchOutdoorTemperature(
        latitude: latitude,
        longitude: longitude,
      );
    } catch (e) {
      _weatherError = e.toString();
    }
    _safeNotify();
  }

  Future<void> toggleDevice(DeviceModel device, bool isOn) async {
    final nextDevice = device.copyWith(
      status: isOn ? 'online' : 'offline',
      updatedAt: DateTime.now(),
      isSynced: false,
    );
    await _localDb.upsertDevice(nextDevice);
    await _firestore?.upsertDevice(nextDevice);

    final idx = _devices.indexWhere((d) => d.id == nextDevice.id);
    if (idx >= 0) {
      _devices[idx] = nextDevice;
    } else {
      _devices.insert(0, nextDevice);
    }
    _safeNotify();
  }

  Future<void> deleteDevice(String uid, String deviceId) async {
    await _firestore?.deleteDevice(uid, deviceId);
    _devices.removeWhere((d) => d.id == deviceId && d.uid == uid);
    _safeNotify();
  }

  Future<int> syncPendingLogs(String uid) async {
    final firestore = _firestore;
    if (firestore == null) return 0;

    final drafts = _logs.where((e) => !e.isSynced && e.uid == uid).toList();
    if (drafts.isEmpty) return 0;

    final syncedCount = await firestore.syncUnsyncedLogs(drafts);
    final syncedIds = drafts.map((e) => e.id).toSet();

    _logs = _logs
        .map((e) => syncedIds.contains(e.id) ? e.copyWith(isSynced: true) : e)
        .toList();
    for (final log in _logs.where((e) => syncedIds.contains(e.id))) {
      await _localDb.insertEventLog(log);
    }
    _safeNotify();
    return syncedCount;
  }

  Future<void> recordDeviceReading(DeviceModel updated) async {
    final isAlert = updated.automationEnabled && updated.lastValue > _setPoint;
    final nextDevice = updated.copyWith(
      status: isAlert ? 'alert' : 'online',
      updatedAt: DateTime.now(),
      isSynced: false,
    );

    await _localDb.upsertDevice(nextDevice);
    final idx = _devices.indexWhere((d) => d.id == nextDevice.id);
    if (idx >= 0) {
      _devices[idx] = nextDevice;
    } else {
      _devices.insert(0, nextDevice);
    }

    if (isAlert) {
      final log = EventLogModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        uid: nextDevice.uid,
        deviceId: nextDevice.id,
        deviceName: nextDevice.name,
        message: 'Suhu melampaui set point ($_setPoint°C)',
        recordedValue: nextDevice.lastValue,
        setPoint: _setPoint,
        createdAt: DateTime.now(),
        isSynced: false,
      );
      await _localDb.insertEventLog(log);
      _logs.insert(0, log);
    }

    _safeNotify();
  }
}
