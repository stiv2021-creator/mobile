import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';
import 'remision_form_view.dart';

/// Colores de estado de la remisión (los mismos de ESTADOS_STYLES en la web).
Color colorEstadoRemision(String estado) => switch (estado) {
      EstadoRemision.pendiente => EsColor.warning,
      EstadoRemision.aprobada => EsColor.info,
      EstadoRemision.rechazada => EsColor.danger,
      EstadoRemision.enProduccion => EsColor.purple,
      EstadoRemision.terminada => EsColor.success,
      EstadoRemision.entregada => EsColor.gold,
      _ => EsColor.gris,
    };

IconData iconoEstadoRemision(String estado) => switch (estado) {
      EstadoRemision.pendiente => Icons.schedule_rounded,
      EstadoRemision.aprobada => Icons.thumb_up_alt_outlined,
      EstadoRemision.rechazada => Icons.cancel_outlined,
      EstadoRemision.enProduccion => Icons.precision_manufacturing_outlined,
      EstadoRemision.terminada => Icons.inventory_rounded,
      EstadoRemision.entregada => Icons.local_shipping_outlined,
      _ => Icons.description_outlined,
    };

/// Remisiones (módulo de Daniel): es el eje del sistema. Desde el celular se consultan,
/// se editan (solo Pendiente), se aprueban, se rechazan, se eliminan y se envían a
/// Remisiones de entrega. En la app móvil NO se crean remisiones.
class RemisionesView extends StatefulWidget {
  const RemisionesView({super.key});

  @override
  State<RemisionesView> createState() => _RemisionesViewState();
}

class _RemisionesViewState extends State<RemisionesView> {
  final _datos = TallerDatos.instancia;
  String _filtro = 'Todas';
  String _busqueda = '';

  List<Remision> get _filtradas {
    final q = _busqueda.trim().toLowerCase();
    return _datos.remisiones.where((r) {
      if (_filtro != 'Todas' && r.estado != _filtro) return false;
      if (q.isEmpty) return true;
      return [
        r.id, r.cliente, r.nitCliente, r.fechaRecibo, r.fechaEntrega, '${r.totalPrendas}',
        pesos(r.costoPrenda), pesos(r.costoTotal), r.estado, r.insumosEnviados ? 'sí' : 'no',
        r.fichaTecnica.nombre, r.observaciones ?? '',
        ...r.detalles.map((d) => '${d.prenda} ${d.talla}'),
        ...r.insumos.map((i) => i.nombre),
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  int _cuantas(String e) => _datos.remisiones.where((r) => r.estado == e).length;

  Future<void> _editar(Remision r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RemisionFormView(remision: r)),
    );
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
            final lista = _filtradas;
            final porEnviar = _cuantas(EstadoRemision.terminada);
            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 14),
                  sliver: SliverToBoxAdapter(
                    child: EsEncabezado(
                      titulo: 'Remisiones',
                      subtitulo: 'Aprueba o rechaza las remisiones de todos los clientes.',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFilaKpis(kpis: [
                    EsKpi(
                      etiqueta: 'Por aprobar',
                      valor: '${_cuantas(EstadoRemision.pendiente)}',
                      color: EsColor.warning,
                      onTap: () => setState(() => _filtro = EstadoRemision.pendiente),
                    ),
                    EsKpi(
                      etiqueta: 'En producción',
                      valor: '${_cuantas(EstadoRemision.enProduccion)}',
                      color: EsColor.purple,
                      onTap: () => setState(() => _filtro = EstadoRemision.enProduccion),
                    ),
                    EsKpi(
                      etiqueta: 'Para entregar',
                      valor: '$porEnviar',
                      color: EsColor.success,
                      nota: 'terminadas',
                      onTap: () => setState(() => _filtro = EstadoRemision.terminada),
                    ),
                    EsKpi(
                      etiqueta: 'Entregadas',
                      valor: '${_cuantas(EstadoRemision.entregada)}',
                      color: EsColor.gold,
                      onTap: () => setState(() => _filtro = EstadoRemision.entregada),
                    ),
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(EsMedida.margen, 14, EsMedida.margen, 12),
                  sliver: SliverToBoxAdapter(
                    child: EsBuscador(
                      hint: 'Buscar por ID, cliente, NIT, prenda...',
                      onChanged: (v) => setState(() => _busqueda = v),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFiltros(
                    opciones: const ['Todas', ...EstadoRemision.todos],
                    seleccion: _filtro,
                    onCambiar: (v) => setState(() => _filtro = v),
                    conteos: {
                      'Todas': _datos.remisiones.length,
                      for (final e in EstadoRemision.todos) e: _cuantas(e),
                    },
                    colores: {for (final e in EstadoRemision.todos) e: colorEstadoRemision(e)},
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                if (lista.isEmpty)
                  const SliverToBoxAdapter(
                    child: EsVacio(texto: 'No hay registros disponibles.', icono: Icons.description_outlined),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(EsMedida.margen, 0, EsMedida.margen, 24),
                    sliver: SliverList.separated(
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _TarjetaRemision(
                        r: lista[i],
                        onDetalle: () => verDetalleRemision(context, lista[i]),
                        onSeguimiento: () => verSeguimientoRemision(context, lista[i]),
                        onEditar: () => _editar(lista[i]),
                        onAprobar: () => _aprobar(lista[i]),
                        onEntregar: () => _enviarAEntrega(lista[i]),
                        onRechazar: () => _rechazar(lista[i]),
                        onEliminar: () => _eliminar(lista[i]),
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

  // ============================================================
  // ACCIONES DEL ADMINISTRADOR
  // ============================================================

  Future<void> _aprobar(Remision r) async {
    final ok = await confirmar(
      context,
      titulo: '¿Aprobar y enviar a producción?',
      mensaje:
          'Al aprobar ${r.id} se crea su producción en "Por asignar" con las ${r.totalPrendas} prendas, y la remisión queda "En producción".',
      textoConfirmar: 'Sí, aprobar y enviar',
      color: EsColor.info,
      icono: Icons.check_circle_outline_rounded,
    );
    if (!ok || !mounted) return;
    try {
      final p = _datos.aprobarRemision(r);
      avisar(context, 'Remisión ${r.id} aprobada y enviada a producción (${p.id}): ya está lista para asignar.');
    } on ErrorTaller catch (e) {
      avisar(context, e.mensaje, tipo: EsTipoAviso.error);
    }
  }

  Future<void> _enviarAEntrega(Remision r) async {
    final ok = await confirmar(
      context,
      titulo: '¿Enviar a remisión de entrega?',
      mensaje:
          '${r.totalPrendas} prendas × ${pesos(r.costoPrenda)} = ${pesos(r.costoTotal)}. La fecha de entrega será hoy. '
          'La remisión queda "Entregada" y los datos enviados no se pueden editar.',
      textoConfirmar: 'Sí, enviar a entrega',
      color: EsColor.success,
      icono: Icons.local_shipping_outlined,
    );
    if (!ok || !mounted) return;
    try {
      final e = _datos.enviarAEntrega(r);
      avisar(context,
          'Remisión ${r.id} enviada a remisión de entrega (${e.id}). Ya puedes subir la remisión firmada y el comprobante.');
    } on ErrorTaller catch (e) {
      avisar(context, e.mensaje, tipo: EsTipoAviso.error);
    }
  }

  void _rechazar(Remision r) {
    final motivo = TextEditingController();
    String? error;
    mostrarHoja<void>(
      context,
      titulo: 'Rechazar ${r.id}',
      subtitulo: r.cliente,
      icono: Icons.cancel_outlined,
      contenido: (ctx, refrescar) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EsAviso(
            texto: 'El cliente verá este motivo en el detalle de su remisión.',
            color: EsColor.warning,
          ),
          const SizedBox(height: 14),
          const EsEtiquetaCampo('Motivo del rechazo *'),
          TextField(
            controller: motivo,
            minLines: 4,
            maxLines: 6,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            style: EsTexto.cuerpo(EsTema.of(ctx).fg),
            onChanged: (_) {
              if (error != null) refrescar(() => error = null);
            },
            decoration: esDecoracionCampo(ctx,
                hint: 'Ej. Faltan piezas de la talla M / La ficha técnica no es legible', error: error),
          ),
        ],
      ),
      pie: (ctx, refrescar) => EsBotonPrincipal(
        texto: 'Rechazar remisión',
        icono: Icons.cancel_outlined,
        color: EsColor.danger,
        onPressed: () {
          if (motivo.text.trim().length < 3) {
            refrescar(() => error = 'Escribe el motivo del rechazo.');
            return;
          }
          try {
            _datos.rechazarRemision(r, motivo.text);
            Navigator.pop(ctx);
            avisar(context, 'Remisión ${r.id} rechazada.');
          } on ErrorTaller catch (e) {
            refrescar(() => error = e.mensaje);
          }
        },
      ),
    );
  }

  Future<void> _eliminar(Remision r) async {
    final ok = await confirmar(
      context,
      titulo: '¿Eliminar ${r.id}?',
      mensaje: 'Se eliminarán sus prendas, insumos enviados e historial. Esta acción no se puede deshacer.',
      textoConfirmar: 'Sí, eliminar',
      color: EsColor.danger,
      icono: Icons.delete_outline_rounded,
    );
    if (!ok || !mounted) return;
    try {
      _datos.eliminarRemision(r);
      avisar(context, 'Remisión eliminada.');
    } on ErrorTaller catch (e) {
      avisar(context, e.mensaje, tipo: EsTipoAviso.error);
    }
  }
}

// ============================================================
// TARJETA
// ============================================================
class _TarjetaRemision extends StatelessWidget {
  const _TarjetaRemision({
    required this.r,
    required this.onDetalle,
    required this.onSeguimiento,
    required this.onEditar,
    required this.onAprobar,
    required this.onEntregar,
    required this.onRechazar,
    required this.onEliminar,
  });

  final Remision r;
  final VoidCallback onDetalle, onSeguimiento, onEditar, onAprobar, onEntregar, onRechazar, onEliminar;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final color = colorEstadoRemision(r.estado);
    final pendiente = r.estado == EstadoRemision.pendiente;
    return EsTarjeta(
      onTap: onDetalle,
      colorAcento: color,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EsIdBadge(r.id),
              const Spacer(),
              EsPill(r.estado, color: color, icono: iconoEstadoRemision(r.estado)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.cliente,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 14.5)),
                    Text(r.nitCliente, style: EsTexto.pequeno(t.subtle)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(pesos(r.costoTotal),
                      style: GoogleFonts.montserrat(fontSize: 15, fontWeight: FontWeight.w800, color: t.fg)),
                  Text('${r.totalPrendas} prendas', style: EsTexto.pequeno(t.subtle)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _dato(t, Icons.event_note_rounded, 'Creada ${fechaCorta(r.fechaRecibo)}'),
              _dato(t, Icons.event_available_rounded, 'Entrega ${fechaCorta(r.fechaEntrega)}'),
              _dato(t, Icons.inventory_2_outlined, r.insumosEnviados ? 'Con insumos' : 'Sin insumos'),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 10),
          // Acciones (las de la tabla de la web, sin crear; deshabilitadas según el estado)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              EsBotonCirculo(icono: Icons.visibility_outlined, color: EsColor.info, onTap: onDetalle, tooltip: 'Ver detalle'),
              EsBotonCirculo(icono: Icons.history_rounded, color: EsColor.gold, onTap: onSeguimiento, tooltip: 'Seguimiento de estados'),
              EsBotonCirculo(icono: Icons.edit_outlined, color: EsColor.gold, onTap: pendiente ? onEditar : null, tooltip: 'Editar (solo Pendiente)'),
              EsBotonCirculo(icono: Icons.check_circle_outline_rounded, color: EsColor.info, onTap: pendiente ? onAprobar : null, tooltip: 'Aprobar y enviar a producción'),
              EsBotonCirculo(
                icono: Icons.local_shipping_outlined,
                color: EsColor.success,
                onTap: r.estado == EstadoRemision.terminada ? onEntregar : null,
                tooltip: r.estado == EstadoRemision.entregada
                    ? 'Ya se envió a remisión de entrega'
                    : 'Enviar a remisión de entrega (solo Terminada)',
              ),
              EsBotonCirculo(
                icono: Icons.cancel_outlined,
                color: EsColor.danger,
                onTap: pendiente || r.estado == EstadoRemision.aprobada ? onRechazar : null,
                tooltip: 'Rechazar',
              ),
              EsBotonCirculo(
                icono: Icons.delete_outline_rounded,
                color: EsColor.danger,
                onTap: pendiente || r.estado == EstadoRemision.rechazada ? onEliminar : null,
                tooltip: 'Eliminar (Pendiente o Rechazada)',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dato(EsTema t, IconData i, String s) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, size: 13, color: t.subtle),
          const SizedBox(width: 4),
          Text(s, style: EsTexto.pequeno(t.subtle)),
        ],
      );
}

// ============================================================
// DETALLE (también lo usan el Dashboard y Producción)
// ============================================================

void verDetalleRemision(BuildContext context, Remision r) {
  mostrarHoja<void>(
    context,
    titulo: 'Remisión ${r.id}',
    subtitulo: r.cliente,
    icono: Icons.description_outlined,
    contenido: (ctx, _) {
      final color = colorEstadoRemision(r.estado);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            EsPill(r.estado, color: color, icono: iconoEstadoRemision(r.estado)),
          ]),
          const SizedBox(height: 14),
          EsCuadriculaDatos(datos: [
            EsDato(etiqueta: 'Cliente', valor: r.cliente),
            EsDato(etiqueta: 'NIT', valor: r.nitCliente),
            EsDato(etiqueta: 'Fecha de creación', valor: fechaCorta(r.fechaRecibo)),
            EsDato(etiqueta: 'Fecha de entrega', valor: fechaCorta(r.fechaEntrega)),
            EsDato(etiqueta: 'Costo por prenda', valor: pesos(r.costoPrenda)),
            EsDato(etiqueta: 'Total prendas', valor: '${r.totalPrendas}'),
            EsDato(etiqueta: 'Costo total', valor: pesos(r.costoTotal), colorValor: EsColor.gold),
            EsDato(etiqueta: 'Insumos enviados', valor: r.insumosEnviados ? 'Sí' : 'No'),
          ]),
          if (r.observaciones != null) ...[
            const SizedBox(height: 12),
            EsAviso(
              texto: 'Motivo del rechazo: ${r.observaciones}',
              color: EsColor.danger,
              icono: Icons.cancel_outlined,
            ),
          ],
          const SizedBox(height: 20),
          const EsTituloSeccion('Ficha técnica asociada', icono: Icons.description_outlined),
          FichaTecnicaTile(ficha: r.fichaTecnica),
          const SizedBox(height: 20),
          const EsTituloSeccion('Prendas a confeccionar', icono: Icons.checkroom_rounded),
          _Tabla(
            encabezados: const ['PRENDA', 'TALLA', 'CANTIDAD'],
            flex: const [5, 2, 3],
            filas: [for (final d in r.detalles) [d.prenda, d.talla, '${d.cantidad}']],
            pie: ['Total', '', '${r.totalPrendas}'],
          ),
          if (r.insumosEnviados) ...[
            const SizedBox(height: 20),
            const EsTituloSeccion('Insumos enviados por el cliente', icono: Icons.inventory_2_outlined),
            _Tabla(
              encabezados: const ['INSUMO', 'ENVIADO', 'DISPONIBLE'],
              flex: const [5, 3, 3],
              filas: [
                for (final i in r.insumos)
                  [i.nombre, '${i.cantidad} ${i.unidad.toLowerCase()}', '${i.disponible}'],
              ],
            ),
          ],
        ],
      );
    },
  );
}

/// Tabla simple con encabezado dorado (como TableShell de la web).
class _Tabla extends StatelessWidget {
  const _Tabla({required this.encabezados, required this.flex, required this.filas, this.pie});

  final List<String> encabezados;
  final List<int> flex;
  final List<List<String>> filas;
  final List<String>? pie;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    Widget fila(List<String> celdas, {bool cabecera = false, bool total = false}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: cabecera ? t.surface : null,
            border: Border(
              bottom: BorderSide(
                  color: cabecera ? EsColor.gold : t.border, width: cabecera ? 2 : 1),
            ),
          ),
          child: Row(
            children: [
              for (var i = 0; i < celdas.length; i++)
                Expanded(
                  flex: flex[i],
                  child: Text(
                    celdas[i],
                    textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                    style: cabecera
                        ? EsTexto.seccion().copyWith(fontSize: 10)
                        : (total ? EsTexto.cuerpoFuerte(t.fg) : EsTexto.cuerpo(t.fg).copyWith(fontSize: 12.5)),
                  ),
                ),
            ],
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: t.cardBg,
        borderRadius: BorderRadius.circular(EsMedida.radioCard),
        border: Border.all(color: t.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          fila(encabezados, cabecera: true),
          for (final f in filas) fila(f),
          if (pie != null) fila(pie!, total: true),
        ],
      ),
    );
  }
}

/// Ficha técnica: muestra la foto si se tomó en el celular, o el nombre del archivo.
class FichaTecnicaTile extends StatelessWidget {
  const FichaTecnicaTile({super.key, required this.ficha});
  final Soporte ficha;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(EsMedida.radioCard),
      onTap: () => verArchivo(context, ficha, 'Ficha técnica'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(EsMedida.radioCard),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: EsColor.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ficha.bytes != null
                  ? Image.memory(ficha.bytes!, fit: BoxFit.cover)
                  : Icon(
                      ficha.nombre.toLowerCase().endsWith('.pdf')
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: t.goldTexto),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ficha.nombre,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: EsTexto.cuerpoFuerte(t.fg)),
                  Text('Toca para ver', style: EsTexto.pequeno(t.subtle)),
                ],
              ),
            ),
            Icon(Icons.open_in_full_rounded, size: 18, color: t.subtle),
          ],
        ),
      ),
    );
  }
}

/// Muestra un archivo adjunto en grande (con zoom si es una foto).
void verArchivo(BuildContext context, Soporte s, String titulo) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      final t = EsTema.of(ctx);
      return Dialog(
        backgroundColor: t.cardBg,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EsMedida.radioModal)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(
                children: [
                  Expanded(child: Text(titulo, style: EsTexto.tituloHoja(t.fg))),
                  IconButton(
                      icon: Icon(Icons.close_rounded, color: t.subtle),
                      onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: s.bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(EsMedida.radioCard),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
                        child: InteractiveViewer(maxScale: 5, child: Image.memory(s.bytes!, fit: BoxFit.contain)),
                      ),
                    )
                  : Column(
                      children: [
                        const Icon(Icons.insert_drive_file_outlined, size: 48, color: EsColor.gold),
                        const SizedBox(height: 8),
                        Text(s.nombre, textAlign: TextAlign.center, style: EsTexto.cuerpoFuerte(t.fg)),
                        const SizedBox(height: 4),
                        Text('Archivo subido desde el aplicativo web (${fechaHora(s.fecha)}).',
                            textAlign: TextAlign.center, style: EsTexto.pequeno(t.subtle)),
                      ],
                    ),
            ),
          ],
        ),
      );
    },
  );
}

// ============================================================
// SEGUIMIENTO DE ESTADOS (línea de tiempo)
// ============================================================

void verSeguimientoRemision(BuildContext context, Remision r) {
  mostrarHoja<void>(
    context,
    titulo: 'Seguimiento de ${r.id}',
    subtitulo: r.cliente,
    icono: Icons.history_rounded,
    contenido: (ctx, _) => LineaDeTiempo(pasos: r.seguimiento, colorDe: colorEstadoRemision, inicio: 'Remisión registrada'),
  );
}

/// Línea de tiempo de estados, del más reciente al primero. El estado actual va resaltado.
class LineaDeTiempo extends StatelessWidget {
  const LineaDeTiempo({super.key, required this.pasos, required this.colorDe, required this.inicio});

  final List<CambioEstado> pasos;
  final Color Function(String) colorDe;

  /// Texto del primer paso (cuando se creó).
  final String inicio;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final lista = pasos.reversed.toList();
    if (lista.isEmpty) {
      return Text('Sin registros de seguimiento.', style: EsTexto.cuerpo(t.subtle));
    }
    return Column(
      children: [
        for (var i = 0; i < lista.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == 0 ? colorDe(lista[i].nuevo) : t.cardBg,
                          border: Border.all(color: colorDe(lista[i].nuevo), width: 2.5),
                        ),
                      ),
                      if (i < lista.length - 1) Expanded(child: Container(width: 2, color: t.border)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(lista[i].nuevo,
                                  style: EsTexto.cuerpoFuerte(colorDe(lista[i].nuevo))),
                            ),
                            if (i == 0) ...[
                              const SizedBox(width: 8),
                              const EsPill('Estado actual', color: EsColor.gold),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lista[i].anterior == null
                              ? '$inicio · ${lista[i].responsable}'
                              : 'Desde "${lista[i].anterior}" · ${lista[i].responsable}'
                                  '${lista[i].tipoResponsable == 'Sistema' ? '' : ' (${lista[i].tipoResponsable})'}',
                          style: EsTexto.pequeno(t.subtle),
                        ),
                        Text(fechaHora(lista[i].fechaHora), style: EsTexto.pequeno(t.subtle)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
