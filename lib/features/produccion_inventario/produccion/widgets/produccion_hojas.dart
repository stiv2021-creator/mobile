import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';

/// Formularios de Producción (igual que los modales de ProduccionView.tsx en la web),
/// SIN las opciones de crear: en la app móvil no se asignan tareas nuevas, no se agregan
/// procesos ni se abren reprocesos. Sí se editan procesos y tareas, se eliminan tareas
/// sin reportes y se cancelan reprocesos sin tareas.

final _datos = TallerDatos.instancia;

// ============================================================
// EDITAR TAREA
// ============================================================

void abrirHojaTarea(
  BuildContext context,
  Produccion p, {
  Asignacion? tarea,
  Reproceso? reproceso,
  LineaRemision? linea,
}) {
  final rep = tarea?.reproceso ?? reproceso;
  final pasos = rep?.pasos ?? p.pasos;
  final lineas = rep == null ? p.lineas : p.lineas.where((l) => (rep.cantidades[l.id] ?? 0) > 0).toList();
  if (pasos.isEmpty) {
    avisar(context, 'Primero define los procesos de la ficha técnica.', tipo: EsTipoAviso.info);
    return;
  }
  final b = tarea != null
      ? BorradorTarea.desde(tarea)
      : BorradorTarea(reproceso: rep, linea: linea ?? (lineas.isEmpty ? null : lineas.first), paso: pasos.first);
  final cCantidad = TextEditingController(text: b.cantidad == 0 ? '' : '${b.cantidad}');
  final cInsumo = TextEditingController(text: b.cantidadInsumo == 0 ? '' : '${b.cantidadInsumo}');
  String? error;
  var intento = false;

  String claveInsumo() => b.insumoId == null ? 'n' : '${b.insumoDelCliente ? 'c' : 't'}:${b.insumoId}';

  mostrarHoja<void>(
    context,
    titulo: tarea == null
        ? (rep == null ? 'Asignar tarea' : 'Asignar tarea · Reproceso #${rep.numero}')
        : 'Editar tarea ${tarea.id}',
    subtitulo: '${p.id} · ${p.cliente}',
    icono: Icons.engineering_outlined,
    contenido: (ctx, refrescar) {
      final t = EsTema.of(ctx);
      void revalidar() {
        b.cantidad = int.tryParse(cCantidad.text.trim()) ?? 0;
        b.cantidadInsumo = int.tryParse(cInsumo.text.trim()) ?? 0;
        if (intento) error = _datos.validarTarea(p, b, editando: tarea);
      }

      // Cupo del paso para la talla
      String? cupo;
      if (b.linea != null && b.paso != null) {
        final tope = p.topePaso(b.paso!, b.linea!, reproceso: rep);
        final usado = p.asignadoEn(b.paso!, b.linea!, excepto: tarea?.id);
        cupo = 'Tope ${b.paso!.nombre} talla ${b.linea!.talla}: $tope und · ya asignadas $usado · quedan ${tope - usado < 0 ? 0 : tope - usado}';
      }

      DropdownMenuItem<T> item<T>(T valor, String texto, {String? motivo}) => DropdownMenuItem<T>(
            value: valor,
            enabled: motivo == null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EsTexto.cuerpo(motivo == null ? t.fg : t.subtle)),
                if (motivo != null)
                  Text(motivo, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: EsTexto.pequeno(EsColor.danger).copyWith(fontSize: 10.5)),
              ],
            ),
          );

      Widget selector<T>(String etiqueta, IconData icono, T? valor, List<DropdownMenuItem<T>> items,
              ValueChanged<T?>? alCambiar) =>
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EsEtiquetaCampo(etiqueta),
                DropdownButtonFormField<T>(
                  // la clave cambia con el valor: si el formulario lo limpia, el campo se actualiza
                  key: ValueKey('$etiqueta|${valor.hashCode}'),
                  initialValue: valor,
                  isExpanded: true,
                  itemHeight: null,
                  dropdownColor: t.cardBg,
                  menuMaxHeight: 380,
                  borderRadius: BorderRadius.circular(EsMedida.radioCard),
                  decoration: esDecoracionCampo(ctx, icono: icono, hint: 'Selecciona'),
                  selectedItemBuilder: (_) => [
                    for (final it in items)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: DefaultTextStyle.merge(
                          style: EsTexto.cuerpo(t.fg),
                          child: it.child is Column ? (it.child as Column).children.first : it.child,
                        ),
                      ),
                  ],
                  items: items,
                  onChanged: alCambiar,
                ),
              ],
            ),
          );

      final yaReportada = tarea != null && tarea.cantidadReportada > 0;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (yaReportada) ...[
            EsAviso(
              texto: 'Esta tarea ya tiene ${tarea.cantidadReportada} und reportadas: solo puedes cambiar '
                  'la cantidad, la máquina o el insumo.',
              color: EsColor.warning,
            ),
            const SizedBox(height: 14),
          ],
          selector<LineaRemision>(
            'Talla *',
            Icons.straighten_rounded,
            b.linea,
            [
              for (final l in lineas)
                item(l, '${l.prenda} · talla ${l.talla} (${rep == null ? l.cantidad : rep.cantidades[l.id]} prendas)'),
            ],
            yaReportada ? null : (v) => refrescar(() { b.linea = v; revalidar(); }),
          ),
          selector<PasoProduccion>(
            'Proceso *',
            Icons.route_rounded,
            b.paso,
            [for (final x in pasos) item(x, x.veces > 1 ? '${x.nombre} ×${x.veces}' : x.nombre)],
            yaReportada
                ? null
                : (v) => refrescar(() {
                      b.paso = v;
                      // si la máquina elegida no sirve para el nuevo proceso, se limpia
                      if (b.maquina != null && v != null && v.maquinas.isNotEmpty && !v.maquinas.contains(b.maquina!.tipo)) {
                        b.maquina = null;
                      }
                      revalidar();
                    }),
          ),
          selector<String>(
            'Pieza *',
            Icons.extension_outlined,
            b.pieza,
            [for (final x in TallerDatos.tiposPieza) item(x, x)],
            yaReportada ? null : (v) => refrescar(() { b.pieza = v; revalidar(); }),
          ),
          selector<Empleado>(
            'Empleado *',
            Icons.person_outline_rounded,
            b.empleado,
            [
              for (final e in _datos.empleados)
                item(e, '${e.nombre} · ${e.cargo}',
                    motivo: tarea != null && tarea.empleado.id == e.id
                        ? null
                        : _datos.motivoEmpleadoNoDisponible(e, excepto: tarea?.id)),
            ],
            yaReportada ? null : (v) => refrescar(() { b.empleado = v; revalidar(); }),
          ),
          selector<Maquina>(
            'Máquina *',
            Icons.precision_manufacturing_outlined,
            b.maquina,
            [
              for (final m in _datos.maquinas)
                item(m, '${m.nombre} · ${m.tipo}',
                    motivo: tarea != null && tarea.maquina.id == m.id
                        ? null
                        : _datos.motivoMaquinaNoDisponible(m, b.paso, excepto: tarea?.id)),
            ],
            (v) => refrescar(() { b.maquina = v; revalidar(); }),
          ),
          const EsEtiquetaCampo('Cantidad asignada *'),
          TextField(
            controller: cCantidad,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 15),
            onChanged: (_) => refrescar(revalidar),
            decoration: esDecoracionCampo(ctx, hint: '0', icono: Icons.numbers_rounded),
          ),
          if (cupo != null) ...[
            const SizedBox(height: 6),
            Text(cupo, style: EsTexto.pequeno(t.subtle)),
          ],
          const SizedBox(height: 14),
          selector<String>(
            'Insumo (opcional)',
            Icons.inventory_2_outlined,
            claveInsumo(),
            [
              item('n', 'Sin insumo'),
              for (final i in _datos.insumosTaller)
                item('t:${i.id}', 'Taller · ${i.nombre} (${i.stock} ${i.unidad.toLowerCase()})',
                    motivo: i.stock <= 0 ? 'Sin stock' : null),
              for (final i in p.remision.insumos)
                item('c:${i.id}', 'Cliente · ${i.nombre} (disp. ${i.disponible})',
                    motivo: i.disponible <= 0 && b.insumoId != i.id ? 'Ya se usó todo' : null),
            ],
            (v) => refrescar(() {
              if (v == null || v == 'n') {
                b.insumoId = null;
                b.insumoDelCliente = false;
              } else {
                b.insumoDelCliente = v.startsWith('c:');
                b.insumoId = v.substring(2);
              }
              revalidar();
            }),
          ),
          if (b.insumoId != null) ...[
            const EsEtiquetaCampo('Cantidad de insumo *'),
            TextField(
              controller: cInsumo,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              style: EsTexto.cuerpoFuerte(t.fg),
              onChanged: (_) => refrescar(revalidar),
              decoration: esDecoracionCampo(ctx, hint: '0', icono: Icons.numbers_rounded),
            ),
            const SizedBox(height: 6),
            Text(
              b.insumoDelCliente
                  ? 'Se descuenta de lo que envió el cliente.'
                  : 'Se descuenta del inventario del taller.',
              style: EsTexto.pequeno(t.subtle),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 14),
            EsAviso(texto: error!, color: EsColor.danger, icono: Icons.error_outline_rounded),
          ],
        ],
      );
    },
    pie: (ctx, refrescar) => EsBotonPrincipal(
      texto: tarea == null ? 'Asignar tarea' : 'Guardar cambios',
      icono: Icons.save_outlined,
      onPressed: () {
        intento = true;
        b.cantidad = int.tryParse(cCantidad.text.trim()) ?? 0;
        b.cantidadInsumo = int.tryParse(cInsumo.text.trim()) ?? 0;
        try {
          if (tarea == null) {
            _datos.asignarTarea(p, b);
            Navigator.pop(ctx);
            avisar(context, 'Tarea asignada a ${b.empleado!.nombre}.');
          } else {
            _datos.editarTarea(p, tarea, b);
            Navigator.pop(ctx);
            avisar(context, 'Tarea actualizada.');
          }
        } on ErrorTaller catch (e) {
          refrescar(() => error = e.mensaje);
        }
      },
    ),
  );
}

// ============================================================
// PROCESOS (editar los que ya tiene la producción)
// ============================================================

class _FilaPaso {
  _FilaPaso({required this.original, String descripcion = '', int veces = 1})
      : descripcion = TextEditingController(text: descripcion),
        veces = TextEditingController(text: '$veces');
  final PasoProduccion original;
  final TextEditingController descripcion;
  final TextEditingController veces;
}

void abrirHojaProcesos(BuildContext context, Produccion p) {
  final filas = [
    for (final x in p.pasos) _FilaPaso(original: x, descripcion: x.descripcion ?? '', veces: x.veces),
  ];
  String? error;

  mostrarHoja<void>(
    context,
    titulo: 'Procesos de ${p.id}',
    subtitulo: 'Cambia la descripción o las veces de cada proceso',
    icono: Icons.route_rounded,
    contenido: (ctx, refrescar) {
      final t = EsTema.of(ctx);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EsAviso(
            texto: '"×" es cuántas veces se hace el proceso a cada prenda (1 a 20). '
                'Si una prenda lleva dos veces el mismo proceso, cada uno necesita una descripción distinta.',
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < filas.length; i++)
            Container(
              key: ObjectKey(filas[i]),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(EsMedida.radioCard),
                border: Border.all(color: t.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 11,
                        backgroundColor: EsColor.gold,
                        child: Text('${i + 1}', style: EsTexto.pill(const Color(0xFF121212))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(filas[i].original.proceso, style: EsTexto.cuerpoFuerte(t.fg))),
                      if (p.asignaciones.any((a) => a.paso.id == filas[i].original.id))
                        Text('con tareas', style: EsTexto.pequeno(t.subtle))
                      else if (filas.length > 1)
                        IconButton(
                          tooltip: 'Quitar',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded, color: EsColor.danger, size: 20),
                          onPressed: () => refrescar(() => filas.removeAt(i)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: filas[i].descripcion,
                          maxLength: 60,
                          style: EsTexto.cuerpo(t.fg),
                          decoration: esDecoracionCampo(ctx, hint: 'Descripción (opcional)').copyWith(counterText: ''),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 96,
                        child: TextField(
                          controller: filas[i].veces,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                          style: EsTexto.cuerpoFuerte(t.fg),
                          decoration: esDecoracionCampo(ctx, hint: '1').copyWith(
                            prefixText: '× ',
                            prefixStyle: EsTexto.cuerpoFuerte(t.goldTexto),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (error != null) ...[
            const SizedBox(height: 4),
            EsAviso(texto: error!, color: EsColor.danger, icono: Icons.error_outline_rounded),
          ],
        ],
      );
    },
    pie: (ctx, refrescar) => EsBotonPrincipal(
      texto: 'Guardar procesos',
      icono: Icons.save_outlined,
      onPressed: () {
        try {
          _datos.guardarPasos(p, [
            for (final f in filas)
              (f.original, f.original.proceso, f.descripcion.text, int.tryParse(f.veces.text.trim()) ?? 0),
          ]);
          Navigator.pop(ctx);
          avisar(context, 'Procesos actualizados.');
        } on ErrorTaller catch (e) {
          refrescar(() => error = e.mensaje);
        }
      },
    ),
  );
}

// ============================================================
// ELIMINAR TAREA / CANCELAR REPROCESO
// ============================================================

Future<void> eliminarTarea(BuildContext context, Produccion p, Asignacion a) async {
  final ok = await confirmar(
    context,
    titulo: '¿Eliminar la tarea ${a.id}?',
    mensaje: '${a.empleado.nombre} · ${a.paso.nombre} · talla ${a.linea.talla}. '
        'El insumo vuelve al inventario y la máquina queda libre.',
    textoConfirmar: 'Sí, eliminar',
    color: EsColor.danger,
    icono: Icons.delete_outline_rounded,
  );
  if (!ok || !context.mounted) return;
  try {
    _datos.eliminarTarea(p, a);
    avisar(context, 'Tarea eliminada. El insumo volvió al inventario y la máquina quedó libre.');
  } on ErrorTaller catch (e) {
    avisar(context, e.mensaje, tipo: EsTipoAviso.error);
  }
}

Future<void> cancelarReproceso(BuildContext context, Produccion p, Reproceso r) async {
  final ok = await confirmar(
    context,
    titulo: '¿Cancelar el reproceso #${r.numero}?',
    mensaje: 'Solo se cancela si se abrió por error y todavía no tiene tareas. '
        'Sus ${r.totalPiezas} piezas vuelven a quedar disponibles para reprocesar.',
    textoConfirmar: 'Sí, cancelar',
    color: EsColor.danger,
    icono: Icons.block_rounded,
  );
  if (!ok || !context.mounted) return;
  try {
    _datos.cancelarReproceso(p, r);
    avisar(context, 'Reproceso #${r.numero} cancelado.');
  } on ErrorTaller catch (e) {
    avisar(context, e.mensaje, tipo: EsTipoAviso.error);
  }
}
