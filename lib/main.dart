import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Rutas4x4',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
        home: const MapaPage(),
      );
}

class MapaPage extends StatefulWidget {
  const MapaPage({super.key});
  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  final _mapa = MapController();
  LatLng _yo = const LatLng(39.437, -0.465); // Torrente
  final List<LatLng> _ruta = [];
  bool _grabando = false;
  double _metros = 0;
  StreamSubscription<Position>? _sub;

  Future<bool> _permiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    return p == LocationPermission.always || p == LocationPermission.whileInUse;
  }

  Future<void> _centrar() async {
    if (!await _permiso()) return;
    final pos = await Geolocator.getCurrentPosition();
    setState(() => _yo = LatLng(pos.latitude, pos.longitude));
    _mapa.move(_yo, 16);
  }

  Future<void> _grabar() async {
    if (_grabando) {
      await _sub?.cancel();
      setState(() => _grabando = false);
      return;
    }
    if (!await _permiso()) return;
    setState(() { _grabando = true; _ruta.clear(); _metros = 0; });
    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 5),
    ).listen((pos) {
      final punto = LatLng(pos.latitude, pos.longitude);
      setState(() {
        if (_ruta.isNotEmpty) {
          _metros += const Distance().as(LengthUnit.Meter, _ruta.last, punto);
        }
        _ruta.add(punto);
        _yo = punto;
      });
      _mapa.move(punto, _mapa.camera.zoom);
    });
  }

  @override
  void dispose() { _sub?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_grabando
          ? 'Grabando: ${(_metros / 1000).toStringAsFixed(2)} km'
          : 'Rutas4x4')),
      body: FlutterMap(
        mapController: _mapa,
        options: MapOptions(initialCenter: _yo, initialZoom: 13),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.pikepm73.rutas4x4',
          ),
          if (_ruta.length > 1)
            PolylineLayer(polylines: [
              Polyline(points: _ruta, strokeWidth: 5, color: Colors.red),
            ]),
          MarkerLayer(markers: [
            Marker(
              point: _yo, width: 40, height: 40,
              child: const Icon(Icons.my_location, color: Colors.blue, size: 36),
            ),
          ]),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'gps', onPressed: _centrar,
            child: const Icon(Icons.gps_fixed),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'rec', onPressed: _grabar,
            backgroundColor: _grabando ? Colors.red : Colors.green,
            icon: Icon(_grabando ? Icons.stop : Icons.fiber_manual_record),
            label: Text(_grabando ? 'Parar' : 'Grabar ruta 4x4'),
          ),
        ],
      ),
    );
  }
}
