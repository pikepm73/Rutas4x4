import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MiApp());

class MiApp extends StatelessWidget {
  const MiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Rutas 4x4',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const PantallaMapa());
}

class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});
  @override
  State<PantallaMapa> createState() => _Estado();
}

class _Estado extends State<PantallaMapa> {
  final _mapa = MapController();
  LatLng _yo = const LatLng(39.437, -0.465);
  final List<LatLng> _ruta = [];
  List<LatLng> _guardada = [];
  List<dynamic> _rutas = [];
  bool _grabando = false;
  double _metros = 0;
  StreamSubscription<Position>? _sub;

  @override
  void initState() {
    super.initState();
    _cargar();
    _ubicar();
  }

  Future<void> _cargar() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _rutas = jsonDecode(p.getString('rutas') ?? '[]'));
  }

  Future<void> _disco() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('rutas', jsonEncode(_rutas));
  }

  Future<bool> _permiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return p == LocationPermission.always ||
        p == LocationPermission.whileInUse;
  }

  Future<void> _ubicar() async {
    if (!await _permiso()) return;
    final pos = await Geolocator.getCurrentPosition();
    setState(() => _yo = LatLng(pos.latitude, pos.longitude));
    _mapa.move(_yo, 15);
  }

  Future<void> _grabar() async {
    if (_grabando) {
      await _sub?.cancel();
      setState(() => _grabando = false);
      if (_ruta.length > 1) _pedirNombre();
      return;
    }
    if (!await _permiso()) return;
    setState(() {
      _ruta.clear();
      _guardada = [];
      _metros = 0;
      _grabando = true;
    });
    _sub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.best, distanceFilter: 5))
        .listen((pos) {
      final punto = LatLng(pos.latitude, pos.longitude);
      setState(() {
        if (_ruta.isNotEmpty) {
          _metros +=
              const Distance().as(LengthUnit.Meter, _ruta.last, punto);
        }
        _ruta.add(punto);
        _yo = punto;
      });
      _mapa.move(punto, _mapa.camera.zoom);
    });
  }

  Future<void> _pedirNombre() async {
    final hoy = DateTime.now();
    final control =
        TextEditingController(text: 'Ruta ${hoy.day}/${hoy.month}');
    final nombre = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Guardar ruta'),
                content: TextField(
                    controller: control,
                    decoration:
                        const InputDecoration(labelText: 'Nombre')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Descartar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, control.text),
                      child: const Text('Guardar')),
                ]));
    if (nombre == null || nombre.trim().isEmpty) return;
    setState(() => _rutas.add({
          'nombre': nombre.trim(),
          'metros': _metros,
          'puntos': _ruta.map((p) => [p.latitude, p.longitude]).toList(),
        }));
    await _disco();
  }

  void _verRutas() {
    showModalBottomSheet(
        context: context,
        builder: (c) => _rutas.isEmpty
        ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Todavia no tienes rutas guardadas.'))
            : ListView.builder(
                shrinkWrap: true,
                itemCount: _rutas.length,
                itemBuilder: (c, i) {
                  final r = _rutas[i];
                  return ListTile(
                    leading: const Icon(Icons.route),
                    title: Text(r['nombre']),
                    subtitle: Text(
                        '${((r['metros'] as num) / 1000).toStringAsFixed(2)} km'),
                    trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          setState(() => _rutas.removeAt(i));
                          await _disco();
                          if (c.mounted) Navigator.pop(c);
                        }),
                    onTap: () {
                      setState(() {
                        _guardada = (r['puntos'] as List)
                            .map((p) => LatLng((p[0] as num).toDouble(),
                                (p[1] as num).toDouble()))
                            .toList();
                        _ruta.clear();
                        _metros = (r['metros'] as num).toDouble();
                      });
                      Navigator.pop(c);
                      if (_guardada.isNotEmpty) {
                        _mapa.move(_guardada.first, 14);
                      }
                    },
                  );
                }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rutas 4x4'), actions: [
        IconButton(
            icon: const Icon(Icons.folder_open), onPressed: _verRutas)
      ]),
      body: FlutterMap(
          mapController: _mapa,
          options: MapOptions(initialCenter: _yo, initialZoom: 15),
          children: [
            TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.pikepm73.rutas4x4'),
            if (_guardada.length > 1)
              PolylineLayer(polylines: [
                Polyline(points: _guardada, strokeWidth: 5, color: Colors.blue)
              ]),
            if (_ruta.length > 1)
              PolylineLayer(polylines: [
                Polyline(points: _ruta, strokeWidth: 5, color: Colors.red)
              ]),
            MarkerLayer(markers: [
              Marker(
                  point: _yo,
                  width: 40,
                  height: 40,
                  child: const Icon(Icons.my_location,
                      color: Colors.blue, size: 36))
            ]),
          ]),
      bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
                child: Text('${(_metros / 1000).toStringAsFixed(2)} km',
                    style: const TextStyle(fontSize: 20))),
            FilledButton.icon(
                onPressed: _grabar,
                icon: Icon(_grabando ? Icons.stop : Icons.play_arrow),
                label: Text(_grabando ? 'Parar' : 'Grabar ruta 4x4')),
          ])),
    );
  }
}