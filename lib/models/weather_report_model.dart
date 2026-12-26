class WeatherReportModel {
  const WeatherReportModel({
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.fetchedAt,
    this.note = '',
  });

  final double latitude;
  final double longitude;
  final double temperatureC;
  final DateTime fetchedAt;
  final String note;

  factory WeatherReportModel.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>?;
    final rawTemp = current?['temperature_2m'] ?? json['temperature_c'] ?? 0;
    return WeatherReportModel(
      latitude: (json['latitude'] as num? ?? 0).toDouble(),
      longitude: (json['longitude'] as num? ?? 0).toDouble(),
      temperatureC: (rawTemp as num).toDouble(),
      fetchedAt: DateTime.tryParse(json['fetched_at']?.toString() ?? '') ??
          DateTime.now(),
      note: json['note']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'temperature_c': temperatureC,
        'fetched_at': fetchedAt.toIso8601String(),
        'note': note,
      };
}
