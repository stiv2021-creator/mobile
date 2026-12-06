import 'package:flutter/material.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';
import '../widgets/produccion_card.dart';
import 'produccion_detalle_view.dart';

/// Producción (módulo de Camilo): consultar las producciones, ver su avance y
/// cambiarlas de estado. Las producciones llegan solas al aprobar una remisión.
class ProduccionView extends StatefulWidget {
  const ProduccionView({super.key});

  @override
  State<ProduccionView> createState() => _ProduccionViewState();
}

class _ProduccionViewState extends State<ProduccionView> {
  final _datos = TallerDatos.instancia;
  String _filtro = 'Todas';
  String _busqueda = '';

  List<Produccion> get _filtradas {
    final q = _busqueda.trim().toLowerCase();
    return _datos.producciones.where((p) {
      if (_filtro != 'Todas' && p.estado != _filtro) return false;
      if (q.isEmpty) return true;
      return [
        p.id, p.idRemision, p.cliente, p.estado,
        ...p.lineas.map((l) => '${l.prenda} ${l.talla}'),
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  int _cuantas(String estado) =>
      _datos.producciones.where((p) => p.estado == estado).length;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _datos,
          builder: (context, _) {
            final lista = _filtradas;
            final enCurso = _datos.producciones
                .where((p) => p.estado == EstadoProduccion.enProduccion)
                .toList();
            final pendientes = enCurso.fold<int>(0, (s, p) => s + p.totalPendiente);
            final defectuosas = enCurso.fold<int>(0, (s, p) => s + p.totalDefectuoso);

            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 14),
                  sliver: SliverToBoxAdapter(
                    child: EsEncabezado(
                      titulo: 'Producción',
                      subtitulo:
                          'Las producciones llegan solas al aprobar una remisión. Toca una para ver su avance.',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFilaKpis(kpis: [
                    EsKpi(
                      etiqueta: 'Por asignar',
                      valor: '${_cuantas(EstadoProduccion.porAsignar)}',
                      color: EsColor.gris,
                      nota: 'esperan tareas',
                      onTap: () => setState(() => _filtro = EstadoProduccion.porAsignar),
                    ),
                    EsKpi(
                      etiqueta: 'En producción',
                      valor: '${enCurso.length}',
                      color: EsColor.warning,
                      nota: '$pendientes uds. por reportar',
                      onTap: () => setState(() => _filtro = EstadoProduccion.enProduccion),
                    ),
                    EsKpi(
                      etiqueta: 'Defectuosas',
                      valor: '$defectuosas',
                      color: EsColor.danger,
                      nota: 'en producciones en curso',
                    ),
                    EsKpi(
                      etiqueta: 'Finalizadas',
                      valor: '${_cuantas(EstadoProduccion.finalizada)}',
                      color: EsColor.success,
                      onTap: () => setState(() => _filtro = EstadoProduccion.finalizada),
                    ),
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(EsMedida.margen, 14, EsMedida.margen, 12),
                  sliver: SliverToBoxAdapter(
                    child: EsBuscador(
                      hint: 'Buscar por ID, remisión, cliente o prenda',
                      onChanged: (v) => setState(() => _busqueda = v),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFiltros(
                    opciones: const ['Todas', ...EstadoProduccion.todos],
                    seleccion: _filtro,
                    onCambiar: (v) => setState(() => _filtro = v),
                    conteos: {
                      'Todas': _datos.producciones.length,
                      for (final e in EstadoProduccion.todos) e: _cuantas(e),
                    },
                    colores: {
                      for (final e in EstadoProduccion.todos) e: colorEstadoProduccion(e),
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                if (lista.isEmpty)
                  const SliverToBoxAdapter(
                    child: EsVacio(
                      texto: 'No hay producciones que coincidan con la búsqueda.',
                      icono: Icons.precision_manufacturing_outlined,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(EsMedida.margen, 0, EsMedida.margen, 24),
                    sliver: SliverList.separated(
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => ProduccionCard(
                        produccion: lista[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProduccionDetalleView(idProduccion: lista[i].id),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
