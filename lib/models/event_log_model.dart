import 'package:cloud_firestore/cloud_firestore.dart';

class EventLogModel {
  final String id;
  final String uid;
  final String deviceId;
  final String deviceName;
  final String message;
  final double recordedValue;
  final double setPoint;
  final DateTime createdAt;
  final bool isSynced;

  const EventLogModel({
    required this.id,
    required this.uid,
    required this.deviceId,
    required this.deviceName,
    required this.message,
    required this.recordedValue,
    required this.setPoint,
    required this.createdAt,
    this.isSynced = false,
  });

  static DateTime _parseDateTime(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.parse(raw);
    return DateTime.now();
  }

  static bool _parseBool(dynamic raw, {bool fallback = false}) {
    if (raw == null) return fallback;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    return fallback;
  }

  factory EventLogModel.fromJson(Map<String, dynamic> json) {
    return EventLogModel(
      id: (json['id'] ?? '').toString(),
      uid: (json['uid'] ?? '').toString(),
      deviceId: (json['device_id'] ?? json['deviceId'] ?? '').toString(),
      deviceName: (json['device_name'] ?? json['deviceName'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      recordedValue:
          ((json['recorded_value'] ?? json['recordedValue'] ?? 0) as num)
              .toDouble(),
      setPoint: ((json['set_point'] ?? json['setPoint'] ?? 0) as num)
          .toDouble(),
      createdAt: _parseDateTime(json['created_at'] ?? json['createdAt']),
      isSynced: _parseBool(
        json['is_synced'] ?? json['isSynced'],
        fallback: false,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'device_id': deviceId,
        'device_name': deviceName,
        'message': message,
        'recorded_value': recordedValue,
        'set_point': setPoint,
        'created_at': createdAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
      };

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'uid': uid,
        'device_id': deviceId,
        'device_name': deviceName,
        'message': message,
        'recorded_value': recordedValue,
        'set_point': setPoint,
        'created_at': Timestamp.fromDate(createdAt),
        'is_synced': true,
      };

  EventLogModel copyWith({
    String? id,
    String? uid,
    String? deviceId,
    String? deviceName,
    String? message,
    double? recordedValue,
    double? setPoint,
    DateTime? createdAt,
    bool? isSynced,
  }) {
    return EventLogModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      message: message ?? this.message,
      recordedValue: recordedValue ?? this.recordedValue,
      setPoint: setPoint ?? this.setPoint,
      createdAt: createdAt ?? this.createdAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
