import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';
import '../../../operaciones/remisiones/views/remisiones_view.dart';
import '../widgets/produccion_card.dart';
import '../widgets/produccion_hojas.dart';

/// Detalle de una producción (igual al de la web): ficha técnica, avance, procesos,
/// tareas, reprocesos, piezas defectuosas y línea de tiempo.
/// En la app móvil NO se crea nada: no se asignan tareas nuevas, no se agregan procesos
/// ni se abren reprocesos. Sí se editan procesos y tareas, y se inicia o finaliza la producción.
class ProduccionDetalleView extends StatelessWidget {
  const ProduccionDetalleView({super.key, required this.idProduccion});

  final String idProduccion;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final datos = TallerDatos.instancia;
    return ListenableBuilder(
      listenable: datos,
      builder: (context, _) {
        final p = datos.produccion(idProduccion);
        if (p == null) {
          return Scaffold(appBar: AppBar(), body: const EsVacio(texto: 'La producción ya no existe.'));
        }
        return Scaffold(
          backgroundColor: t.bg,
          appBar: AppBar(
            backgroundColor: t.bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: t.fg),
            titleSpacing: 0,
            title: Text('Producción ${p.id}',
                style: GoogleFonts.montserrat(fontSize: 17, fontWeight: FontWeight.w800, color: t.fg)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2),
              child: Container(height: 2, color: EsColor.gold.withValues(alpha: 0.6)),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 32),
            children: [
              _Cabecera(p: p),
              const SizedBox(height: 14),
              _Avance(p: p),
              const SizedBox(height: 14),
              _Acciones(p: p),
              const SizedBox(height: 22),
              _Procesos(p: p),
              const SizedBox(height: 22),
              _Tallas(p: p),
              const SizedBox(height: 22),
              _Tareas(p: p),
              if (p.reprocesos.isNotEmpty) ...[
                const SizedBox(height: 22),
                _Reprocesos(p: p),
              ],
              const SizedBox(height: 22),
              _Defectuosas(p: p),
              const SizedBox(height: 22),
              const EsTituloSeccion('Seguimiento de estados', icono: Icons.history_rounded),
              LineaDeTiempo(
                pasos: p.seguimiento,
                colorDe: colorEstadoProduccion,
                inicio: 'Se creó al aprobar la remisión',
              ),
            ],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------
// Cabecera
// ------------------------------------------------------------
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final color = colorEstadoProduccion(p.estado);
    final atrasada = p.estado != EstadoProduccion.finalizada &&
        DateTime.parse(p.fechaEntrega).isBefore(DateTime.now().subtract(const Duration(days: 1)));
    return EsTarjeta(
      colorAcento: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: () => verDetalleRemision(context, p.remision),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EsIdBadge(p.idRemision, color: EsColor.info),
                    const SizedBox(width: 4),
                    const Icon(Icons.open_in_new_rounded, size: 14, color: EsColor.info),
                  ],
                ),
              ),
              const Spacer(),
              EsPill(p.estado, color: color, icono: iconoEstadoProduccion(p.estado)),
            ],
          ),
          const SizedBox(height: 10),
          Text(p.cliente, style: EsTexto.titulo(t.fg).copyWith(fontSize: 18)),
          if (atrasada) ...[
            const SizedBox(height: 6),
            const EsPill('Atrasada', color: EsColor.danger, icono: Icons.warning_amber_rounded),
          ],
          const SizedBox(height: 14),
          EsCuadriculaDatos(datos: [
            EsDato(etiqueta: 'Inicio', valor: fechaCorta(p.fechaInicio)),
            EsDato(etiqueta: 'Entrega pactada', valor: fechaCorta(p.fechaEntrega),
                colorValor: atrasada ? EsColor.danger : null),
            EsDato(etiqueta: 'Prendas pedidas', valor: '${p.totalPrendas}'),
            EsDato(etiqueta: 'Tareas', valor: '${p.asignaciones.length}'),
          ]),
          const SizedBox(height: 12),
          FichaTecnicaTile(ficha: p.fichaTecnica),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Avance
// ------------------------------------------------------------
class _Avance extends StatelessWidget {
  const _Avance({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final pct = p.porcentajeAvance;
    final color = EsBarraAvance.colorDe(pct);
    Widget cifra(String etiqueta, String valor, Color c) => Expanded(
          child: Column(
            children: [
              Text(valor, style: GoogleFonts.montserrat(fontSize: 17, fontWeight: FontWeight.w800, color: c)),
              const SizedBox(height: 2),
              Text(etiqueta.toUpperCase(),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: EsTexto.etiqueta(t.subtle).copyWith(fontSize: 9)),
            ],
          ),
        );
    return EsTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EsTituloSeccion('Avance', icono: Icons.trending_up_rounded),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${pct.toStringAsFixed(0)}%',
                  style: GoogleFonts.montserrat(fontSize: 34, fontWeight: FontWeight.w800, color: color, height: 1)),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${p.prendasTerminadas} de ${p.totalPrendas} prendas pasaron por todos sus procesos',
                      style: EsTexto.pequeno(t.subtle)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          EsBarraAvance(porcentaje: pct, mostrarTexto: false),
          const SizedBox(height: 14),
          Row(
            children: [
              cifra('Asignado', '${p.totalAsignado}', t.fg),
              cifra('Terminadas', '${p.totalRealizado}', EsColor.success),
              cifra('Defectuosas', '${p.totalDefectuoso}', EsColor.danger),
              cifra('Pendiente', '${p.totalPendiente}', EsColor.warning),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Iniciar / finalizar
// ------------------------------------------------------------
class _Acciones extends StatelessWidget {
  const _Acciones({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final datos = TallerDatos.instancia;
    if (p.estado == EstadoProduccion.finalizada) {
      return const EsAviso(
        texto: 'Producción finalizada. La remisión quedó "Terminada" y se envía a Remisiones de entrega desde Remisiones.',
        color: EsColor.success,
        icono: Icons.verified_rounded,
      );
    }
    if (p.estado == EstadoProduccion.porAsignar) {
      final motivo = datos.motivoNoIniciar(p);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (motivo != null) ...[
            EsAviso(
              texto: '$motivo Las tareas se asignan desde el aplicativo web.',
              color: EsColor.warning,
              icono: Icons.assignment_late_outlined,
            ),
            const SizedBox(height: 10),
          ],
          EsBotonPrincipal(
            texto: 'Iniciar producción',
            icono: Icons.play_arrow_rounded,
            onPressed: motivo != null
                ? null
                : () async {
                    final ok = await confirmar(
                      context,
                      titulo: '¿Iniciar la producción?',
                      mensaje: '${p.id} pasará a "En producción" y los operarios podrán reportar su avance.',
                      textoConfirmar: 'Sí, iniciar',
                      icono: Icons.play_arrow_rounded,
                    );
                    if (!ok || !context.mounted) return;
                    try {
                      datos.iniciar(p);
                      avisar(context, 'Producción ${p.id} iniciada: ya está En producción.');
                    } on ErrorTaller catch (e) {
                      avisar(context, e.mensaje, tipo: EsTipoAviso.error);
                    }
                  },
          ),
        ],
      );
    }
    final motivos = datos.motivosNoFinalizar(p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (motivos.isNotEmpty) ...[
          EsAviso(texto: 'Para finalizar: ${motivos.join(' ')}', color: EsColor.warning, icono: Icons.pending_actions_rounded),
          const SizedBox(height: 10),
        ],
        EsBotonPrincipal(
          texto: 'Finalizar producción',
          icono: Icons.flag_rounded,
          color: EsColor.success,
          onPressed: motivos.isNotEmpty
              ? null
              : () async {
                  final ok = await confirmar(
                    context,
                    titulo: '¿Finalizar la producción?',
                    mensaje: '${p.id} quedará "Finalizada" y la remisión ${p.idRemision} pasará a "Terminada". '
                        'Ya no se podrán reportar avances.',
                    textoConfirmar: 'Sí, finalizar',
                    color: EsColor.success,
                    icono: Icons.flag_rounded,
                  );
                  if (!ok || !context.mounted) return;
                  try {
                    datos.finalizar(p);
                    avisar(context, 'Producción ${p.id} finalizada. La remisión ${p.idRemision} quedó "Terminada".');
                  } on ErrorTaller catch (e) {
                    avisar(context, e.mensaje, tipo: EsTipoAviso.error);
                  }
                },
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// Procesos (se editan; agregarlos se hace en la web)
// ------------------------------------------------------------
class _Procesos extends StatelessWidget {
  const _Procesos({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final editable = p.estado != EstadoProduccion.finalizada && p.pasos.isNotEmpty;
    final faltantes = p.estado != EstadoProduccion.finalizada ? p.faltantes : <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsTituloSeccion(
          'Procesos de la ficha técnica',
          icono: Icons.route_rounded,
          derecha: editable
              ? TextButton.icon(
                  onPressed: () => abrirHojaProcesos(context, p),
                  icon: const Icon(Icons.edit_outlined, size: 16, color: EsColor.gold),
                  label: Text('Editar', style: EsTexto.pill(t.goldTexto)),
                )
              : null,
        ),
        if (p.pasos.isEmpty)
          const EsAviso(
            texto: 'Todavía no tiene procesos. Se definen en el aplicativo web viendo la ficha técnica.',
            color: EsColor.warning,
            icono: Icons.route_rounded,
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < p.pasos.length; i++)
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
                  decoration: BoxDecoration(
                    color: t.cardBg,
                    borderRadius: BorderRadius.circular(EsMedida.radioBoton),
                    border: Border.all(color: t.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: EsColor.gold,
                        child: Text('${i + 1}', style: EsTexto.pill(const Color(0xFF121212)).copyWith(fontSize: 10)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: Text(p.pasos[i].nombre, style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 12))),
                      if (p.pasos[i].veces > 1) ...[
                        const SizedBox(width: 6),
                        Text('×${p.pasos[i].veces}', style: EsTexto.pill(t.goldTexto)),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        if (faltantes.isNotEmpty) ...[
          const SizedBox(height: 12),
          EsAviso(
            texto: 'Falta asignar (desde la web):\n${faltantes.take(8).map((f) => '• $f').join('\n')}'
                '${faltantes.length > 8 ? '\n• y ${faltantes.length - 8} más' : ''}',
            color: EsColor.warning,
            icono: Icons.assignment_late_outlined,
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------
// Tallas
// ------------------------------------------------------------
class _Tallas extends StatelessWidget {
  const _Tallas({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsTituloSeccion('Tallas de la remisión', icono: Icons.straighten_rounded,
            derecha: Text('${p.lineas.length}', style: EsTexto.pequeno(t.subtle))),
        EsTarjeta(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < p.lineas.length; i++) ...[
                if (i > 0) Divider(height: 1, color: t.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            constraints: const BoxConstraints(minWidth: 34),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: EsColor.gold.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(p.lineas[i].talla, textAlign: TextAlign.center, style: EsTexto.pill(t.goldTexto)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(p.lineas[i].prenda,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg)),
                          ),
                          Text('${p.terminadasDe(p.lineas[i])}/${p.lineas[i].cantidad}', style: EsTexto.cuerpoFuerte(t.fg)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      EsBarraAvance(
                        porcentaje: p.lineas[i].cantidad == 0 ? 0 : p.terminadasDe(p.lineas[i]) / p.lineas[i].cantidad * 100,
                      ),
                      if (p.defectuosasDe(p.lineas[i]) > 0 || p.recuperadasDe(p.lineas[i]) > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${p.defectuosasDe(p.lineas[i])} defectuosas'
                          '${p.recuperadasDe(p.lineas[i]) > 0 ? ' · ${p.recuperadasDe(p.lineas[i])} recuperadas en reproceso' : ''}'
                          '${p.defectuosasDisponibles(p.lineas[i]) > 0 ? ' · ${p.defectuosasDisponibles(p.lineas[i])} por reprocesar' : ''}',
                          style: EsTexto.pequeno(EsColor.danger),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// Tareas (editar y eliminar; asignar nuevas se hace en la web)
// ------------------------------------------------------------
class _Tareas extends StatelessWidget {
  const _Tareas({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final normales = p.asignaciones.where((a) => a.reproceso == null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsTituloSeccion('Tareas asignadas', icono: Icons.engineering_outlined,
            derecha: Text('${normales.length}', style: EsTexto.pequeno(t.subtle))),
        if (normales.isEmpty)
          const EsVacio(texto: 'Aún no hay tareas. Se asignan desde el aplicativo web.', icono: Icons.assignment_outlined)
        else
          for (final a in normales) ...[
            TarjetaTarea(p: p, a: a),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class TarjetaTarea extends StatelessWidget {
  const TarjetaTarea({super.key, required this.p, required this.a});
  final Produccion p;
  final Asignacion a;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final lista = a.cantidadPendiente == 0;
    final editable = p.estado != EstadoProduccion.finalizada;
    Widget dato(IconData i, String s) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(i, size: 13, color: t.subtle),
            const SizedBox(width: 4),
            Flexible(child: Text(s, style: EsTexto.pequeno(t.subtle))),
          ],
        );
    return EsTarjeta(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EsIdBadge(a.id, color: EsColor.gris),
              const SizedBox(width: 8),
              Expanded(
                child: Text(a.paso.nombre,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg)),
              ),
              const SizedBox(width: 6),
              EsPill(lista ? 'Reportada' : '${a.cantidadPendiente} pend.',
                  color: lista ? EsColor.success : EsColor.warning),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              dato(Icons.person_outline_rounded, a.empleado.nombre),
              dato(Icons.precision_manufacturing_outlined, a.maquina.nombre),
              dato(Icons.checkroom_rounded, '${a.linea.prenda} ${a.linea.talla} · ${a.pieza}'),
              if (a.insumoNombre != null)
                dato(Icons.inventory_2_outlined,
                    '${a.insumoNombre} × ${a.cantidadInsumo}${a.insumoDelCliente ? ' (cliente)' : ''}'),
            ],
          ),
          const SizedBox(height: 10),
          EsBarraAvance(porcentaje: a.porcentaje),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Asignadas ${a.cantidadAsignada} · Terminadas ${a.cantidadRealizada}'
                  '${a.cantidadDefectuosa > 0 ? ' · Defect. ${a.cantidadDefectuosa}' : ''}',
                  style: EsTexto.pequeno(t.subtle),
                ),
              ),
              if (editable) ...[
                EsBotonCirculo(
                  icono: Icons.edit_outlined,
                  color: EsColor.gold,
                  tooltip: 'Editar tarea (ej. bajarle la cantidad)',
                  onTap: () => abrirHojaTarea(context, p, tarea: a),
                ),
                const SizedBox(width: 8),
                EsBotonCirculo(
                  icono: Icons.delete_outline_rounded,
                  color: EsColor.danger,
                  tooltip: a.cantidadReportada > 0 ? 'Ya tiene reportes' : 'Eliminar tarea',
                  onTap: a.cantidadReportada > 0 ? null : () => eliminarTarea(context, p, a),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Reprocesos (consulta; abrirlos se hace en la web)
// ------------------------------------------------------------
Color _colorSituacion(String s) => switch (s) {
      SituacionReproceso.enCurso => EsColor.warning,
      SituacionReproceso.terminado => EsColor.success,
      SituacionReproceso.cancelado => EsColor.danger,
      _ => EsColor.gris,
    };

class _Reprocesos extends StatelessWidget {
  const _Reprocesos({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsTituloSeccion('Reprocesos', icono: Icons.replay_rounded,
            derecha: Text('${p.reprocesos.length}', style: EsTexto.pequeno(t.subtle))),
        for (final r in p.reprocesos.reversed) ...[
          _TarjetaReproceso(p: p, r: r),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _TarjetaReproceso extends StatelessWidget {
  const _TarjetaReproceso({required this.p, required this.r});
  final Produccion p;
  final Reproceso r;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final situacion = p.situacionDe(r);
    final color = _colorSituacion(situacion);
    final tareas = p.asignaciones.where((a) => a.reproceso?.id == r.id).toList();
    final abierto = situacion == SituacionReproceso.porAsignar || situacion == SituacionReproceso.enCurso;
    return EsTarjeta(
      colorAcento: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Reproceso #${r.numero}', style: EsTexto.cuerpoFuerte(t.fg)),
              const Spacer(),
              EsPill(situacion, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${r.totalPiezas} piezas · '
            '${p.lineas.where((l) => (r.cantidades[l.id] ?? 0) > 0).map((l) => 'talla ${l.talla}: ${r.cantidades[l.id]}').join(', ')}',
            style: EsTexto.pequeno(t.subtle),
          ),
          Text('Procesos: ${r.pasos.map((x) => x.veces > 1 ? '${x.nombre} ×${x.veces}' : x.nombre).join(', ')}',
              style: EsTexto.pequeno(t.subtle)),
          Text('Abierto por ${r.creadoPor} · ${fechaHora(r.fecha)}', style: EsTexto.pequeno(t.subtle)),
          if (r.observacion != null) Text('Observación: ${r.observacion}', style: EsTexto.pequeno(t.subtle)),
          if (tareas.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final a in tareas) ...[
              TarjetaTarea(p: p, a: a),
              const SizedBox(height: 8),
            ],
          ],
          if (abierto && tareas.isEmpty && p.estado != EstadoProduccion.finalizada) ...[
            const SizedBox(height: 10),
            EsBotonBorde(
              texto: 'Cancelar reproceso',
              icono: Icons.block_rounded,
              color: EsColor.danger,
              onPressed: () => cancelarReproceso(context, p, r),
            ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Piezas defectuosas
// ------------------------------------------------------------
class _Defectuosas extends StatelessWidget {
  const _Defectuosas({required this.p});
  final Produccion p;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final lista = TallerDatos.instancia.defectuosasDe(p.idRemision);
    final total = lista.fold<int>(0, (s, d) => s + d.cantidad);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsTituloSeccion('Piezas defectuosas', icono: Icons.report_problem_outlined,
            derecha: total > 0 ? EsPill('$total', color: EsColor.danger) : null),
        if (lista.isEmpty)
          Text('No se han reportado piezas defectuosas.', style: EsTexto.cuerpo(t.subtle))
        else
          for (final d in lista)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: EsColor.danger.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(EsMedida.radioBoton),
                border: Border.all(color: EsColor.danger.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: EsColor.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${d.cantidad}', style: EsTexto.cuerpoFuerte(EsColor.danger)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d.prenda} ${d.talla} · ${d.paso}', style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 12.5)),
                        Text('${d.empleado} · ${fechaHora(d.fecha)}', style: EsTexto.pequeno(t.subtle)),
                        if (d.motivo != null) Text('Motivo: ${d.motivo}', style: EsTexto.pequeno(t.subtle)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
