import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';

/// Remisiones de entrega (módulo de Daniel).
/// Las entregas llegan desde Remisiones con "Enviar a remisión de entrega" cuando la
/// producción queda Terminada: aquí NO se crean. Desde el celular se consultan, se suben
/// las fotos de la remisión firmada y del comprobante, y se marcan como pagadas.
class RemisionEntregaView extends StatefulWidget {
  const RemisionEntregaView({super.key});

  @override
  State<RemisionEntregaView> createState() => _RemisionEntregaViewState();
}

class _RemisionEntregaViewState extends State<RemisionEntregaView> {
  final _datos = TallerDatos.instancia;
  String _filtro = 'Todas';
  String _busqueda = '';

  static const _opciones = ['Todas', EstadoEntrega.pendiente, EstadoEntrega.pagada];

  static Color colorEstado(String e) =>
      e == EstadoEntrega.pagada ? EsColor.success : EsColor.warning;

  List<Entrega> get _filtradas {
    final q = _busqueda.trim().toLowerCase();
    return _datos.entregas.where((e) {
      if (_filtro != 'Todas' && e.estado != _filtro) return false;
      if (q.isEmpty) return true;
      return [
        e.id, e.idRemision, e.cliente, e.nitCliente, '${e.cantidadEntregada}',
        pesos(e.precioTotal), e.fechaFinalizacion, e.estado,
        e.remisionFirmada != null ? 'firma adjunta' : 'firma no adjunta',
        e.comprobantePago != null ? 'comprobante adjunto' : 'comprobante no adjunto',
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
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
            final pendientes = _datos.entregas.where((e) => !e.pagada).toList();
            final pagadas = _datos.entregas.where((e) => e.pagada).toList();
            final porCobrar = pendientes.fold<double>(0, (s, e) => s + e.precioTotal);
            final cobrado = pagadas.fold<double>(0, (s, e) => s + e.precioTotal);
            final porEnviar = _datos.remisionesPorEntregar.length;

            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 14),
                  sliver: SliverToBoxAdapter(
                    child: EsEncabezado(
                      titulo: 'Remisiones de entrega',
                      subtitulo: 'Gestiona las entregas finales, firmas y pagos del taller.',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFilaKpis(kpis: [
                    EsKpi(
                      etiqueta: 'Pendiente de pago',
                      valor: pesos(porCobrar),
                      color: EsColor.warning,
                      nota: '${pendientes.length} entrega(s)',
                      onTap: () => setState(() => _filtro = EstadoEntrega.pendiente),
                    ),
                    EsKpi(
                      etiqueta: 'Pagado',
                      valor: pesos(cobrado),
                      color: EsColor.success,
                      nota: '${pagadas.length} entrega(s)',
                      onTap: () => setState(() => _filtro = EstadoEntrega.pagada),
                    ),
                    EsKpi(
                      etiqueta: 'Por enviar',
                      valor: '$porEnviar',
                      color: EsColor.info,
                      nota: 'remisiones Terminadas',
                    ),
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(EsMedida.margen, 14, EsMedida.margen, 0),
                  sliver: SliverToBoxAdapter(
                    child: EsAviso(
                      texto:
                          'Las entregas llegan desde Remisiones cuando la producción queda Terminada. '
                          'El precio (prendas × costo por prenda) y la fecha los pone el sistema. '
                          'Las fotos de la remisión firmada y del comprobante se pueden cambiar hasta marcarla como Pagada.'
                          '${porEnviar > 0 ? ' Hay $porEnviar remisión(es) Terminada(s) esperando ser enviadas.' : ''}',
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(EsMedida.margen, 14, EsMedida.margen, 12),
                  sliver: SliverToBoxAdapter(
                    child: EsBuscador(
                      hint: 'Buscar entrega, remisión, cliente o NIT',
                      onChanged: (v) => setState(() => _busqueda = v),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: EsFiltros(
                    opciones: _opciones,
                    seleccion: _filtro,
                    onCambiar: (v) => setState(() => _filtro = v),
                    conteos: {
                      'Todas': _datos.entregas.length,
                      EstadoEntrega.pendiente: pendientes.length,
                      EstadoEntrega.pagada: pagadas.length,
                    },
                    colores: const {
                      EstadoEntrega.pendiente: EsColor.warning,
                      EstadoEntrega.pagada: EsColor.success,
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                if (lista.isEmpty)
                  const SliverToBoxAdapter(
                    child: EsVacio(
                      texto: 'No hay entregas que coincidan con la búsqueda.',
                      icono: Icons.local_shipping_outlined,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(EsMedida.margen, 0, EsMedida.margen, 24),
                    sliver: SliverList.separated(
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _TarjetaEntrega(
                        e: lista[i],
                        onTap: () => _abrirDetalle(context, lista[i]),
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
  // DETALLE
  // ============================================================
  void _abrirDetalle(BuildContext context, Entrega e) {
    mostrarHoja<void>(
      context,
      titulo: 'Entrega ${e.id}',
      subtitulo: e.cliente,
      icono: Icons.local_shipping_outlined,
      contenido: (ctx, refrescar) {
        final defectuosas = _datos.defectuosasDe(e.idRemision);
        final totalDef = defectuosas.fold<int>(0, (s, d) => s + d.cantidad);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EsIdBadge(e.idRemision, color: EsColor.info),
                const Spacer(),
                EsPill(e.estado,
                    color: colorEstado(e.estado),
                    icono: e.pagada ? Icons.check_circle_rounded : Icons.schedule_rounded),
              ],
            ),
            const SizedBox(height: 14),
            EsCuadriculaDatos(datos: [
              EsDato(etiqueta: 'Cliente', valor: e.cliente),
              EsDato(etiqueta: 'NIT', valor: e.nitCliente),
              EsDato(etiqueta: 'Prendas entregadas', valor: '${e.cantidadEntregada}'),
              EsDato(etiqueta: 'Fecha de entrega', valor: fechaCorta(e.fechaFinalizacion)),
              EsDato(etiqueta: 'Costo por prenda', valor: pesos(e.remision.costoPrenda)),
              EsDato(etiqueta: 'Precio total', valor: pesos(e.precioTotal), colorValor: EsColor.gold),
            ]),
            const SizedBox(height: 22),
            const EsTituloSeccion('Soportes', icono: Icons.photo_camera_outlined),
            _SoporteTile(
              titulo: 'Remisión firmada',
              descripcion: 'Foto de la remisión física firmada por las dos partes',
              icono: Icons.draw_outlined,
              color: EsColor.info,
              soporte: e.remisionFirmada,
              bloqueado: e.pagada,
              onElegir: (fuente) => _subir(ctx, e, firma: true, fuente: fuente, refrescar: refrescar),
            ),
            const SizedBox(height: 10),
            _SoporteTile(
              titulo: 'Comprobante de pago',
              descripcion: 'Factura o comprobante del pago del cliente',
              icono: Icons.receipt_long_outlined,
              color: EsColor.gold,
              soporte: e.comprobantePago,
              bloqueado: e.pagada,
              onElegir: (fuente) => _subir(ctx, e, firma: false, fuente: fuente, refrescar: refrescar),
            ),
            const SizedBox(height: 22),
            EsTituloSeccion('Piezas defectuosas', icono: Icons.report_problem_outlined,
                derecha: totalDef > 0
                    ? EsPill('$totalDef', color: EsColor.danger)
                    : null),
            if (defectuosas.isEmpty)
              Text('En la producción de esta remisión no se reportaron piezas defectuosas.',
                  style: EsTexto.cuerpo(EsTema.of(ctx).subtle))
            else
              for (final d in defectuosas) ...[
                _FilaDefectuosa(d: d),
                const SizedBox(height: 8),
              ],
          ],
        );
      },
      pie: (ctx, refrescar) {
        if (e.pagada) {
          return const EsAviso(
            texto: 'Entrega pagada: ya no se puede modificar.',
            color: EsColor.success,
            icono: Icons.lock_outline_rounded,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (e.comprobantePago == null) ...[
              Text('Sube primero el comprobante de pago para poder marcarla como pagada.',
                  textAlign: TextAlign.center,
                  style: EsTexto.pequeno(EsTema.of(ctx).subtle)),
              const SizedBox(height: 8),
            ],
            EsBotonPrincipal(
              texto: 'Marcar como pagada',
              icono: Icons.paid_outlined,
              color: EsColor.success,
              onPressed: e.comprobantePago == null
                  ? null
                  : () async {
                      final ok = await confirmar(
                        ctx,
                        titulo: '¿Marcar como pagada?',
                        mensaje:
                            '${e.id} de ${e.cliente} por ${pesos(e.precioTotal)} quedará Pagada. Después ya no se podrán cambiar sus soportes.',
                        textoConfirmar: 'Sí, está pagada',
                        color: EsColor.success,
                        icono: Icons.paid_outlined,
                      );
                      if (!ok || !ctx.mounted) return;
                      try {
                        _datos.marcarPagada(e);
                        refrescar(() {});
                        avisar(ctx, 'Entrega ${e.id} marcada como Pagada.');
                      } on ErrorTaller catch (ex) {
                        avisar(ctx, ex.mensaje, tipo: EsTipoAviso.error);
                      }
                    },
            ),
          ],
        );
      },
    );
  }

  Future<void> _subir(
    BuildContext ctx,
    Entrega e, {
    required bool firma,
    required ImageSource fuente,
    required StateSetter refrescar,
  }) async {
    final nombreSoporte = firma ? 'la remisión firmada' : 'el comprobante de pago';
    try {
      final foto = await ImagePicker().pickImage(
        source: fuente,
        imageQuality: 80,
        maxWidth: 1800,
      );
      if (foto == null) return;
      final bytes = await foto.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (ctx.mounted) {
          avisar(ctx, 'La foto pesa más de 5 MB. Toma otra con menos resolución.',
              tipo: EsTipoAviso.error);
        }
        return;
      }
      if (!ctx.mounted) return;
      final yaTenia = firma ? e.remisionFirmada != null : e.comprobantePago != null;
      final ok = await _confirmarFoto(ctx, bytes,
          titulo: yaTenia ? '¿Cambiar $nombreSoporte?' : '¿Subir $nombreSoporte?',
          mensaje: yaTenia
              ? 'La foto nueva reemplaza la anterior de ${e.id}.'
              : 'Se adjunta a la entrega ${e.id}.');
      if (!ok || !ctx.mounted) return;
      final nombre = '${firma ? 'remision_firmada' : 'comprobante'}_${e.idRemision}.jpg';
      if (firma) {
        _datos.subirRemisionFirmada(e, bytes, nombre);
      } else {
        _datos.subirComprobante(e, bytes, nombre);
      }
      refrescar(() {});
      avisar(
        ctx,
        firma
            ? 'Remisión firmada de ${e.id} subida.'
            : 'Comprobante de ${e.id} subido. Ya puedes marcarla como Pagada.',
      );
    } on ErrorTaller catch (ex) {
      if (ctx.mounted) avisar(ctx, ex.mensaje, tipo: EsTipoAviso.error);
    } catch (_) {
      if (ctx.mounted) {
        avisar(ctx, 'No se pudo abrir la ${fuente == ImageSource.camera ? 'cámara' : 'galería'}. Revisa los permisos de la app.',
            tipo: EsTipoAviso.error);
      }
    }
  }

  Future<bool> _confirmarFoto(BuildContext context, Uint8List bytes,
      {required String titulo, required String mensaje}) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final t = EsTema.of(ctx);
        return Dialog(
          backgroundColor: t.cardBg,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EsMedida.radioModal)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(titulo,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                        fontSize: 16, fontWeight: FontWeight.w800, color: t.fg)),
                const SizedBox(height: 4),
                Text(mensaje, textAlign: TextAlign.center, style: EsTexto.pequeno(t.subtle)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(EsMedida.radioCard),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.45),
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: EsBotonBorde(
                          texto: 'Cancelar',
                          color: t.subtle,
                          onPressed: () => Navigator.pop(ctx, false)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EsBotonPrincipal(
                          texto: 'Subir foto',
                          icono: Icons.cloud_upload_outlined,
                          onPressed: () => Navigator.pop(ctx, true)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return r ?? false;
  }
}

// ============================================================
// TARJETA DE LA LISTA
// ============================================================
class _TarjetaEntrega extends StatelessWidget {
  const _TarjetaEntrega({required this.e, required this.onTap});

  final Entrega e;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final color = _RemisionEntregaViewState.colorEstado(e.estado);
    return EsTarjeta(
      onTap: onTap,
      colorAcento: color,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EsIdBadge(e.id),
              const SizedBox(width: 6),
              EsIdBadge(e.idRemision, color: EsColor.info),
              const Spacer(),
              EsPill(e.pagada ? 'Pagada' : 'Pendiente', color: color),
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
                    Text(e.cliente,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text('${e.cantidadEntregada} prendas · ${fechaCorta(e.fechaFinalizacion)}',
                        style: EsTexto.pequeno(t.subtle)),
                  ],
                ),
              ),
              Text(pesos(e.precioTotal),
                  style: GoogleFonts.montserrat(
                      fontSize: 16, fontWeight: FontWeight.w800, color: t.fg)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _ChipSoporte(texto: 'Firma', listo: e.remisionFirmada != null, color: EsColor.info),
              const SizedBox(width: 8),
              _ChipSoporte(texto: 'Comprobante', listo: e.comprobantePago != null, color: EsColor.gold),
              const Spacer(),
              Icon(Icons.chevron_right_rounded, color: t.subtle),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipSoporte extends StatelessWidget {
  const _ChipSoporte({required this.texto, required this.listo, required this.color});

  final String texto;
  final bool listo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final c = listo ? color : t.subtle;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: listo ? color.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: listo ? color.withValues(alpha: 0.35) : t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(listo ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 13, color: c == EsColor.gold ? t.goldTexto : c),
          const SizedBox(width: 4),
          Text(texto,
              style: EsTexto.pequeno(c == EsColor.gold ? t.goldTexto : c)
                  .copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ============================================================
// SOPORTE (foto de la remisión firmada / comprobante)
// ============================================================
class _SoporteTile extends StatelessWidget {
  const _SoporteTile({
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.color,
    required this.soporte,
    required this.bloqueado,
    required this.onElegir,
  });

  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;
  final Soporte? soporte;
  final bool bloqueado;
  final ValueChanged<ImageSource> onElegir;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final tiene = soporte != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(EsMedida.radioCard),
        border: Border.all(color: tiene ? color.withValues(alpha: 0.35) : t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: tiene ? () => _verSoporte(context) : null,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: soporte?.bytes != null
                      ? Image.memory(soporte!.bytes!, fit: BoxFit.cover)
                      : Icon(tiene ? Icons.insert_drive_file_outlined : icono,
                          color: color == EsColor.gold ? t.goldTexto : color),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(titulo, style: EsTexto.cuerpoFuerte(t.fg))),
                        const SizedBox(width: 6),
                        Icon(tiene ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                            size: 15, color: tiene ? EsColor.success : EsColor.warning),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tiene
                          ? 'Adjunta · ${fechaHora(soporte!.fecha)}'
                          : descripcion,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: EsTexto.pequeno(t.subtle),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!bloqueado) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: EsBotonBorde(
                    texto: tiene ? 'Nueva foto' : 'Tomar foto',
                    icono: Icons.photo_camera_outlined,
                    color: color,
                    onPressed: () => onElegir(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: EsBotonBorde(
                    texto: 'Galería',
                    icono: Icons.photo_library_outlined,
                    color: color,
                    onPressed: () => onElegir(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _verSoporte(BuildContext context) {
    final s = soporte!;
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
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: s.bytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(EsMedida.radioCard),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight: MediaQuery.of(ctx).size.height * 0.7),
                          child: InteractiveViewer(
                            maxScale: 5,
                            child: Image.memory(s.bytes!, fit: BoxFit.contain),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          Icon(Icons.insert_drive_file_outlined, size: 48, color: color),
                          const SizedBox(height: 8),
                          Text(s.nombre, textAlign: TextAlign.center, style: EsTexto.cuerpoFuerte(t.fg)),
                          const SizedBox(height: 4),
                          Text('Archivo subido desde el aplicativo web.',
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
}

class _FilaDefectuosa extends StatelessWidget {
  const _FilaDefectuosa({required this.d});
  final PiezaDefectuosa d;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Container(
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
                const SizedBox(height: 2),
                Text('${d.empleado} · ${fechaHora(d.fecha)}', style: EsTexto.pequeno(t.subtle)),
                if (d.motivo != null)
                  Text('Motivo: ${d.motivo}', style: EsTexto.pequeno(t.subtle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
