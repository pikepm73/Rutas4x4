import 'package:flutter/widgets.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mbtiles/mbtiles.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_mbtiles/vector_map_tiles_mbtiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';
import 'estilo_mapa.dart';

// TODO: URL del andalucia.mbtiles
const urlMapa = 'https://github.com/pikepm73/Rutas4x4/releases/download/mapas/andalucia.mbtiles';
const nombreMapa = 'andalucia_v2.mbtiles';

Future<File> archivoMapa() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/$nombreMapa');
}

Future<bool> mapaDescargado() async {
  final f = await archivoMapa();
  return await f.exists() && await f.length() > 1000000;
}

Future<void> descargarMapa(void Function(double) progreso) async {
  final destino = await archivoMapa();
  final tmp = File('${destino.path}.tmp');
  final resp = await http.Client()
      .send(http.Request('GET', Uri.parse(urlElegida ?? urlMapa)));
  if (resp.statusCode != 200) {
    throw Exception('Descarga falló: ${resp.statusCode}');
  }
  final total = resp.contentLength ?? 0;
  var recibido = 0;
  final sink = tmp.openWrite();
  await for (final trozo in resp.stream) {
    sink.add(trozo);
    recibido += trozo.length;
    if (total > 0) progreso(recibido / total);
  }
  await sink.close();
  await tmp.rename(destino.path); if(nombreElegido!=null) await guardarUltimo(nombreElegido!);
}

Future<MbTilesVectorTileProvider> proveedorMapa() async {
  final f = await archivoMapa();
  return MbTilesVectorTileProvider(
    mbtiles: MbTiles(path: f.path, gzip: true),
    silenceTileNotFound: true,
  );
}

Theme temaMapa() =>
    ThemeReader().read(jsonDecode(estiloLiberty) as Map<String, dynamic>);

Theme? _tema;
VectorTileLayer capaOffline(MbTilesVectorTileProvider p) =>
    VectorTileLayer(
      theme: _tema ??= temaMapa(),
      tileProviders: TileProviders({'openmaptiles': p}),
    );

String? urlElegida; String? nombreElegido;
Future<List<Map<String,dynamic>>> listarMapas() async {
final r=await http.get(Uri.parse('https://api.github.com/repos/pikepm73/Rutas4x4/releases/tags/mapas'));
if(r.statusCode!=200) return [];
final a=(jsonDecode(r.body)['assets'] as List).where((e)=>'${e['name']}'.endsWith('.mbtiles'));
return a.map((e)=>{'nombre':'${e['name']}'.replaceAll('.mbtiles',''),'url':e['browser_download_url'],'mb':((e['size'] as int)/1048576).round()}).toList();
}
Future<void> guardarUltimo(String n) async { final d=await getApplicationDocumentsDirectory(); await File('${d.path}/ultimo_mapa.txt').writeAsString(n); }
Future<String> ultimoMapa() async { try{ final d=await getApplicationDocumentsDirectory(); return await File('${d.path}/ultimo_mapa.txt').readAsString(); }catch(_){ return 'Andalucia'; } }
