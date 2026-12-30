import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

class Capa {
  final String id, nombre, grupo;
  final String? url, wms;
  final List<String> layers;
  final bool superpuesta;
  final int maxZoom;
  const Capa(this.id, this.nombre, this.grupo,
      {this.url, this.wms, this.layers = const [],
      this.superpuesta = false, this.maxZoom = 19});
}

const capasBase = <Capa>[
  Capa('osm', 'OpenStreetMap', 'Open Street Map',
      url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
  Capa('topo', 'OpenTopoMap', 'Open Street Map',
      url: 'https://tile.opentopomap.org/{z}/{x}/{y}.png', maxZoom: 17),
  Capa('cyclo', 'CyclOSM', 'Open Street Map',
      url: 'https://{s}.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png'),
  Capa('hot', 'Humanitario', 'Open Street Map',
      url: 'https://tile-{s}.openstreetmap.fr/hot/{z}/{x}/{y}.png'),
  Capa('carto', 'Claro (Carto)', 'Open Street Map',
      url: 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png'),
  Capa('carto2', 'Oscuro (Carto)', 'Open Street Map',
      url: 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'),
  Capa('esri', 'Satélite (Esri)', 'Open Street Map',
      url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'),
  Capa('igntopo', 'Topográfico IGN', 'Topográfico IGN España',
      wms: 'https://www.ign.es/wms-inspire/mapa-raster?', layers: ['mtn_rasterizado']),
  Capa('pnoa', 'Ortofoto PNOA máxima actualidad', 'Ortofotos PNOA',
      wms: 'https://www.ign.es/wms-inspire/pnoa-ma?',
      layers: ['OI.OrthoimageCoverage']),
  Capa('ignbase', 'Mapa base IGN', 'Mapa base IGN España',
      wms: 'https://www.ign.es/wms-inspire/ign-base?', layers: ['IGNBaseTodo']),
  Capa('igngris', 'Mapa base gris IGN', 'Mapa base IGN España',
      wms: 'https://www.ign.es/wms-inspire/ign-base?', layers: ['IGNBaseGris']),
  Capa('relieve', 'Relieve IGN (MDT)', 'Relieve IGN España',
      wms: 'https://servicios.idee.es/wms-inspire/mdt?',
      layers: ['EL.ElevationGridCoverage']),
  Capa('lidar', 'Mapa LiDAR', 'LiDAR IGN España',
      wms: 'https://wmts-mapa-lidar.idee.es/lidar?',
      layers: ['EL.GridCoverageDSM']),
  Capa('primera', 'Primera edición MTN (histórico)', 'Mapas Históricos',
      wms: 'https://www.ign.es/wms/primera-edicion-mtn?', layers: ['MTN50']),
  Capa('pnoahist', 'Ortofotos históricas PNOA', 'Mapas Históricos',
      wms: 'https://www.ign.es/wms/pnoa-historico?', layers: ['PNOA2024']),
];

const capasSuperpuestas = <Capa>[
  Capa('catastro', 'Parcelas Catastro', 'Catastro',
      wms: 'https://ovc.catastro.meh.es/Cartografia/WMS/ServidorWMS.aspx?',
      layers: ['PARCELA', 'TXTPARCELA'], superpuesta: true),
  Capa('toponimia', 'Toponimia IGN', 'Límites y toponimia',
      wms: 'https://www.ign.es/wms-inspire/ngbe?',
      layers: ['GN.GeographicalNames'], superpuesta: true),
  Capa('limites', 'Límites administrativos', 'Límites y toponimia',
      wms: 'https://www.ign.es/wms-inspire/unidades-administrativas?',
      layers: ['AU.AdministrativeBoundary'], superpuesta: true),
  Capa('cuadricula-mtn50', 'Cuadrículas cartográficas', 'Límites y toponimia',
      wms: 'https://www.ign.es/wms-inspire/cuadriculas?',
      layers: ['cuadricula-mtn50'], superpuesta: true),
  Capa('suelo', 'Ocupación del suelo', 'Medio Ambiente',
      wms: 'https://servicios.idee.es/wms-inspire/ocupacion-suelo?',
      layers: ['LC.LandCoverSurfaces'], superpuesta: true),
  Capa('camino_frances', 'Camino de Santiago', 'Itinerarios',
      wms: 'https://www.ign.es/wms-inspire/camino-santiago?',
      layers: ['camino_frances'], superpuesta: true),
];

TileLayer capaTile(Capa c) => c.url != null
    ? TileLayer(urlTemplate: c.url, subdomains: const ['a', 'b', 'c'],
        userAgentPackageName: 'com.example.rutas4x4', maxNativeZoom: c.maxZoom)
    : TileLayer(
        wmsOptions: WMSTileLayerOptions(baseUrl: c.wms!, layers: c.layers,
            format: 'image/png', transparent: c.superpuesta,
            version: '1.1.1', crs: const Epsg3857()),
        userAgentPackageName: 'com.example.rutas4x4', maxNativeZoom: c.maxZoom);

void mostrarSelectorCapas(BuildContext context,
    {required String base, required Set<String> activas,
    required void Function(String, Set<String>) onChanged}) {
  var b = base;
  var a = {...activas};
  showModalBottomSheet(context: context, isScrollControlled: true,
      builder: (_) => StatefulBuilder(builder: (ctx, set) {
        Widget grupo(String g, List<Capa> cs, bool sup) => ExpansionTile(
              title: Text(g, style: const TextStyle(fontWeight: FontWeight.bold)),
              children: cs.map((c) => sup
                  ? CheckboxListTile(title: Text(c.nombre),
                      value: a.contains(c.id),
                      onChanged: (v) => set(() {
                        v! ? a.add(c.id) : a.remove(c.id);
                        onChanged(b, a);
                      }))
                  : RadioListTile<String>(title: Text(c.nombre), value: c.id,
                      groupValue: b,
                      onChanged: (v) => set(() { b = v!; onChanged(b, a); })))
                  .toList());
        final gruposBase = <String, List<Capa>>{};
        for (final c in capasBase) gruposBase.putIfAbsent(c.grupo, () => []).add(c);
        final gruposSup = <String, List<Capa>>{};
        for (final c in capasSuperpuestas) gruposSup.putIfAbsent(c.grupo, () => []).add(c);
        return SafeArea(child: SizedBox(height: MediaQuery.of(ctx).size.height * .85,
          child: ListView(children: [
            const Padding(padding: EdgeInsets.all(16),
                child: Text('Capas', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
            ...gruposBase.entries.map((e) => grupo(e.key, e.value, false)),
            const Divider(),
            ...gruposSup.entries.map((e) => grupo(e.key, e.value, true)),
          ])));
      }));
}