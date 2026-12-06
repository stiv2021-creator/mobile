import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/datos/taller_datos.dart';
import '../../../core/datos/taller_modelos.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/tema/eslabon_tema.dart';
import '../../../core/widgets/es_widgets.dart';
import 'dashboard_calculos.dart';

/// Dashboard (módulo de Daniel). Las mismas secciones de la web, una debajo de otra:
/// Requiere atención hoy · Ingresos por remisiones · Producción · Empleados · Clientes ·
/// Remisiones en proceso. Arriba va la campana de notificaciones.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.onIr});

  /// Abre otro módulo: 'remisiones', 'produccion', 'entregas', 'registro', 'insumos', 'compras'.
  final ValueChanged<String>? onIr;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _datos = TallerDatos.instancia;
  late Periodo _periodo = Periodo.actual(TipoPeriodo.trimestre);

  // Ingresos: por periodo o por remisiones
  bool _porRemisiones = false;
  int _ultimas = 5; // 1, 5, 10, 20 o 0 = elegidas
  final Set<String> _elegidas = {};

  // Remisiones en proceso
  String _filtroProceso = 'todas';

  void _ir(String modulo) => widget.onIr?.call(modulo);

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _datos,
          builder: (context, _) {
            final db = Dashboard(_datos);
            return ListView(
              padding: const EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 28),
              children: [
                _encabezado(t),
                const SizedBox(height: 16),
                _atencion(t, db),
                const SizedBox(height: 16),
                _selectorPeriodo(t),
                const SizedBox(height: 16),
                _ingresos(t, db),
                const SizedBox(height: 16),
                _produccion(t, db),
                const SizedBox(height: 16),
                _empleados(t, db),
                const SizedBox(height: 16),
                _clientes(t, db),
                const SizedBox(height: 16),
                _remisionesEnProceso(t, db),
              ],
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // ENCABEZADO Y NOTIFICACIONES
  // ============================================================
  Widget _encabezado(EsTema t) {
    final noLeidas = _datos.noLeidas;
    return EsEncabezado(
      titulo: 'Hola, ${Sesion.nombre.isEmpty ? 'Administrador' : Sesion.nombre.split(' ').first}',
      subtitulo: 'Lo que pasa hoy en el taller: atención, ingresos, producción, empleados y clientes.',
      accion: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: t.cardBg,
            shape: CircleBorder(side: BorderSide(color: t.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _verNotificaciones(context),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.notifications_none_rounded, color: EsColor.gold),
              ),
            ),
          ),
          if (noLeidas > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 20),
                decoration: BoxDecoration(
                  color: EsColor.danger,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.bg, width: 2),
                ),
                child: Text(noLeidas > 9 ? '9+' : '$noLeidas',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }

  void _verNotificaciones(BuildContext context) {
    mostrarHoja<void>(
      context,
      titulo: 'Notificaciones',
      subtitulo: 'Remisiones, producción, registros de desempeño y stock',
      icono: Icons.notifications_none_rounded,
      contenido: (ctx, refrescar) {
        final t = EsTema.of(ctx);
        final lista = _datos.notificaciones;
        if (lista.isEmpty) return const EsVacio(texto: 'No hay notificaciones.');
        return Column(
          children: [
            for (final n in lista)
              InkWell(
                borderRadius: BorderRadius.circular(EsMedida.radioBoton),
                onTap: () {
                  Navigator.pop(ctx);
                  _ir(n.modulo);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _colorNivel(n.nivel).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_iconoTipo(n.tipo), size: 18, color: _colorNivel(n.nivel)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.titulo,
                                style: GoogleFonts.montserrat(
                                    fontSize: 13,
                                    fontWeight: _datos.leida(n) ? FontWeight.w600 : FontWeight.w800,
                                    color: t.fg)),
                            const SizedBox(height: 2),
                            Text(n.detalle, style: EsTexto.pequeno(t.subtle).copyWith(height: 1.35)),
                            const SizedBox(height: 2),
                            Text(_hace(n.fecha), style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10)),
                          ],
                        ),
                      ),
                      if (!_datos.leida(n))
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 6, left: 6),
                          decoration: const BoxDecoration(color: EsColor.gold, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
      pie: (ctx, refrescar) => EsBotonBorde(
        texto: 'Marcar como leídas',
        icono: Icons.done_all_rounded,
        onPressed: _datos.noLeidas == 0 ? null : () => refrescar(_datos.marcarLeidas),
      ),
    );
  }

  static Color _colorNivel(String n) => switch (n) {
        'success' => EsColor.success,
        'warning' => EsColor.warning,
        'danger' => EsColor.danger,
        _ => EsColor.info,
      };

  static IconData _iconoTipo(String t) => switch (t) {
        'remision' => Icons.description_outlined,
        'produccion' => Icons.precision_manufacturing_outlined,
        'registro' => Icons.assignment_turned_in_outlined,
        'entrega' => Icons.local_shipping_outlined,
        'stock' => Icons.inventory_2_outlined,
        _ => Icons.notifications_none_rounded,
      };

  static String _hace(DateTime f) {
    final d = DateTime.now().difference(f);
    if (d.inMinutes < 1) return 'Hace un momento';
    if (d.inMinutes < 60) return 'Hace ${d.inMinutes} min';
    if (d.inHours < 24) return 'Hace ${d.inHours} h';
    if (d.inDays == 1) return 'Ayer';
    return 'Hace ${d.inDays} días';
  }

  // ============================================================
  // 1. REQUIERE ATENCIÓN HOY
  // ============================================================
  Widget _atencion(EsTema t, Dashboard db) {
    final porAprobar = db.porAprobar;
    final enCurso = db.produccionPrioritaria;
    final listas = db.listasParaEntregar;
    final atrasadas = db.atrasadas;
    final porCobrar = db.porCobrar;
    final stock = db.stockBajo;
    final totalCobrar = porCobrar.fold<double>(0, (s, e) => s + e.precioTotal);
    String hace(int dias) => dias <= 0 ? 'hoy' : (dias == 1 ? 'hace 1 día' : 'hace $dias días');

    return _Seccion(
      titulo: 'Requiere atención hoy',
      descripcion: 'Toca una tarjeta para ir al módulo.',
      icono: Icons.warning_amber_rounded,
      child: Column(
        children: [
          _TarjetaAtencion(
            titulo: 'Remisiones por aprobar',
            valor: '${porAprobar.length}',
            subtitulo: porAprobar.isEmpty
                ? 'Todo al día'
                : 'Más antigua: ${porAprobar.first.id}, ${hace(-db.diasPara(porAprobar.first.fechaRecibo))}',
            icono: Icons.description_outlined,
            color: EsColor.gold,
            onTap: () => _ir('remisiones'),
          ),
          _TarjetaAtencion(
            titulo: 'Producción en curso',
            valor: enCurso == null ? 'Ninguna' : '${enCurso.porcentajeAvance.round()} %',
            subtitulo: enCurso == null ? 'Sin producción en proceso' : '${enCurso.idRemision} · ${enCurso.cliente}',
            alerta: enCurso != null && db.diasPara(enCurso.fechaEntrega) < 0
                ? 'Atrasada ${-db.diasPara(enCurso.fechaEntrega)} días'
                : null,
            icono: Icons.content_cut_rounded,
            color: EsColor.purple,
            onTap: () => _ir('produccion'),
            extra: enCurso == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: enCurso.porcentajeAvance / 100,
                          minHeight: 6,
                          backgroundColor: t.inputBg,
                          color: EsColor.purple,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${numero(enCurso.totalRealizado)} de ${numero(enCurso.totalAsignado)} unds'
                        '${db.diasPara(enCurso.fechaEntrega) >= 0 ? ' · entrega en ${db.diasPara(enCurso.fechaEntrega)} días' : ''}',
                        style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
          ),
          _TarjetaAtencion(
            titulo: 'Listas para entregar',
            valor: '${listas.length}',
            subtitulo: atrasadas.isEmpty ? 'Ninguna remisión atrasada' : 'Remisiones terminadas',
            alerta: atrasadas.isEmpty
                ? null
                : '${atrasadas.length} atrasada${atrasadas.length > 1 ? 's' : ''}: '
                    '${atrasadas.map((r) => '${r.id} (${-db.diasPara(r.fechaEntrega)} d)').join(', ')}',
            icono: Icons.local_shipping_outlined,
            color: EsColor.success,
            onTap: () => _ir('remisiones'),
          ),
          _TarjetaAtencion(
            titulo: 'Por cobrar',
            valor: pesos(totalCobrar),
            subtitulo: porCobrar.isEmpty
                ? 'Nada pendiente de pago'
                : '${porCobrar.length} entrega${porCobrar.length > 1 ? 's' : ''} sin pagar · la más antigua ${hace(-db.diasPara(porCobrar.first.fechaFinalizacion))}',
            icono: Icons.account_balance_wallet_outlined,
            color: EsColor.info,
            onTap: () => _ir('entregas'),
          ),
          _TarjetaAtencion(
            titulo: 'Insumos con stock bajo',
            valor: '${stock.length}',
            subtitulo: stock.isEmpty ? 'Inventario en orden' : 'Revisa el inventario',
            alerta: stock.isEmpty ? null : stock.map((i) => i.nombre).join(', '),
            icono: Icons.inventory_2_outlined,
            color: EsColor.gold,
            onTap: () => _ir('insumos'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SELECTOR DE PERIODO (para Ingresos, Producción, Empleados y Clientes)
  // ============================================================
  Widget _selectorPeriodo(EsTema t) {
    const tipos = {
      TipoPeriodo.mes: 'Mes',
      TipoPeriodo.trimestre: 'Trimestre',
      TipoPeriodo.semestre: 'Semestre',
      TipoPeriodo.anio: 'Año',
    };
    final siguiente = _periodo.siguiente;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.cardBg,
        borderRadius: BorderRadius.circular(EsMedida.radioModal),
        border: Border.all(color: t.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final e in tipos.entries)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _periodo = Periodo.actual(e.key)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _periodo.tipo == e.key ? EsColor.gold.withValues(alpha: 0.16) : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: _periodo.tipo == e.key ? EsColor.gold.withValues(alpha: 0.7) : t.border),
                        ),
                        child: Text(e.value,
                            style: GoogleFonts.montserrat(
                                fontSize: 12,
                                fontWeight: _periodo.tipo == e.key ? FontWeight.w700 : FontWeight.w600,
                                color: _periodo.tipo == e.key ? t.goldTexto : t.subtle)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Periodo anterior',
                icon: Icon(Icons.chevron_left_rounded, color: t.fg),
                onPressed: () => setState(() => _periodo = _periodo.anterior),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(_periodo.etiqueta, style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 14)),
                    Text(
                      _periodo.enCurso
                          ? 'En curso · se compara con ${_periodo.anterior.etiqueta.toLowerCase()}'
                          : 'Se compara con ${_periodo.anterior.etiqueta.toLowerCase()}',
                      textAlign: TextAlign.center,
                      style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Periodo siguiente',
                icon: Icon(Icons.chevron_right_rounded, color: siguiente.esFuturo ? t.border : t.fg),
                onPressed: siguiente.esFuturo ? null : () => setState(() => _periodo = siguiente),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 2. INGRESOS POR REMISIONES
  // ============================================================
  Widget _ingresos(EsTema t, Dashboard db) {
    final lista = !_porRemisiones
        ? db.ingresosDe(_periodo)
        : (_ultimas == 0 ? db.elegidas(_elegidas) : db.ultimas(_ultimas));
    final anterior = _porRemisiones ? null : db.ingresosDe(_periodo.anterior);
    double suma(List<IngresoRemision> l, double Function(IngresoRemision) f) =>
        l.fold<double>(0, (s, i) => s + f(i));
    final ingresos = suma(lista, (i) => i.valor);
    final pagado = suma(lista, (i) => i.pagado);
    final pendiente = ingresos - pagado;
    final conSaldo = lista.where((i) => i.pendiente > 0).length;
    final prendas = lista.fold<int>(0, (s, i) => s + i.prendas);

    // Gráfica: por tramo del periodo, o una barra por remisión
    final etiquetas = <String>[];
    final pagados = <double>[];
    final pendientes = <double>[];
    if (_porRemisiones) {
      for (final i in lista.reversed) {
        etiquetas.add(i.idRemision.replaceFirst('REM-', ''));
        pagados.add(i.pagado);
        pendientes.add(i.pendiente);
      }
    } else {
      for (final tr in _periodo.tramos) {
        final en = lista.where((i) => !i.fecha.isBefore(tr.$2) && !i.fecha.isAfter(tr.$3)).toList();
        etiquetas.add(tr.$1);
        pagados.add(suma(en, (i) => i.pagado));
        pendientes.add(suma(en, (i) => i.pendiente));
      }
    }

    final etiquetaModo = !_porRemisiones
        ? _periodo.etiqueta
        : _ultimas == 0
            ? '${_elegidas.length} remisión${_elegidas.length == 1 ? '' : 'es'} elegida${_elegidas.length == 1 ? '' : 's'}'
            : (_ultimas == 1 ? 'Última remisión entregada' : 'Últimas $_ultimas remisiones entregadas');

    return _Seccion(
      titulo: 'Ingresos por remisiones',
      descripcion: '$etiquetaModo · solo lo que entra por las remisiones entregadas (no resta compras ni gastos).',
      icono: Icons.account_balance_wallet_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Por periodo'), icon: Icon(Icons.date_range_rounded, size: 16)),
              ButtonSegment(value: true, label: Text('Por remisiones'), icon: Icon(Icons.receipt_long_outlined, size: 16)),
            ],
            selected: {_porRemisiones},
            showSelectedIcon: false,
            style: ButtonStyle(
              textStyle: WidgetStatePropertyAll(GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.w700)),
              foregroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? t.goldTexto : t.subtle),
              backgroundColor: WidgetStateProperty.resolveWith((s) =>
                  s.contains(WidgetState.selected) ? EsColor.gold.withValues(alpha: 0.16) : Colors.transparent),
              side: WidgetStatePropertyAll(BorderSide(color: t.border)),
            ),
            onSelectionChanged: (v) => setState(() => _porRemisiones = v.first),
          ),
          if (_porRemisiones) ...[
            const SizedBox(height: 10),
            EsFiltros(
              opciones: const ['Última', 'Últimas 5', 'Últimas 10', 'Últimas 20', 'Elegir remisiones…'],
              seleccion: switch (_ultimas) {
                1 => 'Última',
                5 => 'Últimas 5',
                10 => 'Últimas 10',
                20 => 'Últimas 20',
                _ => 'Elegir remisiones…',
              },
              onCambiar: (v) {
                if (v == 'Elegir remisiones…') {
                  _elegirRemisiones(context);
                } else {
                  setState(() => _ultimas = switch (v) { 'Última' => 1, 'Últimas 10' => 10, 'Últimas 20' => 20, _ => 5 });
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          _GridKpis(kpis: [
            _Kpi('Ingresos', pesos(ingresos), 'Valor de las remisiones entregadas',
                variacion: anterior == null ? null : variacion(ingresos, suma(anterior, (i) => i.valor))),
            _Kpi('Pagado', pesos(pagado), ingresos == 0 ? '—' : '${(pagado / ingresos * 100).round()} % de los ingresos',
                variacion: anterior == null ? null : variacion(pagado, suma(anterior, (i) => i.pagado))),
            _Kpi('Pendiente de pago', pesos(pendiente),
                conSaldo == 0 ? 'Todo está pagado' : '$conSaldo remisión${conSaldo == 1 ? '' : 'es'} con saldo',
                onTap: () => _ir('entregas')),
            _Kpi('Promedio por remisión', lista.isEmpty ? '—' : pesos(ingresos / lista.length),
                '${lista.length} remisión${lista.length == 1 ? '' : 'es'} · ${numero(prendas)} prendas'),
          ]),
          const SizedBox(height: 12),
          _TarjetaGrafica(
            titulo: _porRemisiones ? 'Ingresos por remisión' : 'Ingresos por ${_periodo.unidadTramo.toLowerCase()}',
            leyenda: const [('Pagado', EsColor.success), ('Pendiente', EsColor.warning)],
            child: _GraficaBarras(
              etiquetas: etiquetas,
              series: [(EsColor.success, pagados), (EsColor.warning, pendientes)],
              formato: (v) => pesos(v),
            ),
          ),
          const SizedBox(height: 12),
          _TarjetaLista(
            titulo: 'Remisiones incluidas',
            icono: Icons.receipt_long_outlined,
            vacio: 'No hay remisiones entregadas en este periodo.',
            filas: [
              for (final i in lista)
                _FilaLista(
                  izquierda: '${i.idRemision} · ${i.cliente}',
                  sub: '${fechaCorta(isoFecha(i.fecha))} · ${i.prendas} prendas'
                      '${i.pendiente > 0 ? ' · saldo ${pesos(i.pendiente)}' : ''}',
                  derecha: pesos(i.valor),
                  pill: (i.estadoPago, i.estadoPago == 'Pagada' ? EsColor.success : EsColor.warning),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _elegirRemisiones(BuildContext context) {
    final todas = Dashboard(_datos).ultimas(1000);
    final marcadas = {..._elegidas};
    var busqueda = '';
    mostrarHoja<void>(
      context,
      titulo: 'Elegir remisiones',
      subtitulo: 'Marca hasta 20 remisiones entregadas',
      icono: Icons.checklist_rounded,
      contenido: (ctx, refrescar) {
        final t = EsTema.of(ctx);
        final q = busqueda.toLowerCase();
        final visibles = todas
            .where((i) => q.isEmpty || '${i.idRemision} ${i.cliente}'.toLowerCase().contains(q))
            .toList();
        return Column(
          children: [
            EsBuscador(hint: 'Buscar remisión o cliente', onChanged: (v) => refrescar(() => busqueda = v)),
            const SizedBox(height: 8),
            for (final i in visibles)
              CheckboxListTile(
                value: marcadas.contains(i.idRemision),
                activeColor: EsColor.gold,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${i.idRemision} · ${i.cliente}', style: EsTexto.cuerpoFuerte(t.fg)),
                subtitle: Text('${fechaCorta(isoFecha(i.fecha))} · ${pesos(i.valor)}', style: EsTexto.pequeno(t.subtle)),
                onChanged: (v) => refrescar(() {
                  if (v == true && marcadas.length < 20) {
                    marcadas.add(i.idRemision);
                  } else {
                    marcadas.remove(i.idRemision);
                  }
                }),
              ),
          ],
        );
      },
      pie: (ctx, refrescar) => EsBotonPrincipal(
        texto: marcadas.isEmpty ? 'Elige al menos una' : 'Ver ${marcadas.length} remisión${marcadas.length == 1 ? '' : 'es'}',
        icono: Icons.check_rounded,
        onPressed: marcadas.isEmpty
            ? null
            : () {
                setState(() {
                  _elegidas
                    ..clear()
                    ..addAll(marcadas);
                  _ultimas = 0;
                });
                Navigator.pop(ctx);
              },
      ),
    );
  }

  // ============================================================
  // 3. PRODUCCIÓN
  // ============================================================
  Widget _produccion(EsTema t, Dashboard db) {
    final p = _periodo;
    final unidades = db.unidadesConfeccionadas(p.desde, p.hasta);
    final unidadesAnt = db.unidadesConfeccionadas(p.anterior.desde, p.anterior.hasta);
    final entregas = db.entregasDe(p);
    final prendas = entregas.fold<int>(0, (s, e) => s + e.cantidadEntregada);
    final prendasAnt = db.entregasDe(p.anterior).fold<int>(0, (s, e) => s + e.cantidadEntregada);
    final (aTiempo, tarde) = db.entregasATiempo(p);
    final dias = db.diasPromedio(p);
    final porEmpleado = db.unidadesPorEmpleado(p);

    return _Seccion(
      titulo: 'Producción',
      descripcion: p.etiqueta,
      icono: Icons.factory_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GridKpis(kpis: [
            _Kpi('Unidades confeccionadas', '${numero(unidades)} unds', 'Reportadas en el registro diario',
                variacion: variacion(unidades, unidadesAnt), onTap: () => _ir('registro')),
            _Kpi('Prendas entregadas', '${numero(prendas)} unds',
                '${entregas.length} ${entregas.length == 1 ? 'remisión entregada' : 'remisiones entregadas'}',
                variacion: variacion(prendas, prendasAnt)),
            _Kpi('Entregas a tiempo', aTiempo + tarde == 0 ? '—' : '${(aTiempo / (aTiempo + tarde) * 100).round()} %',
                '$aTiempo a tiempo · $tarde tarde'),
            _Kpi('Días por remisión', dias == null ? '—' : '${dias.toStringAsFixed(1)} días',
                'Promedio desde que llega hasta que se entrega'),
          ]),
          const SizedBox(height: 12),
          _TarjetaGrafica(
            titulo: 'Unidades confeccionadas',
            child: _GraficaBarras(
              etiquetas: [for (final tr in p.tramos) tr.$1],
              series: [
                (EsColor.purple, [for (final tr in p.tramos) db.unidadesConfeccionadas(tr.$2, tr.$3).toDouble()]),
              ],
              formato: (v) => '${numero(v)} unds',
            ),
          ),
          const SizedBox(height: 12),
          _TarjetaGrafica(
            titulo: 'Unidades por empleado',
            child: porEmpleado.isEmpty
                ? const _SinDatos()
                : _BarrasHorizontales(
                    filas: [for (final x in porEmpleado) (x.$1, x.$2.toDouble())],
                    color: EsColor.purple,
                    formato: (v) => numero(v),
                  ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 4. EMPLEADOS
  // ============================================================
  Widget _empleados(EsTema t, Dashboard db) {
    final p = _periodo;
    final asis = db.porcentajeAsistencia(p.desde, p.hasta);
    final asisAnt = db.porcentajeAsistencia(p.anterior.desde, p.anterior.hasta);
    final (_, faltas, novedades, horas) = db.resumenAsistencia(p.desde, p.hasta);
    final (_, _, _, horasAnt) = db.resumenAsistencia(p.anterior.desde, p.anterior.hasta);
    final desempeno = db.desempeno(p);
    final buenas = desempeno.fold<int>(0, (s, x) => s + x.unidades);
    final malas = desempeno.fold<int>(0, (s, x) => s + x.defectuosas);
    final mejores = db.mejorPorProceso(p);

    return _Seccion(
      titulo: 'Empleados',
      descripcion: '${p.etiqueta} · asistencia y desempeño',
      icono: Icons.how_to_reg_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GridKpis(kpis: [
            _Kpi('Hoy en el taller', '${db.enTaller} de ${db.activos}',
                '${db.conTarea} con tarea asignada${db.conNovedad > 0 ? ' · ${db.conNovedad} con permiso o incapacidad' : ''}'),
            _Kpi('Asistencia', asis == null ? '—' : '${asis.round()} %',
                '$faltas falta${faltas == 1 ? '' : 's'} · $novedades permiso${novedades == 1 ? '' : 's'}',
                variacion: asis == null || asisAnt == null ? null : asis - asisAnt, puntos: true),
            _Kpi('Horas trabajadas', '${numero(horas.round())} h',
                desempeno.isEmpty ? 'Según las marcaciones' : 'Promedio ${numero((horas / desempeno.length).round())} h por empleado',
                variacion: variacion(horas, horasAnt)),
            _Kpi('Calidad de la producción', buenas + malas == 0 ? '—' : '${(buenas / (buenas + malas) * 100).toStringAsFixed(1)} %',
                '${numero(buenas)} buenas · ${numero(malas)} defectuosas'),
          ]),
          const SizedBox(height: 12),
          _TarjetaGrafica(
            titulo: 'Asistencia por ${p.unidadTramo.toLowerCase()}',
            child: _GraficaBarras(
              etiquetas: [for (final tr in p.tramos) tr.$1],
              series: [
                (EsColor.info, [for (final tr in p.tramos) db.porcentajeAsistencia(tr.$2, tr.$3) ?? 0]),
              ],
              formato: (v) => '${v.round()} %',
              maximo: 100,
            ),
          ),
          if (mejores.isNotEmpty) ...[
            const SizedBox(height: 12),
            _TarjetaLista(
              titulo: 'Quién rinde mejor en cada proceso',
              icono: Icons.emoji_events_outlined,
              vacio: '',
              filas: [
                for (final m in mejores)
                  _FilaLista(izquierda: m.$1, sub: m.$2, derecha: '${numero(m.$3)} unds'),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _TarjetaLista(
            titulo: 'Desempeño por empleado',
            icono: Icons.military_tech_outlined,
            vacio: 'Sin registros en este periodo.',
            filas: [
              for (final x in desempeno)
                _FilaLista(
                  izquierda: x.empleado.nombre,
                  sub: [
                    if (x.procesoPrincipal != null) x.procesoPrincipal!,
                    'Asistencia ${x.asistencia == null ? '—' : '${x.asistencia!.round()} %'}',
                    'Calidad ${x.calidad == null ? '—' : '${x.calidad!.round()} %'}',
                    if (x.unidadesPorDia != null) '${x.unidadesPorDia!.toStringAsFixed(1)} unds/día',
                    if (x.defectuosas > 0) '${x.defectuosas} defect.',
                  ].join(' · '),
                  derecha: '${numero(x.unidades)} unds',
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 5. CLIENTES
  // ============================================================
  Widget _clientes(EsTema t, Dashboard db) {
    final top = db.topClientes(_periodo);
    final recibidas = db.remisionesRecibidas(_periodo);
    final porEstado = <String, (int, int)>{};
    for (final r in recibidas) {
      final a = porEstado[r.estado] ?? (0, 0);
      porEstado[r.estado] = (a.$1 + 1, a.$2 + r.totalPrendas);
    }
    return _Seccion(
      titulo: 'Clientes',
      descripcion: _periodo.etiqueta,
      icono: Icons.groups_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TarjetaGrafica(
            titulo: 'Clientes con más ingresos',
            child: top.isEmpty
                ? const _SinDatos()
                : Column(
                    children: [
                      for (var i = 0; i < top.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 11,
                                    backgroundColor: EsColor.gold.withValues(alpha: 0.16),
                                    child: Text('${i + 1}', style: EsTexto.pill(t.goldTexto).copyWith(fontSize: 10)),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(top[i].$1,
                                        maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg)),
                                  ),
                                  Text(pesos(top[i].$2), style: EsTexto.cuerpoFuerte(t.fg)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: top[i].$5 / 100,
                                  minHeight: 6,
                                  backgroundColor: t.inputBg,
                                  color: EsColor.gold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${top[i].$5.toStringAsFixed(1)} % · ${numero(top[i].$3)} prendas · ${top[i].$4} entrega${top[i].$4 == 1 ? '' : 's'}',
                                style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          _TarjetaGrafica(
            titulo: 'Remisiones recibidas · ${recibidas.length}',
            child: porEstado.isEmpty
                ? const _SinDatos()
                : Column(
                    children: [
                      for (final e in EstadoRemision.todos)
                        if (porEstado[e] != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(color: _colorEstado(e), shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(e, style: EsTexto.cuerpo(t.fg))),
                                Text('${porEstado[e]!.$1}', style: EsTexto.cuerpoFuerte(t.fg)),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 86,
                                  child: Text('${numero(porEstado[e]!.$2)} prendas',
                                      textAlign: TextAlign.right, style: EsTexto.pequeno(t.subtle)),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  static Color _colorEstado(String e) => switch (e) {
        EstadoRemision.pendiente => EsColor.warning,
        EstadoRemision.aprobada => EsColor.info,
        EstadoRemision.rechazada => EsColor.danger,
        EstadoRemision.enProduccion => EsColor.purple,
        EstadoRemision.terminada => EsColor.success,
        _ => EsColor.gold,
      };

  // ============================================================
  // 6. REMISIONES EN PROCESO
  // ============================================================
  Widget _remisionesEnProceso(EsTema t, Dashboard db) {
    final enProceso = _datos.remisiones
        .where((r) => [
              EstadoRemision.pendiente,
              EstadoRemision.aprobada,
              EstadoRemision.enProduccion,
              EstadoRemision.terminada,
            ].contains(r.estado))
        .toList()
      ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    final chips = <(String, String, String)>[
      ('todas', 'Todas', ''),
      ('aprobar', 'Por aprobar', EstadoRemision.pendiente),
      ('aprobadas', 'Aprobadas', EstadoRemision.aprobada),
      ('produccion', 'En producción', EstadoRemision.enProduccion),
      ('listas', 'Para entregar', EstadoRemision.terminada),
    ];
    final estadoFiltro = chips.firstWhere((c) => c.$1 == _filtroProceso).$3;
    final lista = estadoFiltro.isEmpty ? enProceso : enProceso.where((r) => r.estado == estadoFiltro).toList();
    final hoy = DateTime.now();

    return _Seccion(
      titulo: 'Remisiones en proceso',
      descripcion: 'Por aprobar, aprobadas, en producción o listas para entregar.',
      icono: Icons.description_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = chips[i];
                final n = c.$3.isEmpty ? enProceso.length : enProceso.where((r) => r.estado == c.$3).length;
                final activo = _filtroProceso == c.$1;
                final color = c.$3.isEmpty ? EsColor.gold : _colorEstado(c.$3);
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _filtroProceso = c.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: activo ? color.withValues(alpha: 0.16) : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: activo ? color : t.border),
                    ),
                    child: Text('${c.$2} ($n)',
                        style: GoogleFonts.montserrat(
                            fontSize: 11.5, fontWeight: FontWeight.w700,
                            color: activo ? (color == EsColor.gold ? t.goldTexto : color) : t.subtle)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            _SinDatos(texto: _filtroProceso == 'aprobar' ? 'No hay remisiones por aprobar' : 'No hay remisiones en proceso')
          else
            for (final r in lista.take(6)) ...[
              _TarjetaRemisionProceso(
                r: r,
                produccion: r.estado == EstadoRemision.enProduccion ? _datos.produccionDeRemision(r.id) : null,
                atrasada: DateTime.parse(r.fechaEntrega).isBefore(DateTime(hoy.year, hoy.month, hoy.day)),
                color: _colorEstado(r.estado),
                onTap: () => _ir(r.estado == EstadoRemision.enProduccion ? 'produccion' : 'remisiones'),
              ),
              const SizedBox(height: 10),
            ],
          if (lista.isNotEmpty)
            Row(
              children: [
                Text(lista.length > 6 ? 'Mostrando 6 de ${lista.length}' : '${lista.length} remisión${lista.length == 1 ? '' : 'es'}',
                    style: EsTexto.pequeno(t.subtle)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _ir('remisiones'),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: EsColor.gold),
                  label: Text('Ir a Remisiones', style: EsTexto.pill(t.goldTexto).copyWith(fontSize: 12)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TarjetaAtencion extends StatelessWidget {
  const _TarjetaAtencion({
    required this.titulo,
    required this.valor,
    required this.subtitulo,
    required this.icono,
    required this.color,
    required this.onTap,
    this.alerta,
    this.extra,
  });

  final String titulo, valor, subtitulo;
  final String? alerta;
  final IconData icono;
  final Color color;
  final VoidCallback onTap;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: EsTarjeta(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(11)),
              child: Icon(icono, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(titulo.toUpperCase(), style: EsTexto.etiqueta(t.subtle))),
                      Icon(Icons.chevron_right_rounded, size: 18, color: t.subtle),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(valor, style: GoogleFonts.montserrat(fontSize: 20, fontWeight: FontWeight.w800, color: t.fg)),
                  Text(subtitulo, style: EsTexto.pequeno(t.subtle)),
                  if (extra != null) extra!,
                  if (alerta != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 13, color: EsColor.danger),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(alerta!, style: EsTexto.pequeno(EsColor.danger).copyWith(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRemisionProceso extends StatelessWidget {
  const _TarjetaRemisionProceso({
    required this.r,
    required this.produccion,
    required this.atrasada,
    required this.color,
    required this.onTap,
  });

  final Remision r;
  final Produccion? produccion;
  final bool atrasada;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final icono = switch (r.estado) {
      EstadoRemision.pendiente => Icons.description_outlined,
      EstadoRemision.terminada => Icons.local_shipping_outlined,
      EstadoRemision.enProduccion => Icons.content_cut_rounded,
      _ => Icons.factory_outlined,
    };
    final nombre = switch (r.estado) {
      EstadoRemision.pendiente => 'Por aprobar',
      EstadoRemision.terminada => 'Para entregar',
      _ => r.estado,
    };
    return EsTarjeta(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                child: Icon(icono, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.id} · ${r.cliente}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 12.5)),
                    Text('Recibida ${fechaCorta(r.fechaRecibo)} · ${numero(r.totalPrendas)} prendas',
                        style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5)),
                  ],
                ),
              ),
            ],
          ),
          if (produccion != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: produccion!.porcentajeAvance / 100,
                minHeight: 6,
                backgroundColor: t.inputBg,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${produccion!.porcentajeAvance.round()} % · ${numero(produccion!.totalRealizado)} de ${numero(produccion!.totalAsignado)} unds',
              style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10),
            ),
          ],
          const SizedBox(height: 8),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 8),
          Row(
            children: [
              if (atrasada) ...[
                const Icon(Icons.warning_amber_rounded, size: 13, color: EsColor.danger),
                const SizedBox(width: 4),
              ],
              Text('Entrega ${fechaCorta(r.fechaEntrega)}',
                  style: EsTexto.pequeno(atrasada ? EsColor.danger : t.subtle).copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              EsPill(nombre, color: color),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PIEZAS DEL DASHBOARD
// ============================================================

/// Marco sutil de cada sección (igual que la web): línea dorada arriba, borde y un tinte
/// muy suave que se desvanece. Todas usan el dorado de la paleta.
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.icono, required this.child, this.descripcion});

  final String titulo;
  final String? descripcion;
  final IconData icono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final radio = BorderRadius.circular(20);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radio,
        border: Border.all(color: EsColor.gold.withValues(alpha: t.dark ? 0.19 : 0.14)),
      ),
      child: ClipRRect(
        borderRadius: radio,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: const Alignment(0, -0.2),
              colors: [EsColor.gold.withValues(alpha: t.dark ? 0.08 : 0.055), EsColor.gold.withValues(alpha: 0)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 3, color: EsColor.gold),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: EsColor.gold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(icono, color: EsColor.gold, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(titulo,
                                  style: GoogleFonts.montserrat(fontSize: 16, fontWeight: FontWeight.w800, color: t.fg)),
                              if (descripcion != null)
                                Text(descripcion!, style: EsTexto.pequeno(t.subtle).copyWith(height: 1.35)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Kpi {
  const _Kpi(this.titulo, this.valor, this.subtitulo, {this.variacion, this.onTap, this.puntos = false});
  final String titulo, valor, subtitulo;
  final double? variacion;
  final VoidCallback? onTap;

  /// La variación está en puntos porcentuales (ej. asistencia), no en %.
  final bool puntos;
}

/// KPIs en una cuadrícula de 2 columnas.
class _GridKpis extends StatelessWidget {
  const _GridKpis({required this.kpis});
  final List<_Kpi> kpis;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    Widget celda(_Kpi k) {
      final v = k.variacion;
      final sube = v != null && v >= 0;
      return EsTarjeta(
        onTap: k.onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k.titulo.toUpperCase(),
                maxLines: 2, overflow: TextOverflow.ellipsis, style: EsTexto.etiqueta(t.subtle).copyWith(fontSize: 9.5)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(k.valor, style: GoogleFonts.montserrat(fontSize: 19, fontWeight: FontWeight.w800, color: t.fg)),
            ),
            if (v != null)
              Text(
                '${sube ? '▲' : '▼'} ${v.abs().toStringAsFixed(v.abs() < 10 ? 1 : 0)}${k.puntos ? ' pts' : ' %'}',
                style: EsTexto.pill(sube ? EsColor.success : EsColor.danger).copyWith(fontSize: 10.5),
              ),
            const SizedBox(height: 2),
            Text(k.subtitulo, maxLines: 3, overflow: TextOverflow.ellipsis,
                style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5)),
          ],
        ),
      );
    }

    final filas = <Widget>[];
    for (var i = 0; i < kpis.length; i += 2) {
      filas.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: celda(kpis[i])),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < kpis.length ? celda(kpis[i + 1]) : const SizedBox()),
          ],
        ),
      ));
      if (i + 2 < kpis.length) filas.add(const SizedBox(height: 10));
    }
    return Column(children: filas);
  }
}

class _TarjetaGrafica extends StatelessWidget {
  const _TarjetaGrafica({required this.titulo, required this.child, this.leyenda = const []});
  final String titulo;
  final Widget child;
  final List<(String, Color)> leyenda;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return EsTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: EsTexto.cuerpoFuerte(t.fg)),
          if (leyenda.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              children: [
                for (final l in leyenda)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: l.$2, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 5),
                      Text(l.$1, style: EsTexto.pequeno(t.subtle)),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Gráfica de barras (apiladas si hay varias series). Los ceros no dibujan nada.
/// Toca una barra para ver su valor.
class _GraficaBarras extends StatelessWidget {
  const _GraficaBarras({required this.etiquetas, required this.series, required this.formato, this.maximo});

  final List<String> etiquetas;
  final List<(Color, List<double>)> series;
  final String Function(double) formato;
  final double? maximo;

  /// Serie más alta con valor en la barra i.
  int _arriba(int i) {
    for (var j = series.length - 1; j >= 0; j--) {
      if (series[j].$2[i] > 0) return j;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    double totalDe(int i) => series.fold<double>(0, (s, x) => s + x.$2[i]);
    var max = maximo ?? 0;
    for (var i = 0; i < etiquetas.length; i++) {
      final v = totalDe(i);
      if (v > max) max = v;
    }
    if (etiquetas.isEmpty || max == 0) return const _SinDatos();
    const alto = 140.0;
    return SizedBox(
      height: alto + 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < etiquetas.length; i++)
            Expanded(
              child: Tooltip(
                triggerMode: TooltipTriggerMode.tap,
                message: '${etiquetas[i]}: ${formato(totalDe(i))}'
                    '${series.length > 1 ? '\n${[for (final s in series) formato(s.$2[i])].join(' + ')}' : ''}',
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: etiquetas.length > 8 ? 2 : 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Se dibuja de arriba hacia abajo: la última serie queda arriba
                      for (var j = series.length - 1; j >= 0; j--)
                        if (series[j].$2[i] > 0)
                          Container(
                            height: (series[j].$2[i] / max * alto).clamp(2.0, alto).toDouble(),
                            decoration: BoxDecoration(
                              color: series[j].$1,
                              // solo el segmento de arriba lleva las esquinas redondeadas
                              borderRadius: j == _arriba(i)
                                  ? const BorderRadius.vertical(top: Radius.circular(4))
                                  : null,
                            ),
                          ),
                      const SizedBox(height: 6),
                      Text(etiquetas[i],
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 9.5)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarrasHorizontales extends StatelessWidget {
  const _BarrasHorizontales({required this.filas, required this.color, required this.formato});
  final List<(String, double)> filas;
  final Color color;
  final String Function(double) formato;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final max = filas.fold<double>(0, (m, f) => f.$2 > m ? f.$2 : m);
    return Column(
      children: [
        for (final f in filas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: Text(f.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.pequeno(t.fg)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : f.$2 / max,
                      minHeight: 10,
                      backgroundColor: t.inputBg,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  child: Text(formato(f.$2), textAlign: TextAlign.right, style: EsTexto.pill(t.fg)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FilaLista {
  const _FilaLista({required this.izquierda, required this.sub, required this.derecha, this.pill});
  final String izquierda, sub, derecha;
  final (String, Color)? pill;
}

class _TarjetaLista extends StatelessWidget {
  const _TarjetaLista({required this.titulo, required this.icono, required this.filas, required this.vacio});
  final String titulo;
  final IconData icono;
  final List<_FilaLista> filas;
  final String vacio;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return EsTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icono, size: 17, color: EsColor.gold),
              const SizedBox(width: 6),
              Expanded(child: Text(titulo, style: EsTexto.cuerpoFuerte(t.fg))),
              Text('${filas.length}', style: EsTexto.pequeno(t.subtle)),
            ],
          ),
          const SizedBox(height: 8),
          if (filas.isEmpty)
            _SinDatos(texto: vacio)
          else
            for (var i = 0; i < filas.length; i++) ...[
              if (i > 0) Divider(height: 1, color: t.border),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(filas[i].izquierda,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 12.5)),
                          const SizedBox(height: 2),
                          Text(filas[i].sub, style: EsTexto.pequeno(t.subtle).copyWith(fontSize: 10.5)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(filas[i].derecha, style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 12.5)),
                        if (filas[i].pill != null) ...[
                          const SizedBox(height: 4),
                          EsPill(filas[i].pill!.$1, color: filas[i].pill!.$2),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _SinDatos extends StatelessWidget {
  const _SinDatos({this.texto = 'Sin datos en este periodo.'});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(child: Text(texto, textAlign: TextAlign.center, style: EsTexto.pequeno(t.subtle))),
    );
  }
}
