import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/weather_report_model.dart';

class WeatherApiService {
  WeatherApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// Request GET: Open-Meteo suhu luar ruangan sebagai pembanding.
  Future<WeatherReportModel> fetchOutdoorReport({
    double latitude = -4.0135,
    double longitude = 119.6255,
  }) async {
    final uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'current': 'temperature_2m',
      },
    );

    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Open-Meteo gagal (${response.statusCode})',
        uri,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return WeatherReportModel.fromJson({
      ...decoded,
      'latitude': latitude,
      'longitude': longitude,
      'fetched_at': DateTime.now().toIso8601String(),
    });
  }

  /// Kompatibilitas RoomProvider: mengembalikan suhu luar ruangan (°C).
  Future<double> fetchOutdoorTemperature({
    double latitude = -4.0135,
    double longitude = 119.6255,
  }) async {
    final report = await fetchOutdoorReport(
      latitude: latitude,
      longitude: longitude,
    );
    return report.temperatureC;
  }

  /// Operasi tulis (POST): kirim log telemetri ke endpoint simulasi cadangan.
  Future<bool> publishTelemetryReport(WeatherReportModel report) async {
    final uri = Uri.parse('https://jsonplaceholder.typicode.com/posts');
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(report.toJson()),
        )
        .timeout(timeout);

    return response.statusCode >= 200 && response.statusCode < 300;
  }
}
