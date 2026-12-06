import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../tema/eslabon_tema.dart';

/// Componentes de Eslabón para el celular. Son la versión móvil de los de la web
/// (ModuleHeader, IdBadge, Pill, Kpi, BarraAvance, Modal, ConfirmDialog...).

// ============================================================
// ENCABEZADO DEL MÓDULO
// ============================================================

/// Título 22/800 + descripción, como el ModuleHeader de la web.
class EsEncabezado extends StatelessWidget {
  const EsEncabezado({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.accion,
  });

  final String titulo;
  final String subtitulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: EsTexto.titulo(t.fg)),
              const SizedBox(height: 4),
              Text(subtitulo, style: EsTexto.subtitulo(t.subtle)),
            ],
          ),
        ),
        if (accion != null) ...[const SizedBox(width: 12), accion!],
      ],
    );
  }
}

// ============================================================
// BUSCADOR
// ============================================================

class EsBuscador extends StatelessWidget {
  const EsBuscador({
    super.key,
    required this.onChanged,
    this.hint = 'Buscar...',
    this.controller,
  });

  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: EsTexto.cuerpo(t.fg),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: EsTexto.cuerpo(t.subtle),
        prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.subtle),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsMedida.radioBoton),
          borderSide: BorderSide(color: t.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsMedida.radioBoton),
          borderSide: const BorderSide(color: EsColor.gold, width: 1.4),
        ),
      ),
    );
  }
}

// ============================================================
// ETIQUETAS: ID Y ESTADO
// ============================================================

/// ID en monoespaciado sobre fondo suave (web: IdBadge).
class EsIdBadge extends StatelessWidget {
  const EsIdBadge(this.id, {super.key, this.color = EsColor.gold});

  final String id;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(id, style: EsTexto.id(color)),
    );
  }
}

/// Estado en forma de píldora (web: Pill).
class EsPill extends StatelessWidget {
  const EsPill(this.texto, {super.key, required this.color, this.icono});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(texto, style: EsTexto.pill(color)),
        ],
      ),
    );
  }
}

// ============================================================
// TARJETAS
// ============================================================

/// Tarjeta base: fondo de tarjeta, borde suave y radio 12.
class EsTarjeta extends StatelessWidget {
  const EsTarjeta({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.colorAcento,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Si se indica, la tarjeta lleva una franja de ese color a la izquierda.
  final Color? colorAcento;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final radio = BorderRadius.circular(EsMedida.radioCard);
    return Material(
      color: t.cardBg,
      borderRadius: radio,
      child: InkWell(
        onTap: onTap,
        borderRadius: radio,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radio,
            border: Border.all(color: t.border),
          ),
          child: ClipRRect(
            borderRadius: radio,
            child: Container(
              decoration: colorAcento == null
                  ? null
                  : BoxDecoration(
                      border: Border(
                          left: BorderSide(color: colorAcento!, width: 4)),
                    ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Indicador (web: Kpi): franja de color a la izquierda, etiqueta y valor grande.
class EsKpi extends StatelessWidget {
  const EsKpi({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.color,
    this.nota,
    this.onTap,
  });

  final String etiqueta;
  final String valor;
  final Color color;
  final String? nota;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return EsTarjeta(
      onTap: onTap,
      colorAcento: color,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(etiqueta.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EsTexto.etiqueta(t.subtle)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(valor, style: EsTexto.kpiValor(t.fg)),
          ),
          if (nota != null) ...[
            const SizedBox(height: 2),
            Text(nota!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EsTexto.pequeno(t.subtle)),
          ],
        ],
      ),
    );
  }
}

/// Fila de KPIs que se desliza de lado cuando no caben (cada uno mide 150).
class EsFilaKpis extends StatelessWidget {
  const EsFilaKpis({super.key, required this.kpis});

  final List<EsKpi> kpis;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: EsMedida.margen),
        itemCount: kpis.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(width: 150, child: kpis[i]),
      ),
    );
  }
}

/// Barra de avance 0–100 % (web: BarraAvance): naranja, dorada o verde según el avance.
class EsBarraAvance extends StatelessWidget {
  const EsBarraAvance({super.key, required this.porcentaje, this.mostrarTexto = true});

  final double porcentaje;
  final bool mostrarTexto;

  static Color colorDe(double p) =>
      p >= 100 ? EsColor.success : (p >= 50 ? EsColor.gold : EsColor.warning);

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final p = porcentaje.clamp(0, 100).toDouble();
    final color = colorDe(p);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(height: 8, color: t.inputBg),
                FractionallySizedBox(
                  widthFactor: p / 100,
                  child: Container(height: 8, color: color),
                ),
              ],
            ),
          ),
        ),
        if (mostrarTexto) ...[
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text('${p.toStringAsFixed(0)}%',
                textAlign: TextAlign.right, style: EsTexto.pill(color)),
          ),
        ],
      ],
    );
  }
}

// ============================================================
// FILTROS
// ============================================================

/// Chips para filtrar por estado. Muestra el conteo de cada opción.
class EsFiltros extends StatelessWidget {
  const EsFiltros({
    super.key,
    required this.opciones,
    required this.seleccion,
    required this.onCambiar,
    this.conteos = const {},
    this.colores = const {},
  });

  final List<String> opciones;
  final String seleccion;
  final ValueChanged<String> onCambiar;
  final Map<String, int> conteos;
  final Map<String, Color> colores;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: EsMedida.margen),
        itemCount: opciones.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final o = opciones[i];
          final activo = o == seleccion;
          final color = colores[o] ?? EsColor.gold;
          final n = conteos[o];
          return InkWell(
            onTap: () => onCambiar(o),
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: activo ? color.withValues(alpha: 0.16) : t.cardBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: activo ? color.withValues(alpha: 0.7) : t.border),
              ),
              child: Text(
                n == null ? o : '$o · $n',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: activo ? FontWeight.w700 : FontWeight.w600,
                  color: activo ? (color == EsColor.gold ? t.goldTexto : color) : t.subtle,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// BOTONES
// ============================================================

/// Botón principal: degradado dorado con texto oscuro (igual que la web).
class EsBotonPrincipal extends StatelessWidget {
  const EsBotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
    this.color,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;

  /// Si se indica, el botón es de ese color plano (ej. verde para "Marcar como pagada").
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null && !cargando;
    final textoColor = color == null ? const Color(0xFF121212) : Colors.white;
    return Opacity(
      opacity: habilitado ? 1 : 0.5,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: color,
          gradient: color == null
              ? const LinearGradient(
                  colors: [EsColor.gold, EsColor.goldLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(EsMedida.radioBoton),
          boxShadow: habilitado
              ? [
                  BoxShadow(
                    color: (color ?? EsColor.gold).withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: habilitado ? onPressed : null,
            borderRadius: BorderRadius.circular(EsMedida.radioBoton),
            child: Center(
              child: cargando
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: textoColor),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icono != null) ...[
                          Icon(icono, size: 18, color: textoColor),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          texto,
                          style: GoogleFonts.montserrat(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: textoColor,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón con borde (acciones secundarias).
class EsBotonBorde extends StatelessWidget {
  const EsBotonBorde({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.color = EsColor.gold,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final c = color == EsColor.gold ? t.goldTexto : color;
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c,
          disabledForegroundColor: t.subtle,
          side: BorderSide(
              color: onPressed == null ? t.border : color.withValues(alpha: 0.6),
              width: 1.4),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(EsMedida.radioBoton)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[Icon(icono, size: 17), const SizedBox(width: 6)],
            Flexible(
              child: Text(texto,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SECCIONES Y DATOS
// ============================================================

/// Título de sección dorado en mayúsculas con una línea suave.
class EsTituloSeccion extends StatelessWidget {
  const EsTituloSeccion(this.texto, {super.key, this.icono, this.derecha});

  final String texto;
  final IconData? icono;
  final Widget? derecha;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (icono != null) ...[
            Icon(icono, size: 15, color: EsColor.gold),
            const SizedBox(width: 6),
          ],
          Text(texto.toUpperCase(), style: EsTexto.seccion()),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  EsColor.gold.withValues(alpha: 0.45),
                  EsColor.gold.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          if (derecha != null) ...[const SizedBox(width: 8), derecha!],
        ],
      ),
    );
  }
}

/// Dato con etiqueta pequeña arriba y valor abajo.
class EsDato extends StatelessWidget {
  const EsDato({super.key, required this.etiqueta, required this.valor, this.colorValor});

  final String etiqueta;
  final String valor;
  final Color? colorValor;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(etiqueta.toUpperCase(), style: EsTexto.etiqueta(t.subtle)),
        const SizedBox(height: 3),
        Text(valor, style: EsTexto.cuerpoFuerte(colorValor ?? t.fg)),
      ],
    );
  }
}

/// Cuadrícula de datos en dos columnas (como el detalle en tarjetas de la web).
class EsCuadriculaDatos extends StatelessWidget {
  const EsCuadriculaDatos({super.key, required this.datos});

  final List<EsDato> datos;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final filas = <Widget>[];
    for (var i = 0; i < datos.length; i += 2) {
      filas.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: datos[i]),
          const SizedBox(width: 12),
          Expanded(child: i + 1 < datos.length ? datos[i + 1] : const SizedBox()),
        ],
      ));
      if (i + 2 < datos.length) filas.add(const SizedBox(height: 14));
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(EsMedida.radioCard),
        border: Border.all(color: t.border),
      ),
      child: Column(children: filas),
    );
  }
}

/// Aviso informativo (web: recuadro azul con ícono de información).
class EsAviso extends StatelessWidget {
  const EsAviso({super.key, required this.texto, this.color = EsColor.info, this.icono = Icons.info_outline_rounded});

  final String texto;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(EsMedida.radioBoton),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: EsTexto.pequeno(t.subtle).copyWith(height: 1.45, fontSize: 12))),
        ],
      ),
    );
  }
}

/// Mensaje cuando no hay registros (web: "No hay registros disponibles").
class EsVacio extends StatelessWidget {
  const EsVacio({super.key, required this.texto, this.icono = Icons.inbox_outlined});

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: EsColor.gold.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, color: EsColor.gold, size: 26),
          ),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center, style: EsTexto.cuerpo(t.subtle)),
        ],
      ),
    );
  }
}

/// Botón circular de acción (web: ActionCircleBtn).
class EsBotonCirculo extends StatelessWidget {
  const EsBotonCirculo({
    super.key,
    required this.icono,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  final IconData icono;
  final Color color;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final boton = Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: Icon(icono, size: 17, color: color),
        ),
      ),
    );
    return tooltip == null ? boton : Tooltip(message: tooltip!, child: boton);
  }
}

// ============================================================
// CAMPOS DE FORMULARIO
// ============================================================

/// Etiqueta de campo: 11/700 en mayúsculas; el asterisco final sale en rojo.
class EsEtiquetaCampo extends StatelessWidget {
  const EsEtiquetaCampo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final obligatorio = texto.endsWith(' *');
    final base = obligatorio ? texto.substring(0, texto.length - 2) : texto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: base.toUpperCase(), style: EsTexto.etiqueta(t.subtle)),
        if (obligatorio)
          TextSpan(text: ' *', style: EsTexto.etiqueta(EsColor.danger)),
      ])),
    );
  }
}

/// Decoración de los campos: fondo inputBg, radio 8, borde rojo si hay error.
InputDecoration esDecoracionCampo(
  BuildContext context, {
  String? hint,
  IconData? icono,
  String? error,
  Widget? sufijo,
}) {
  final t = EsTema.of(context);
  OutlineInputBorder borde(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(EsMedida.radioInput),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    isDense: true,
    hintText: hint,
    hintStyle: EsTexto.cuerpo(t.subtle.withValues(alpha: 0.7)),
    prefixIcon: icono == null ? null : Icon(icono, size: 18, color: t.subtle),
    suffixIcon: sufijo,
    filled: true,
    fillColor: t.inputBg,
    errorText: error,
    errorMaxLines: 3,
    errorStyle: GoogleFonts.montserrat(
        fontSize: 11, fontWeight: FontWeight.w600, color: EsColor.danger),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: borde(t.border),
    focusedBorder: borde(EsColor.gold, 1.5),
    errorBorder: borde(EsColor.danger, 1.2),
    focusedErrorBorder: borde(EsColor.danger, 1.5),
  );
}

// ============================================================
// HOJAS, CONFIRMACIONES Y AVISOS
// ============================================================

/// Hoja inferior con la franja dorada arriba (equivale al Modal de la web).
/// `contenido` recibe un StateSetter para refrescar la hoja sin cerrar.
Future<T?> mostrarHoja<T>(
  BuildContext context, {
  required String titulo,
  String? subtitulo,
  IconData? icono,
  required Widget Function(BuildContext context, StateSetter refrescar) contenido,
  Widget Function(BuildContext context, StateSetter refrescar)? pie,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final t = EsTema.of(ctx);
      return StatefulBuilder(
        builder: (ctx, refrescar) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.92),
            decoration: BoxDecoration(
              color: t.cardBg,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(EsMedida.radioModal + 4)),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(EsMedida.radioModal + 4)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          colors: [EsColor.gold, EsColor.goldLight]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: t.borderFuerte,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                    child: Row(
                      children: [
                        if (icono != null) ...[
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: EsColor.gold.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icono, color: EsColor.gold, size: 19),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(titulo, style: EsTexto.tituloHoja(t.fg)),
                              if (subtitulo != null) ...[
                                const SizedBox(height: 2),
                                Text(subtitulo, style: EsTexto.pequeno(t.subtle)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: t.subtle),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: t.border),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: contenido(ctx, refrescar),
                    ),
                  ),
                  if (pie != null) ...[
                    Divider(height: 1, color: t.border),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: pie(ctx, refrescar),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Confirmación (web: ConfirmDialog). Devuelve true si el usuario confirma.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String textoConfirmar,
  Color color = EsColor.gold,
  IconData icono = Icons.help_outline_rounded,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final t = EsTema.of(ctx);
      return Dialog(
        backgroundColor: t.cardBg,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EsMedida.radioModal)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, color: color, size: 26),
              ),
              const SizedBox(height: 14),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                      fontSize: 17, fontWeight: FontWeight.w800, color: t.fg)),
              const SizedBox(height: 8),
              Text(mensaje,
                  textAlign: TextAlign.center,
                  style: EsTexto.cuerpo(t.subtle)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: EsBotonBorde(
                      texto: 'Cancelar',
                      color: t.subtle,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: color,
                          foregroundColor:
                              color == EsColor.gold ? const Color(0xFF121212) : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(EsMedida.radioBoton)),
                        ),
                        child: Text(textoConfirmar,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.montserrat(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                    ),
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

enum EsTipoAviso { exito, error, info }

/// Aviso corto abajo de la pantalla (equivale a los toast de la web).
void avisar(BuildContext context, String texto, {EsTipoAviso tipo = EsTipoAviso.exito}) {
  final t = EsTema.of(context);
  final (color, icono) = switch (tipo) {
    EsTipoAviso.exito => (EsColor.success, Icons.check_circle_rounded),
    EsTipoAviso.error => (EsColor.danger, Icons.error_rounded),
    EsTipoAviso.info => (EsColor.info, Icons.info_rounded),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.cardBg,
      elevation: 6,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EsMedida.radioBoton),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      content: Row(
        children: [
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: EsTexto.cuerpo(t.fg))),
        ],
      ),
    ));
}
