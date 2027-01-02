import 'dart:ui' as ui;
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'mapa_offline.dart';
import 'capas_mapa.dart';
import 'zbe.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
List _desvios(dynamic a,dynamic b){
 var out=[];
 for(var p in zbePoligonos){
  var xs=p.map((c)=>c[0]).toList()..sort(); var ys=p.map((c)=>c[1]).toList()..sort();
  if(xs.last-xs.first+ys.last-ys.first<0.08) continue;
  var cruza=false;
  for(var t=0.0;t<=1;t+=0.005){var x=a.longitude+(b.longitude-a.longitude)*t;var y=a.latitude+(b.latitude-a.latitude)*t;if(x>xs.first&&x<xs.last&&y>ys.first&&y<ys.last){cruza=true;break;}}
  if(!cruza) continue;
  bool dentro(dynamic q)=>q.longitude>xs.first&&q.longitude<xs.last&&q.latitude>ys.first&&q.latitude<ys.last;
  if(dentro(a)||dentro(b)) continue;
  var cx=(xs.first+xs.last)/2, cy=(ys.first+ys.last)/2;
  var cand=[[cy,xs.first-0.05],[cy,xs.last+0.05],[ys.first-0.05,cx],[ys.last+0.05,cx]];
  cand.sort((u,v){double d(w)=>(w[0]-a.latitude)*(w[0]-a.latitude)+(w[1]-a.longitude)*(w[1]-a.longitude)+(w[0]-b.latitude)*(w[0]-b.latitude)+(w[1]-b.longitude)*(w[1]-b.longitude);return d(u).compareTo(d(v));});
  out.add(cand.first);
 }
 out.sort((u,v)=>((u[0]-a.latitude).abs()+(u[1]-a.longitude).abs()).compareTo((v[0]-a.latitude).abs()+(v[1]-a.longitude).abs()));
 return out;
}

String _nogos(dynamic a,dynamic b){var r=<String>[];for(var p in zbePoligonos){double x=0,y=0;for(var q in p){x+=q[0];y+=q[1];}x/=p.length;y/=p.length;if(x<(a.longitude<b.longitude?a.longitude:b.longitude)-0.5||x>(a.longitude>b.longitude?a.longitude:b.longitude)+0.5||y<(a.latitude<b.latitude?a.latitude:b.latitude)-0.5||y>(a.latitude>b.latitude?a.latitude:b.latitude)+0.5)continue;double m=0;for(var q in p){var d=(q[0]-x).abs()*85000;if(d>m)m=d;d=(q[1]-y).abs()*111000;if(d>m)m=d;}r.add('$x,$y,${m.round()}');}return r.join('|');}
void main() { WidgetsFlutterBinding.ensureInitialized(); SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky); runApp(const MiApp()); }

class MiApp extends StatelessWidget {
  const MiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Rutas 4x4',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: const Color(0xFF6B7F3E), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFF14180F), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF2E3B1F), foregroundColor: Color(0xFFE8E3C8)), floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: Color(0xFF556B2F), foregroundColor: Color(0xFFF2EED8))),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(0.85)), child: child!), home: const PantallaMapa());
}


final _zbeCajas=zbePoligonos.map((p){var a=p[0][0],b=p[0][0],c=p[0][1],d=p[0][1];for(final q in p){if(q[0]<a)a=q[0];if(q[0]>b)b=q[0];if(q[1]<c)c=q[1];if(q[1]>d)d=q[1];}return [a,b,c,d];}).toList();
bool _cruzaZbe(List<LatLng> r){final paso=r.length>500?r.length~/500:1;for(var i=0;i<r.length;i+=paso){final x=r[i].longitude,y=r[i].latitude;for(var j=0;j<zbePoligonos.length;j++){final c=_zbeCajas[j];if(x<c[0]||x>c[1]||y<c[2]||y>c[3])continue;var dentro=false;final p=zbePoligonos[j];for(var k=0,l=p.length-1;k<p.length;l=k++){final xi=p[k][0],yi=p[k][1],xj=p[l][0],yj=p[l][1];if((yi>y)!=(yj>y)&&x<(xj-xi)*(y-yi)/(yj-yi)+xi)dentro=!dentro;}if(dentro)return true;}}return false;}


void mostrarAyuda(BuildContext context){
const t="XploraGPX sirve para crear, grabar, seguir, guardar e intercambiar rutas en formato GPX.\n\n"
"CREAR UNA RUTA\nToca el mapa para marcar puntos. Con el boton de ruta se calculan las opciones: rapida, corta y sin autovia, con km y tiempo. Toca una opcion para elegirla. Si lleva ⚠, esa ruta cruza una Zona de Bajas Emisiones.\n\n"
"GRABAR Y SEGUIR\n▶ empieza a grabar tu recorrido o a seguir la ruta elegida. ⏹ para. La app avisa si te sales de la ruta.\n\n"
"BOTONES DEL MAPA\n◎ Mi ubicacion: centra el mapa en ti.\n🧭 Navegacion: orienta y sigue tu posicion.\nCapas: cambia el tipo de mapa.\n📍 Marca un punto en el mapa.\n☁ / ☁ tachada: mapa offline descargado o sin descargar. Descargalo antes de salir sin cobertura.\n\n"
"GUARDAR Y COMPARTIR\n📁 Rutas guardadas: abre, sigue o borra con 🗑 una ruta.\n⋮ Guardar: guarda la ruta actual con nombre.\n⋮ Exportar GPX / Compartir: envia el archivo .gpx por WhatsApp u otra app.\nImportar GPX: abre un .gpx que te hayan pasado.\n\n"
"OTROS\n⋮ Reiniciar: limpia el mapa y empieza de cero.\nDescartar: cancela lo que estabas haciendo sin guardar.\n\n"
"Consejo: acepta el permiso de ubicacion y, para grabar, deja el GPS activado.";
showDialog(context:context,builder:(c)=>AlertDialog(title:const Text('Ayuda'),content:const SingleChildScrollView(child:Text(t)),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cerrar'))]));
}

class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});
  @override
  State<PantallaMapa> createState() => _Estado();
}

class _Estado extends State<PantallaMapa> {
  bool _usarOffline = false;
  String _mapaBase = 'osm';
  Set<String> _capasActivas = {};
  final _mapa = MapController();
  LatLng _yo = const LatLng(39.437, -0.465);
  List<LatLng> _ruta = [];
  List<List<LatLng>> _opciones = [];
  List<double> _kms = [];
  List<String> _etiquetas = [];
  List<double> _mins = [];
  List<LatLng> _guardada = [];
  List<dynamic> _rutas = [];
  bool _grabando = false;
  dynamic _provOffline;
  String _mensajeMapa = '';
  bool _siguiendo = false;
  double _metros = 0;
  double _aRuta = 0;
  double _rumbo = 0;
  bool _avisado = false;
  double _hecho = 0;
  StreamSubscription<Position>? _sub;

  @override
  void initState() {
    super.initState();
    _prepararMapa();
    const canal=MethodChannel('rutas4x4/gpx');
    canal.setMethodCallHandler((c) async { if (c.method=='gpx' && c.arguments is String) _cargarGpx(c.arguments as String); });
    canal.invokeMethod<String>('getGpx').then((t){ if (t!=null) _cargarGpx(t); });
    _cargar();
    _ubicar();
  }

  Future<void> _cargar() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _rutas=(jsonDecode(p.getString('rutas')??'[]') as List).whereType<Map>().toList());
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

  void _actualizarGuia() {
    if (_guardada.isEmpty) return;
    var cerca = 0;
    var minima = double.infinity;
    for (var i = 0; i < _guardada.length; i++) {
      final d = Geolocator.distanceBetween(_yo.latitude, _yo.longitude,
          _guardada[i].latitude, _guardada[i].longitude);
      if (d < minima) {
        minima = d;
        cerca = i;
      }
    }
    var hecho = 0.0;
    for (var i = 1; i <= cerca; i++) {
      hecho += Geolocator.distanceBetween(
          _guardada[i - 1].latitude,
          _guardada[i - 1].longitude,
          _guardada[i].latitude,
          _guardada[i].longitude);
    }
    final destino =
        _guardada[math.min(cerca + 3, _guardada.length - 1)];
    setState(() {
      _aRuta = minima; if (_aRuta > 50 && _avisado == false) { _avisado = true; HapticFeedback.heavyImpact(); } if (_aRuta < 40) _avisado = false;
      _hecho = hecho;
      _rumbo = Geolocator.bearingBetween(_yo.latitude, _yo.longitude,
          destino.latitude, destino.longitude);
    });
  }

  Future<void> _seguir(Map r) async {
    _nombreRuta='${r['nombre']??'ruta'}';
    if (!await _permiso()) return;
    await _sub?.cancel();
    setState(() {
      _guardada = (r['puntos'] as List)
          .map((p) =>
              LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()))
          .toList();
      _ruta.clear();
      _metros = (r['metros'] as num).toDouble();
      _grabando = false;
      _siguiendo = true;
    });
    _actualizarGuia();
    _sub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.best, distanceFilter: 3))
        .listen((pos) {
      setState(() => _yo = LatLng(pos.latitude, pos.longitude));
      _actualizarGuia();
      _mapa.move(_yo, _mapa.camera.zoom);
    });
  }Future<void> _pararGuia() async {
    await _sub?.cancel();
    setState(() => _siguiendo = false);
  }

  Future<void> _grabar() async {
    if (_grabando) {
      await _sub?.cancel();
      setState(() => _grabando = false);
      if (_ruta.length > 1) _pedirNombre();
      return;
    }
    if (!await _permiso()) return;
    await _sub?.cancel();
    setState(() {
      _ruta.clear();
      _guardada = [];
      _metros = 0;
      _siguiendo = false;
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
        TextEditingController(text: _nombreRuta!='ruta'?_nombreRuta:'Ruta ${hoy.day}/${hoy.month}');
    final nombre = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Guardar ruta'),
                content: TextField(
                    controller: control,
                    decoration:
                        const InputDecoration(labelText: 'Nombre')),
                actions: [IconButton(icon: const Icon(Icons.share), tooltip: "GPX", onPressed: _exportarGpx),
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Descartar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, control.text),
                      child: const Text('Guardar')),
                ]));
    if (nombre == null) return;
    final nom = nombre.trim().isEmpty ? 'Ruta sin nombre' : nombre.trim();
    _nombreRuta=nom; setState(() => _rutas.add({
          'nombre': nom,
          'metros': _metros,
          'puntos': _ruta.map((p) => [p.latitude, p.longitude]).toList(),
        }));
    await _disco();
  }

  
  void _cargarGpx(String txt){ final nm=RegExp(r'<name>([^<]+)</name>').firstMatch(txt)?.group(1)?.trim(); if(nm!=null&&nm.isNotEmpty&&nm!='Ruta')_nombreRuta=nm;
    final pts=RegExp(r'lat="([\-0-9.]+)" lon="([\-0-9.]+)"').allMatches(txt).map((m)=>LatLng(double.parse(m.group(1)!),double.parse(m.group(2)!))).toList();
    if (pts.isEmpty) return;
    setState((){ _ruta=pts; _guardada=pts; _opciones=[]; });
    _mapa.move(pts.first,13);
  }
  Future<void> _importarGpx() async {
    final res = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: ['gpx','bin','xml']);
    if (res == null) return;
    final txt = utf8.decode(await res.readAsBytes(), allowMalformed: true);
    _nombreRuta="ruta"; final nm2=RegExp(r"<name>([^<]+)</name>").firstMatch(txt)?.group(1)?.trim(); if(nm2!=null&&nm2.isNotEmpty&&nm2!="Ruta")_nombreRuta=nm2; else if(!res.name.startsWith("DOC-"))_nombreRuta=res.name.replaceAll(RegExp(r".(gpx|bin|xml)$",caseSensitive:false),"");
    final pts = <LatLng>[];
    for (final m in RegExp(r'<(?:trkpt|rtept|wpt)[^>]*lat="([-0-9.]+)"[^>]*lon="([-0-9.]+)"').allMatches(txt)) {
      pts.add(LatLng(double.parse(m.group(1)!), double.parse(m.group(2)!)));
    }
    if (pts.length < 2) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ese GPX no tiene puntos')));
      return;
    }
    var metros = 0.0;
    for (var i = 1; i < pts.length; i++) {
      metros += Geolocator.distanceBetween(pts[i-1].latitude, pts[i-1].longitude, pts[i].latitude, pts[i].longitude);
    }
    final nm = RegExp(r'<name>([^<]+)</name>').firstMatch(txt)?.group(1)?.trim();
    final nombre = (nm == null || nm.isEmpty)
        ? res.name.replaceAll('.gpx', '') : nm;
    setState(() {
      _rutas.add({'nombre': nombre, 'metros': metros,
        'puntos': pts.map((p) => [p.latitude, p.longitude]).toList()});
      _ruta = pts; _metros = metros;
    });
    await _disco();
    _mapa.move(pts.first, 14);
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
                        '${((r['metros'] as num) / 1000).toStringAsFixed(2)} km - toca para seguirla'),
                    trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          setState(() => _rutas.removeAt(i));
                          await _disco();
                          if (c.mounted) Navigator.pop(c);
                        }),
                    onTap: () {
                      Navigator.pop(c);
                      _seguir(r);
                    },
                  );
                }));
  }

  @override

  int _elegida=0;
  String _nombreRuta='ruta';
  bool _calculando=false,_parpadeo=false;
  Future<void> _tresOpciones() async {
    if(_calculando||_ruta.length<2)return;
    setState(()=>_calculando=true);
    final t=Timer.periodic(const Duration(milliseconds:400),(_){if(mounted)setState(()=>_parpadeo=!_parpadeo);});
    try{await _tresOpcionesCalc();}finally{t.cancel();if(mounted)setState((){_calculando=false;_parpadeo=false;});}
  }
  Future<void> _tresOpcionesCalc() async {
    if (_ruta.length < 2) return;
    final a = _ruta.first, b = _ruta.last;
    final criterios = <List<dynamic>>[
      ['Más rápida', <String, dynamic>{}],
      ['Más corta', <String, dynamic>{'use_distance': 1, 'exclude_unpaved': true, 'use_tracks': 0}],
      ['Sin autovía/peaje', <String, dynamic>{'use_highways': 0.1, 'use_tolls': 0}],
    ];
    List<LatLng> dec(String t) {
      final pts = <LatLng>[];
      var i = 0, lat = 0, lon = 0;
      while (i < t.length) {
        for (var k = 0; k < 2; k++) {
          var shift = 0, res = 0, byte = 0;
          do { byte = t.codeUnitAt(i++) - 63; res |= (byte & 0x1f) << shift; shift += 5; } while (byte >= 0x20);
          final d = (res & 1) != 0 ? ~(res >> 1) : (res >> 1);
          if (k == 0) { lat += d; } else { lon += d; }
        }
        pts.add(LatLng(lat / 1e6, lon / 1e6));
      }
      return pts;
    }
    final rutas = <List<LatLng>>[], kms = <double>[], mins = <double>[], etiquetas = <String>[];
    final vistas = <String, int>{};
    for (final c in criterios) {
      try {
        if ((c[0] as String).startsWith('Sin')) {
          final uri = Uri.parse('https://brouter.de/brouter?lonlats=${a.longitude},${a.latitude};${b.longitude},${b.latitude}&profile=moped&alternativeidx=0&format=geojson');
        String txt2 = '';
        for (int intento = 0; intento < 3; intento++) {
          try {
            final cli2 = HttpClient();
            final req2 = await cli2.getUrl(uri);
            final resp2 = await req2.close();
            txt2 = await resp2.transform(utf8.decoder).join();
            cli2.close();
            if (txt2.trimLeft().startsWith('{')) break;
          } catch (_) {}
          await Future.delayed(const Duration(seconds: 2));
        }
          final f = (jsonDecode(txt2)['features'] as List).first;
          final coords = f['geometry']['coordinates'] as List;
          rutas.add(coords.map((p) => LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble())).toList());
          kms.add(double.parse(f['properties']['track-length'].toString()) / 1000);
        mins.add(kms.last / 65 * 60);
          etiquetas.add(c[0] as String);
          continue;
        }

        final cli = HttpClient();
        final req = await cli.postUrl(Uri.parse('https://valhalla1.openstreetmap.de/route'));
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode({
        'locations': [{'lat': a.latitude, 'lon': a.longitude}, {'lat': b.latitude, 'lon': b.longitude}],
          'costing': 'auto',
          'costing_options': {'auto': c[1]},
          'units': 'km',
        }));
        final resp = await req.close();
        final txt = await resp.transform(utf8.decoder).join();
        cli.close();
        final trip = jsonDecode(txt)['trip'];
        final shape = [for (var leg in trip['legs']) leg['shape']].join('|');
        if (vistas.containsKey(shape)) {
          etiquetas[vistas[shape]!] += ' · ' + (c[0] as String);
          continue;
        }
        vistas[shape] = rutas.length;
        rutas.add([for (var leg in trip['legs']) ...dec(leg['shape'] as String)]);
        kms.add((trip['summary']['length'] as num).toDouble());
        mins.add((trip['summary']['time'] as num).toDouble() / 60);
        etiquetas.add(c[0] as String);
      } catch (_) {}
    }
    if (!mounted || rutas.isEmpty) return;
    setState(() {
      _opciones = rutas; _kms = kms; _mins = mins; _etiquetas = etiquetas;
      _elegida = 0; _ruta = rutas.first; _metros = kms.first * 1000;
    });
  }


  Future<void> _exportarGpx() async {
    final nombre=_nombreRuta.replaceAll(" ","").replaceAll("/","");
    final pts=_ruta.isNotEmpty?_ruta:_guardada; if (pts.isEmpty) return;
    final b=StringBuffer('<?xml version="1.0" encoding="UTF-8"?>\n<gpx version="1.1" creator="Rutas4x4" xmlns="http://www.topografix.com/GPX/1/1"><trk><name>$nombre</name><trkseg>\n');
    for (final q in pts) b.writeln('<trkpt lat="${q.latitude}" lon="${q.longitude}"></trkpt>');
    b.write('</trkseg></trk></gpx>');
    final dir=await getTemporaryDirectory();
    final f=File('${dir.path}/$nombre.gpx');
    await f.writeAsString(b.toString());
    await SharePlus.instance.share(ShareParams(files:[XFile(f.path, name:'$nombre.gpx', mimeType:'application/xml')], subject:'Ruta GPX'));
  }


  Future<bool> _elegirMapa() async {
    List<Map<String,dynamic>> lista = [];
    try { lista = await listarMapas(); } catch (_) {}
    if (!mounted) return false;
    if (lista.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sin conexion o sin mapas en GitHub'))); return false; }
    final ok = await showDialog<bool>(context: context, builder: (c) => SimpleDialog(
      title: const Text('Elige mapa'),
      children: [for (final m in lista) SimpleDialogOption(
        onPressed: () { urlElegida = m['url']; nombreElegido = m['nombre']; Navigator.pop(c, true); },
        child: Text('${m['nombre']}  (${m['mb']} MB)'))]));
    return ok == true;
  }

  Future<void> _prepararMapa() async {
    if (await mapaDescargado()) {
      final ultimo = await ultimoMapa();
      if (!mounted) return;
      final op = await showDialog<String>(context: context, builder: (c) => AlertDialog(
        title: const Text('Mapa offline'),
        content: Text('Ultimo mapa descargado: $ultimo'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, 'no'), child: const Text('Ahora no')),
          TextButton(onPressed: () => Navigator.pop(c, 'otro'), child: const Text('Descargar otro')),
          FilledButton(onPressed: () => Navigator.pop(c, 'usar'), child: Text('Usar $ultimo')),
        ]));
      if (op == 'usar') { final p = await proveedorMapa(); if (mounted) setState(() => _provOffline = p); return; }
      if (op != 'otro') return;
    }
    if (!await _elegirMapa()) return;
    if (!mounted) return;
    final bajar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Mapa offline'),
        content: const Text(
            'Descargar el mapa elegido para usarlo sin cobertura. Mejor con wifi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Ahora no')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Descargar')),
        ],
      ),
    );
    if (bajar != true) return;
    try {
      await descargarMapa((p) {
        if (mounted) {
          setState(() =>
              _mensajeMapa = 'Descargando mapa ${(p * 100).toStringAsFixed(0)}%');
        }
      });
      final prov = await proveedorMapa();
      if (mounted) {
        setState(() {
          _provOffline = prov;
          _mensajeMapa = 'Mapa offline listo';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _mensajeMapa = 'Error descargando mapa: $e');
    }
  }

    Widget build(BuildContext context) {
    final quedan = math.max(0.0, _metros - _hecho) / 1000;
    return Scaffold(
      appBar: AppBar(flexibleSpace: const CustomPaint(painter: _Camo(), child: SizedBox.expand()),toolbarHeight: 48, title: const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(bottom: 0), child: Text('XploraGPX'))), actions: [PopupMenuButton<String>(icon: const Icon(Icons.more_vert), onSelected: (v){ if(v=='r') setState((){_ruta=[];_opciones=[];_kms=[];_guardada=[];_grabando=false;_siguiendo=false;_metros=0;_aRuta=0;_hecho=0;_avisado=false;}); if(v=='g' && _ruta.length>1) _pedirNombre(); if(v=='x') _exportarGpx(); if(v=='a') mostrarAyuda(context); }, itemBuilder: (context) => const [PopupMenuItem(value:'r', child:Text('Reiniciar')), PopupMenuItem(value:'g', child:Text('Guardar')), PopupMenuItem(value:'x', child:Text('Exportar GPX')), PopupMenuItem(value:'a', child:Text('Ayuda'))]),
        IconButton(icon: const Icon(Icons.layers), tooltip: 'Capas',
            onPressed: () => mostrarSelectorCapas(context, base: _mapaBase,
              activas: _capasActivas,
              onChanged: (b,a) => setState(() { _mapaBase=b; _capasActivas=a; }))),
          IconButton(icon: Icon(_usarOffline ? Icons.cloud_off : Icons.cloud), tooltip: _usarOffline ? 'Offline: tocar para online' : 'Online: tocar para offline', onPressed: () => setState(() => _usarOffline = !_usarOffline)),
            IconButton(
            icon: const Icon(Icons.folder_open), onPressed: _verRutas)
      ]),
      body: Stack(children: [FlutterMap(
          mapController: _mapa,
          options: MapOptions(initialCenter: _yo, initialZoom: 15, onLongPress: (tap, punto) => setState(() { if (_ruta.length >= 2) { _ruta = [punto]; _opciones = []; _kms = []; } else { _ruta = [..._ruta, punto]; } })),
          children: [
            if (_provOffline != null && _usarOffline) capaOffline(_provOffline)
              else capaTile(capasBase.firstWhere((c) => c.id == _mapaBase)),
        ...capasSuperpuestas.where((c) => _capasActivas.contains(c.id)).map(capaTile),
            if (_guardada.length > 1)
              PolylineLayer(polylines: [
                Polyline(
                    points: _guardada, strokeWidth: 5, color: Colors.blue)
              ]),
            if (_ruta.length > 1)
              PolylineLayer(polylines: [
                Polyline(points: _ruta, strokeWidth: 5, color: Colors.red)
              ]),
            if (_opciones.isNotEmpty)
              PolylineLayer(polylines: [for (var i=0;i<_opciones.length;i++) Polyline(points:_opciones[i],strokeWidth:i==_elegida?10:4,color:[Colors.purple,Colors.orange,Colors.green][i%3].withOpacity(i==_elegida?1:0.4))]),
            MarkerLayer(markers: [for (var p in (_ruta.length <= 2 ? _ruta : <LatLng>[])) Marker(point: p, width: 40, height: 40, child: const Icon(Icons.place, color: Colors.red, size: 40))]),
            MarkerLayer(markers: [
              Marker(
                  point: _yo,
                  width: 40,
                  height: 40,
                  child: const Icon(Icons.my_location,
                      color: Colors.blue, size: 36))
            ]),
          ]),
if (_mensajeMapa.isNotEmpty) Positioned(top:90,left:16,right:16,child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(_mensajeMapa)))),
Positioned(left:0,top:0,bottom:0,width:8,child:IgnorePointer(child:CustomPaint(painter:_Camo(),child:SizedBox.expand()))),Positioned(right:0,top:0,bottom:0,width:8,child:IgnorePointer(child:CustomPaint(painter:_Camo(),child:SizedBox.expand()))),]),
      floatingActionButtonLocation: _opciones.isEmpty ? FloatingActionButtonLocation.endFloat : FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Transform.translate(offset: const Offset(0, 0), child: _siguiendo?null:_opciones.isEmpty
        ? SizedBox(height: 36, child: FilledButton(style: FilledButton.styleFrom(backgroundColor:_calculando?(_parpadeo?Colors.orange:Colors.grey):null,padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), minimumSize: const Size(0, 36), tapTargetSize: MaterialTapTargetSize.shrinkWrap), onPressed: _tresOpciones, child: Text(_calculando?'Calculando…':'3 opciones', style: TextStyle(fontSize: 14))))
        : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [for (var i=0;i<_opciones.length;i++) Padding(padding: const EdgeInsets.only(left:8), child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: [Colors.purple,Colors.orange,Colors.green][i%3], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6), minimumSize: const Size(0, 36), textStyle: const TextStyle(fontSize: 11), side: i==_elegida ? const BorderSide(color: Colors.black, width: 3) : null), onPressed: () => setState(() { _elegida=i; _ruta=_opciones[i]; _metros=_kms[i]*1000; }), child: Text((_cruzaZbe(_opciones[i])?'⚠ ':'')+_etiquetas[i]+'\n'+(_mins[i]>=60 ? (_mins[i]~/60).toString()+'h '+(_mins[i].round()%60).toString()+' min' : _mins[i].round().toString()+' min')+' · '+_kms[i].toStringAsFixed(1)+' km', textAlign: TextAlign.center)))])),
      bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(16,12,16,32),
          child: _siguiendo
              ? Row(children: [
                  Transform.rotate(
                      angle: _rumbo * math.pi / 180,
                      child: const Icon(Icons.navigation,
                          size: 44, color: Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(
                          '${_aRuta.round()} m - ${quedan.toStringAsFixed(2)} km',
                          style: TextStyle(fontSize: 16, color: _aRuta > 50 ? Colors.red : null, fontWeight: _aRuta > 50 ? FontWeight.bold : null))),
                  FilledButton(
                      onPressed: _pararGuia,
                      child: const Text('Parar')),
                ])
              : Row(children: [
                  Expanded(
                      child: Text(
                          '${(_metros / 1000).toStringAsFixed(2)} km',
                          style: const TextStyle(fontSize: 20))),
                  IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 36, minHeight: 36), onPressed: _importarGpx, icon: const Icon(Icons.upload_file), tooltip: 'Importar GPX'),
              FilledButton.icon(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), minimumSize: const Size(0, 36), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      onPressed: _grabar,
                      icon:
                          Icon(_grabando ? Icons.stop : Icons.play_arrow),
                      label: Text(
                          _grabando ? 'Parar' : 'Grabar ruta 4x4')),
                ])),
    );
  }
}
class _Camo extends CustomPainter {
  const _Camo();
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF565C33));
    const cols = [Color(0xFF3E4A24), Color(0xFF6B7043), Color(0xFF2F3A1E), Color(0xFF7A6A45), Color(0xFF4A3B26), Color(0xFF8A855F)];
    const pts = [1.0,0.0, 0.7,0.45, 0.15,0.75, -0.55,0.55, -1.0,0.1, -0.75,-0.5, -0.1,-0.8, 0.55,-0.55];
    for (var i = 0; i < 110; i++) {
      final x = (i * 61.7) % (s.width + 40) - 20;
      final y = (i * 29.3) % (s.height + 24) - 12;
      final r = 9.0 + (i * 17) % 20;
      final p = ui.Path();
      for (var j = 0; j < pts.length; j += 2) {
        final wob = 0.75 + ((i + j) * 37 % 50) / 100;
        final px = x + pts[j] * r * 1.7 * wob;
        final py = y + pts[j + 1] * r * wob;
        if (j == 0) { p.moveTo(px, py); } else { p.lineTo(px, py); }
      }
      p.close();
      c.drawPath(p, Paint()..color = cols[i % cols.length]);
    }
  }
  @override
  bool shouldRepaint(_Camo o) => false;
}
