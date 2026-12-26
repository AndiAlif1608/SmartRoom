import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/device_model.dart';
import '../models/event_log_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? db}) : _db = db;

  final FirebaseFirestore? _db;

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;

  CollectionReference<DeviceModel> _devicesRef(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('devices')
      .withConverter<DeviceModel>(
        fromFirestore: (snap, _) {
          final data = Map<String, dynamic>.from(snap.data() ?? {});
          data['id'] = snap.id;
          data['uid'] = uid;
          data['is_synced'] = true;
          return DeviceModel.fromJson(data);
        },
        toFirestore: (device, _) {
          final map = Map<String, dynamic>.from(device.toMap());
          map['is_synced'] = 1;
          return map;
        },
      );

  CollectionReference<EventLogModel> _logsRef(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('event_logs')
      .withConverter<EventLogModel>(
        fromFirestore: (snap, _) {
          final data = Map<String, dynamic>.from(snap.data() ?? {});
          data['id'] = snap.id;
          data['uid'] = uid;
          data['is_synced'] = true;
          return EventLogModel.fromJson(data);
        },
        toFirestore: (log, _) {
          final map = Map<String, dynamic>.from(log.toMap());
          map['is_synced'] = 1;
          return map;
        },
      );

  Stream<List<DeviceModel>> watchDevices(String uid) {
    return _devicesRef(uid)
        .orderBy('updated_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  Future<void> upsertDevice(DeviceModel device) async {
    final syncedDevice = device.copyWith(isSynced: true);
    await _devicesRef(device.uid)
        .doc(device.id)
        .set(syncedDevice, SetOptions(merge: true));
  }

  Future<void> deleteDevice(String uid, String deviceId) async {
    await _devicesRef(uid).doc(deviceId).delete();
  }

  Stream<List<EventLogModel>> watchEventLogs(String uid) {
    return _logsRef(uid)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  Future<int> syncUnsyncedLogs(List<EventLogModel> drafts) async {
    if (drafts.isEmpty) return 0;
    final batch = _firestore.batch();
    for (final log in drafts) {
      final map = Map<String, dynamic>.from(log.toMap());
      map['is_synced'] = 1;
      final rawDocRef = _firestore
          .collection('users')
          .doc(log.uid)
          .collection('event_logs')
          .doc(log.id);
      batch.set(rawDocRef, map, SetOptions(merge: true));
    }
    await batch.commit();
    return drafts.length;
  }
}
