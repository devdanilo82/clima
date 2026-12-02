import 'dart:convert';

import 'package:http/http.dart' as http;

class CiudadClima {
  final String nombre;
  final double latitud;
  final double longitud;

  const CiudadClima({
    required this.nombre,
    required this.latitud,
    required this.longitud,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CiudadClima &&
          runtimeType == other.runtimeType &&
          nombre == other.nombre;

  @override
  int get hashCode => nombre.hashCode;
}

class ClimaActual {
  final double temperatura;
  final double sensacionTermica;
  final double vientoKmh;
  final int humedad;
  final String descripcion;

  ClimaActual({
    required this.temperatura,
    required this.sensacionTermica,
    required this.vientoKmh,
    required this.humedad,
    required this.descripcion,
  });

  factory ClimaActual.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final code = (current['weather_code'] as num?)?.toInt() ?? 0;

    return ClimaActual(
      temperatura: (current['temperature_2m'] as num).toDouble(),
      sensacionTermica: (current['apparent_temperature'] as num).toDouble(),
      vientoKmh: (current['wind_speed_10m'] as num).toDouble(),
      humedad: (current['relative_humidity_2m'] as num).toInt(),
      descripcion: _interpretarCodigo(code),
    );
  }

  static String _interpretarCodigo(int code) {
    if (code == 0) return 'Despejado';
    if (code <= 3) return 'Parcialmente nublado';
    if (code == 45 || code == 48) return 'Niebla';
    if (code >= 51 && code <= 67) return 'Llovizna / Lluvia';
    if (code >= 71 && code <= 77) return 'Nieve';
    if (code >= 80 && code <= 82) return 'Chubascos';
    if (code >= 95) return 'Tormenta eléctrica';
    return 'Condición variable ($code)';
  }
}

class ClimaService {
  static const List<CiudadClima> ciudadesDisponibles = [
    CiudadClima(
      nombre: 'Cuauhtémoc, Chih.',
      latitud: 28.4064,
      longitud: -106.8633,
    ),
    CiudadClima(
      nombre: 'Chihuahua, Chih.',
      latitud: 28.6353,
      longitud: -106.0889,
    ),
    CiudadClima(
      nombre: 'Ciudad de México',
      latitud: 19.4326,
      longitud: -99.1332,
    ),
    CiudadClima(
      nombre: 'Monterrey, N.L.',
      latitud: 25.6866,
      longitud: -100.3161,
    ),
    CiudadClima(
      nombre: 'Guadalajara, Jal.',
      latitud: 20.6597,
      longitud: -103.3496,
    ),
  ];

  Future<ClimaActual> obtenerClimaPorCiudad(CiudadClima ciudad) async {
    return obtenerClima(latitud: ciudad.latitud, longitud: ciudad.longitud);
  }

  Future<ClimaActual> obtenerClima({
    double latitud = 28.4064,
    double longitud = -106.8633,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitud.toString(),
      'longitude': longitud.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'timezone': 'auto',
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'Error al consultar el clima (HTTP ${response.statusCode})',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return ClimaActual.fromJson(data);
  }
}
