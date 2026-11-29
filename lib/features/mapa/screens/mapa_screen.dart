import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../data/models/estacao.dart';
import '../../../data/services/estacao_service.dart';
import '../../estacoes/screens/detalhe_estacao_screen.dart';

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  NivelAlerta? _filtroAlerta;

  static const _centroRS = LatLng(-29.8, -53.2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de Estações'),
        actions: [
          PopupMenuButton<NivelAlerta?>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filtrar por nível',
            onSelected: (v) => setState(() => _filtroAlerta = v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('Todas')),
              ...NivelAlerta.values
                  .map((n) => PopupMenuItem(value: n, child: Text(n.label))),
            ],
          ),
        ],
      ),
      body: Consumer<EstacaoService>(
        builder: (context, service, _) {
          final estacoes = service.estacoes.where((e) {
            if (e.latitude == null || e.longitude == null) return false;
            if (_filtroAlerta != null && e.nivelGeral != _filtroAlerta) {
              return false;
            }
            return true;
          }).toList();

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: _centroRS,
                  initialZoom: 6.8,
                  minZoom: 5,
                  maxZoom: 16,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'br.gov.rs.defesacivil.hidromonitor',
                    maxZoom: 18,
                  ),
                  MarkerLayer(
                    markers: estacoes
                        .map((e) => _buildMarker(context, e))
                        .toList(),
                  ),
                ],
              ),
              const Positioned(bottom: 20, left: 16, child: _Legenda()),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    '${estacoes.length} estações',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'Centralizar no RS',
        onPressed: () => _mapController.move(_centroRS, 6.8),
        child: const Icon(Icons.my_location),
      ),
    );
  }

  Marker _buildMarker(BuildContext context, Estacao e) {
    final nivel = e.nivelGeral;
    return Marker(
      point: LatLng(e.latitude!, e.longitude!),
      width: 34,
      height: 34,
      child: GestureDetector(
        onTap: () => _mostrarPopup(context, e),
        child: Container(
          decoration: BoxDecoration(
            color: nivel.cor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: nivel.cor.withOpacity(0.45),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(e.tipo.icone, color: Colors.white, size: 15),
        ),
      ),
    );
  }

  void _mostrarPopup(BuildContext context, Estacao e) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: e.nivelGeral.cor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(e.tipo.icone, color: e.nivelGeral.cor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${e.codigo} · ${e.regiao}',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: e.nivelGeral.cor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    e.nivelGeral.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (e.nivelRio != null)
              Text('Nível do rio: ${e.nivelRio!.toStringAsFixed(2)} m (${e.statusInundacaoDescricao})'),
            if (e.chuva24h != null)
              Text('Chuva 24h: ${e.chuva24h!.toStringAsFixed(1)} mm'),
            if (e.temperatura != null)
              Text('Temperatura: ${e.temperatura!.toStringAsFixed(1)} °C'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetalheEstacaoScreen(estacao: e),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Ver detalhes e gráficos'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NivelAlerta.normal,
          NivelAlerta.atencao,
          NivelAlerta.alerta,
          NivelAlerta.emergencia,
        ]
            .map((n) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration:
                            BoxDecoration(color: n.cor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(n.label, style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }
}
