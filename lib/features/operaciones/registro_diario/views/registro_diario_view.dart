import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';

/// Registro diario (módulo de Camilo): historial de lo que reporta cada operario en su
/// jornada. En la app móvil no se crean registros: se consultan, se corrigen y se eliminan.
/// Cada cambio se refleja en la tarea y en la producción (Producción se actualiza sola).
class RegistroDiarioView extends StatefulWidget {
  const RegistroDiarioView({super.key});

  @override
  State<RegistroDiarioView> createState() => _RegistroDiarioViewState();
}

class _RegistroDiarioViewState extends State<RegistroDiarioView> {
  final _datos = TallerDatos.instancia;
  static const _periodos = ['Hoy', 'Últimos 7 días', 'Todos'];
  String _periodo = 'Últimos 7 días';
  String _busqueda = '';

  static DateTime _soloDia(DateTime f) => DateTime(f.year, f.month, f.day);

  bool _enPeriodo(RegistroDiario r) {
    final hoy = _soloDia(DateTime.now());
    final d = _soloDia(r.fecha);
    return switch (_periodo) {
      'Hoy' => d == hoy,
      'Últimos 7 días' => !d.isBefore(hoy.subtract(const Duration(days: 6))),
      _ => true,
    };
  }

  List<RegistroDiario> get _filtrados {
    final q = _busqueda.trim().toLowerCase();
    return _datos.registros.where((r) {
      if (!_enPeriodo(r)) return false;
      if (q.isEmpty) return true;
      return [r.id, r.empleado, r.idProduccion, r.idRemision, r.prenda, r.talla, r.paso,
              r.maquina, r.pieza, r.motivoDefecto ?? '']
          .any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  String _tituloDia(DateTime f) {
    final hoy = _soloDia(DateTime.now());
    final d = _soloDia(f);
    if (d == hoy) return 'Hoy';
    if (d == hoy.subtract(const Duration(days: 1))) return 'Ayer';
    return fechaCorta(isoFecha(d));
  }

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _datos,
          builder: (context, _) {
            final lista = _filtrados;
            final hoy = _soloDia(DateTime.now());
            final deHoy = _datos.registros.where((r) => _soloDia(r.fecha) == hoy);
            final terminadasHoy = deHoy.fold<int>(0, (s, r) => s + r.cantidad);
            final defectuosasHoy = deHoy.fold<int>(0, (s, r) => s + r.cantidadDefectuosa);
            final porReportar =
                _datos.tareasAbiertas.fold<int>(0, (s, a) => s + a.cantidadPendiente);

            // Agrupar por día
            final grupos = <String, List<RegistroDiario>>{};
            for (final r in lista) {
              grupos.putIfAbsent(_tituloDia(r.fecha), () => []).add(r);
            }

            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 14),
                  sliver: SliverToBoxAdapter(
                    child: EsEncabezado(
                      titulo: 'Registro diario',
                      subtitulo: 'Historial de lo que reporta cada operario en su jornada. Toca un registro para corregirlo.',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFilaKpis(kpis: [
                    EsKpi(etiqueta: 'Reportes hoy', valor: '${deHoy.length}', color: EsColor.gold),
                    EsKpi(etiqueta: 'Terminadas hoy', valor: '$terminadasHoy', color: EsColor.success),
                    EsKpi(etiqueta: 'Defectuosas hoy', valor: '$defectuosasHoy', color: EsColor.danger),
                    EsKpi(
                      etiqueta: 'Por reportar',
                      valor: '$porReportar',
                      color: EsColor.warning,
                      nota: '${_datos.tareasAbiertas.length} tareas abiertas',
                    ),
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(EsMedida.margen, 14, EsMedida.margen, 12),
                  sliver: SliverToBoxAdapter(
                    child: EsBuscador(
                      hint: 'Buscar operario, producción, prenda...',
                      onChanged: (v) => setState(() => _busqueda = v),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFiltros(
                    opciones: _periodos,
                    seleccion: _periodo,
                    onCambiar: (v) => setState(() => _periodo = v),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                if (lista.isEmpty)
                  SliverToBoxAdapter(
                    child: EsVacio(
                      texto: _periodo == 'Hoy'
                          ? 'Hoy todavía no hay reportes.'
                          : 'No hay registros que coincidan con la búsqueda.',
                      icono: Icons.assignment_outlined,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(EsMedida.margen, 0, EsMedida.margen, 24),
                    sliver: SliverList.list(
                      children: [
                        for (final g in grupos.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 14, bottom: 8),
                            child: EsTituloSeccion(
                              g.key,
                              derecha: Text(
                                '${g.value.fold<int>(0, (s, r) => s + r.cantidad)} terminadas',
                                style: EsTexto.pequeno(t.subtle),
                              ),
                            ),
                          ),
                          for (final r in g.value) ...[
                            _TarjetaRegistro(r: r, onTap: () => _verRegistro(context, r)),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------- Detalle de un registro ----------
  void _verRegistro(BuildContext context, RegistroDiario r) {
    final editable = _datos.sePuedeModificar(r);
    mostrarHoja<void>(
      context,
      titulo: 'Registro ${r.id}',
      subtitulo: fechaHora(r.fecha),
      icono: Icons.assignment_turned_in_outlined,
      contenido: (ctx, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EsIdBadge(r.idProduccion),
                const SizedBox(width: 6),
                EsIdBadge(r.idRemision, color: EsColor.info),
              ],
            ),
            const SizedBox(height: 14),
            EsCuadriculaDatos(datos: [
              EsDato(etiqueta: 'Operario', valor: r.empleado),
              EsDato(etiqueta: 'Máquina', valor: r.maquina),
              EsDato(etiqueta: 'Proceso', valor: r.paso),
              EsDato(etiqueta: 'Prenda y talla', valor: '${r.prenda} ${r.talla}'),
              EsDato(etiqueta: 'Pieza', valor: r.pieza),
              EsDato(etiqueta: 'Pendiente en la tarea', valor: '${r.asignacion.cantidadPendiente}'),
              EsDato(etiqueta: 'Terminadas', valor: '${r.cantidad}', colorValor: EsColor.success),
              EsDato(
                  etiqueta: 'Defectuosas',
                  valor: '${r.cantidadDefectuosa}',
                  colorValor: r.cantidadDefectuosa > 0 ? EsColor.danger : null),
            ]),
            if (r.motivoDefecto != null) ...[
              const SizedBox(height: 12),
              EsAviso(
                texto: 'Motivo del defecto: ${r.motivoDefecto}',
                color: EsColor.danger,
                icono: Icons.report_problem_outlined,
              ),
            ],
            if (!editable) ...[
              const SizedBox(height: 12),
              EsAviso(
                texto: 'La producción ${r.idProduccion} ya no está en curso: este registro no se puede corregir ni eliminar.',
              ),
            ],
          ],
        );
      },
      pie: editable
          ? (ctx, _) => Row(
                children: [
                  Expanded(
                    child: EsBotonBorde(
                      texto: 'Eliminar',
                      icono: Icons.delete_outline_rounded,
                      color: EsColor.danger,
                      onPressed: () async {
                        final ok = await confirmar(
                          ctx,
                          titulo: '¿Eliminar el registro?',
                          mensaje:
                              'Se restan ${r.cantidad} terminadas y ${r.cantidadDefectuosa} defectuosas de la tarea. Esta acción no se puede deshacer.',
                          textoConfirmar: 'Sí, eliminar',
                          color: EsColor.danger,
                          icono: Icons.delete_outline_rounded,
                        );
                        if (!ok || !ctx.mounted) return;
                        try {
                          _datos.eliminarRegistro(r);
                          Navigator.pop(ctx);
                          avisar(context, 'Registro ${r.id} eliminado.');
                        } on ErrorTaller catch (e) {
                          avisar(ctx, e.mensaje, tipo: EsTipoAviso.error);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: EsBotonPrincipal(
                      texto: 'Corregir',
                      icono: Icons.edit_outlined,
                      onPressed: () {
                        Navigator.pop(ctx);
                        _abrirReporte(context, corregir: r);
                      },
                    ),
                  ),
                ],
              )
          : null,
    );
  }

  // ---------- Reportar avance / corregir ----------
  void _abrirReporte(BuildContext context, {RegistroDiario? corregir}) {
    final tareas = _datos.tareasAbiertas;
    if (corregir == null && tareas.isEmpty) {
      avisar(context, 'No hay tareas abiertas: todas las producciones en curso están reportadas.',
          tipo: EsTipoAviso.info);
      return;
    }
    Asignacion? tarea = corregir?.asignacion;
    final cTerminadas = TextEditingController(text: corregir == null ? '' : '${corregir.cantidad}');
    final cDefectuosas =
        TextEditingController(text: corregir == null ? '' : '${corregir.cantidadDefectuosa}');
    final cMotivo = TextEditingController(text: corregir?.motivoDefecto ?? '');
    String? error;
    bool intento = false;

    int n(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

    String? validar() {
      if (tarea == null) return 'Elige la tarea que vas a reportar.';
      return _datos.validarReporte(tarea!, n(cTerminadas), n(cDefectuosas), anterior: corregir);
    }

    mostrarHoja<void>(
      context,
      titulo: corregir == null ? 'Reportar avance' : 'Corregir ${corregir.id}',
      subtitulo: corregir == null
          ? 'Lo que el operario terminó en su jornada'
          : 'Cambia las cantidades del reporte',
      icono: Icons.playlist_add_check_rounded,
      contenido: (ctx, refrescar) {
        final t = EsTema.of(ctx);
        void cambio() {
          if (intento) refrescar(() => error = validar());
        }

        final disponible = tarea == null
            ? 0
            : tarea!.cantidadPendiente +
                (corregir == null ? 0 : corregir.cantidad + corregir.cantidadDefectuosa);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EsEtiquetaCampo('Tarea *'),
            if (corregir != null)
              _ResumenTarea(a: corregir.asignacion)
            else
              DropdownButtonFormField<Asignacion>(
                initialValue: tarea,
                isExpanded: true,
                itemHeight: null,
                menuMaxHeight: 420,
                dropdownColor: t.cardBg,
                borderRadius: BorderRadius.circular(EsMedida.radioCard),
                decoration: esDecoracionCampo(ctx,
                    hint: 'Elige operario y tarea',
                    icono: Icons.engineering_outlined,
                    error: intento && tarea == null ? 'Elige la tarea que vas a reportar.' : null),
                selectedItemBuilder: (_) => [
                  for (final a in tareas)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('${a.empleado.nombre} · ${a.paso.nombre}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EsTexto.cuerpo(t.fg)),
                    ),
                ],
                items: [
                  for (final a in tareas)
                    DropdownMenuItem(
                      value: a,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: _ResumenTarea(a: a, compacto: true),
                      ),
                    ),
                ],
                onChanged: (a) => refrescar(() {
                  tarea = a;
                  if (intento) error = validar();
                }),
              ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EsEtiquetaCampo('Terminadas *'),
                      TextField(
                        controller: cTerminadas,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 15),
                        onChanged: (_) => cambio(),
                        decoration: esDecoracionCampo(ctx, hint: '0', icono: Icons.check_circle_outline_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EsEtiquetaCampo('Defectuosas *'),
                      TextField(
                        controller: cDefectuosas,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 15),
                        onChanged: (_) => refrescar(() {
                          if (intento) error = validar();
                        }),
                        decoration: esDecoracionCampo(ctx, hint: '0', icono: Icons.report_problem_outlined),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (tarea != null) ...[
              const SizedBox(height: 8),
              Text('Quedan $disponible unidad(es) por reportar en esta tarea.',
                  style: EsTexto.pequeno(t.subtle)),
            ],
            if (n(cDefectuosas) > 0) ...[
              const SizedBox(height: 16),
              const EsEtiquetaCampo('Motivo del defecto'),
              TextField(
                controller: cMotivo,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                style: EsTexto.cuerpo(t.fg),
                decoration: esDecoracionCampo(ctx,
                    hint: 'Ej. le faltaron 2 mm', icono: Icons.notes_rounded),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              EsAviso(texto: error!, color: EsColor.danger, icono: Icons.error_outline_rounded),
            ],
            const SizedBox(height: 10),
            Text('Las terminadas y las defectuosas pueden ser 0, pero no las dos.',
                style: EsTexto.pequeno(t.subtle)),
          ],
        );
      },
      pie: (ctx, refrescar) => EsBotonPrincipal(
        texto: corregir == null ? 'Guardar reporte' : 'Guardar corrección',
        icono: Icons.save_outlined,
        onPressed: () {
          intento = true;
          final e = validar();
          if (e != null) {
            refrescar(() => error = e);
            return;
          }
          try {
            final motivo = cMotivo.text;
            if (corregir == null) {
              final r = _datos.registrarAvance(tarea!, n(cTerminadas), n(cDefectuosas), motivo: motivo);
              Navigator.pop(ctx);
              avisar(context, 'Avance de ${r.empleado} guardado (${r.id}).');
            } else {
              _datos.corregirRegistro(corregir, n(cTerminadas), n(cDefectuosas), motivo: motivo);
              Navigator.pop(ctx);
              avisar(context, 'Registro ${corregir.id} corregido.');
            }
          } on ErrorTaller catch (ex) {
            refrescar(() => error = ex.mensaje);
          }
        },
      ),
    );
  }
}

/// Resumen de una tarea (en la lista desplegable y al corregir).
class _ResumenTarea extends StatelessWidget {
  const _ResumenTarea({required this.a, this.compacto = false});

  final Asignacion a;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(a.empleado.nombre,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg)),
            ),
            Text('${a.cantidadPendiente} pend.', style: EsTexto.pill(EsColor.warning)),
          ],
        ),
        const SizedBox(height: 2),
        Text('${a.idProduccion} · ${a.paso.nombre}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.pequeno(t.subtle)),
        Text('${a.linea.prenda} ${a.linea.talla} · ${a.pieza} · ${a.maquina.nombre}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.pequeno(t.subtle)),
      ],
    );
    if (compacto) return contenido;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.inputBg,
        borderRadius: BorderRadius.circular(EsMedida.radioInput),
        border: Border.all(color: t.border),
      ),
      child: contenido,
    );
  }
}

/// Tarjeta de un registro en la lista.
class _TarjetaRegistro extends StatelessWidget {
  const _TarjetaRegistro({required this.r, required this.onTap});

  final RegistroDiario r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final partes = r.empleado.split(' ');
    final iniciales = (partes.first[0] + (partes.length > 1 ? partes[1][0] : '')).toUpperCase();
    final h = r.fecha.hour % 12 == 0 ? 12 : r.fecha.hour % 12;
    final hora = '$h:${r.fecha.minute.toString().padLeft(2, '0')} ${r.fecha.hour < 12 ? 'a. m.' : 'p. m.'}';

    return EsTarjeta(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: EsColor.gold.withValues(alpha: 0.16),
            child: Text(iniciales,
                style: GoogleFonts.montserrat(
                    fontSize: 12, fontWeight: FontWeight.w800, color: t.goldTexto)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(r.empleado,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EsTexto.cuerpoFuerte(t.fg)),
                    ),
                    Text(hora, style: EsTexto.pequeno(t.subtle)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(r.paso,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.pequeno(t.fg)),
                Text('${r.prenda} ${r.talla} · ${r.idProduccion}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.pequeno(t.subtle)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    EsPill('${r.cantidad} terminadas', color: EsColor.success, icono: Icons.check_rounded),
                    if (r.cantidadDefectuosa > 0)
                      EsPill('${r.cantidadDefectuosa} defectuosas',
                          color: EsColor.danger, icono: Icons.close_rounded),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
