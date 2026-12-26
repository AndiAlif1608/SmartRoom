import 'package:cloud_firestore/cloud_firestore.dart';

class DeviceModel {
  final String id;
  final String uid;
  final String name;
  final String location;
  final double lastValue;
  final String unit;
  final String status; // 'online', 'offline', 'alert'
  final bool automationEnabled;
  final DateTime updatedAt;
  final bool isSynced;

  const DeviceModel({
    required this.id,
    required this.uid,
    required this.name,
    required this.location,
    required this.lastValue,
    this.unit = '°C',
    this.status = 'online',
    this.automationEnabled = true,
    required this.updatedAt,
    this.isSynced = false,
  });

  bool get isOn => status == 'online' || status == 'alert';

  double get targetTemp => lastValue;

  String get type => location;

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

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: (json['id'] ?? '').toString(),
      uid: (json['uid'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      lastValue: ((json['last_value'] ?? 0) as num).toDouble(),
      unit: json['unit'] as String? ?? '°C',
      status: json['status'] as String? ?? 'online',
      automationEnabled: _parseBool(
        json['automation_enabled'],
        fallback: true,
      ),
      updatedAt: _parseDateTime(json['updated_at']),
      isSynced: _parseBool(json['is_synced'], fallback: false),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'name': name,
        'location': location,
        'last_value': lastValue,
        'unit': unit,
        'status': status,
        'automation_enabled': automationEnabled ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
      };

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'uid': uid,
        'name': name,
        'location': location,
        'last_value': lastValue,
        'unit': unit,
        'status': status,
        'automation_enabled': automationEnabled,
        'updated_at': Timestamp.fromDate(updatedAt),
        'is_synced': true,
      };

  DeviceModel copyWith({
    String? id,
    String? uid,
    String? name,
    String? location,
    double? lastValue,
    String? unit,
    String? status,
    bool? automationEnabled,
    DateTime? updatedAt,
    bool? isSynced,
  }) {
    return DeviceModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      location: location ?? this.location,
      lastValue: lastValue ?? this.lastValue,
      unit: unit ?? this.unit,
      status: status ?? this.status,
      automationEnabled: automationEnabled ?? this.automationEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
