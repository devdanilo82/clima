import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'clima_service.dart';

void main() {
  runApp(const ClimaApp());
}

class ClimaApp extends StatelessWidget {
  const ClimaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clima y Mapa',
      theme: ThemeData.dark().copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyan,
          brightness: Brightness.dark,
        ),
      ),
      home: const ClimaMapaScreen(),
    );
  }
}

class ClimaMapaScreen extends StatefulWidget {
  const ClimaMapaScreen({super.key});

  @override
  State<ClimaMapaScreen> createState() => _ClimaMapaScreenState();
}

class _ClimaMapaScreenState extends State<ClimaMapaScreen> {
  final ClimaService _climaService = ClimaService();
  final MapController _mapController = MapController();

  CiudadClima _ciudadSeleccionada = ClimaService.ciudadesDisponibles.first;
  late Future<ClimaActual> _futureClima;

  @override
  void initState() {
    super.initState();
    _futureClima = _climaService.obtenerClimaPorCiudad(_ciudadSeleccionada);
  }

  void _seleccionarCiudad(CiudadClima ciudad, {bool moverCamara = true}) {
    setState(() {
      _ciudadSeleccionada = ciudad;
      _futureClima = _climaService.obtenerClimaPorCiudad(ciudad);
    });

    if (moverCamara) {
      _mapController.move(LatLng(ciudad.latitud, ciudad.longitud), 7.5);
    }
  }

  void _recargar() {
    setState(() {
      _futureClima = _climaService.obtenerClimaPorCiudad(_ciudadSeleccionada);
    });
  }

  List<_ItemClima> _construirLista(ClimaActual clima) {
    return [
      _ItemClima(
        icono: Icons.thermostat,
        titulo: 'Temperatura actual',
        valor: '${clima.temperatura.toStringAsFixed(1)} °C',
      ),
      _ItemClima(
        icono: Icons.device_thermostat,
        titulo: 'Sensación térmica',
        valor: '${clima.sensacionTermica.toStringAsFixed(1)} °C',
      ),
      _ItemClima(
        icono: Icons.cloud_queue,
        titulo: 'Condición',
        valor: clima.descripcion,
      ),
      _ItemClima(
        icono: Icons.water_drop,
        titulo: 'Humedad relativa',
        valor: '${clima.humedad}%',
      ),
      _ItemClima(
        icono: Icons.air,
        titulo: 'Velocidad del viento',
        valor: '${clima.vientoKmh.toStringAsFixed(1)} km/h',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final puntoActual = LatLng(
      _ciudadSeleccionada.latitud,
      _ciudadSeleccionada.longitud,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clima + Mapa'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Centrar en ciudad',
            onPressed: () => _mapController.move(puntoActual, 8.0),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar clima',
            onPressed: _recargar,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DropdownButtonFormField<CiudadClima>(
              value: _ciudadSeleccionada,
              decoration: const InputDecoration(
                labelText: 'Ciudad en el mapa',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: ClimaService.ciudadesDisponibles
                  .map(
                    (ciudad) => DropdownMenuItem<CiudadClima>(
                      value: ciudad,
                      child: Text(ciudad.nombre),
                    ),
                  )
                  .toList(),
              onChanged: (nuevaCiudad) {
                if (nuevaCiudad != null) {
                  _seleccionarCiudad(nuevaCiudad, moverCamara: true);
                }
              },
            ),
          ),
          SizedBox(
            height: 210,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: puntoActual,
                    initialZoom: 7.5,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.ejemplo.persistencia',
                    ),
                    MarkerLayer(
                      markers: ClimaService.ciudadesDisponibles.map((ciudad) {
                        final activa = ciudad == _ciudadSeleccionada;
                        return Marker(
                          point: LatLng(ciudad.latitud, ciudad.longitud),
                          width: 44,
                          height: 44,
                          child: GestureDetector(
                            onTap: () =>
                                _seleccionarCiudad(ciudad, moverCamara: true),
                            child: Icon(
                              Icons.location_on,
                              size: activa ? 40 : 30,
                              color: activa
                                  ? Colors.cyanAccent
                                  : Colors.redAccent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<ClimaActual>(
              future: _futureClima,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off,
                            size: 40,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No se pudo obtener el clima:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _recargar,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final items = _construirLista(snapshot.data!);

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      dense: true,
                      leading: Icon(item.icono, color: Colors.cyanAccent),
                      title: Text(item.titulo),
                      trailing: Text(
                        item.valor,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemClima {
  final IconData icono;
  final String titulo;
  final String valor;

  const _ItemClima({
    required this.icono,
    required this.titulo,
    required this.valor,
  });
}
