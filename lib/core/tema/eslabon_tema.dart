import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta y medidas de Eslabón, copiadas del sistema de diseño de la web
/// (frontend/src/features/produccion/components/ui.tsx).
/// Así la app móvil se ve igual que el aplicativo web.
class EsColor {
  EsColor._();

  // Marca
  static const Color gold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFE6B84A);
  static const Color goldOscuro = Color(0xFF8E6A0F); // texto dorado sobre fondo claro

  // Estados
  static const Color danger = Color(0xFFDC3545);
  static const Color dangerBg = Color(0xFFFDECEA);
  static const Color success = Color(0xFF28A745);
  static const Color successBg = Color(0xFFDCF7E6);
  static const Color warning = Color(0xFFFD7E14);
  static const Color warningBg = Color(0xFFFFF3E0);
  static const Color info = Color(0xFF4A90E2);
  static const Color infoBg = Color(0xFFE3F2FD);
  static const Color purple = Color(0xFF7C4DFF); // solo "En producción"
  static const Color gris = Color(0xFF8A8A8A); // "Por asignar"
}

/// Colores que cambian con el modo claro / oscuro (equivale a `tema(dark)` de la web).
class EsTema {
  const EsTema._(this.dark);

  final bool dark;

  static EsTema of(BuildContext context) =>
      EsTema._(Theme.of(context).brightness == Brightness.dark);

  Color get fg => dark ? const Color(0xFFF8F9FA) : const Color(0xFF121212);
  Color get subtle => dark ? const Color(0xFF9A9A9A) : const Color(0xFF6B6B6B);
  Color get cardBg => dark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get bg => dark ? const Color(0xFF121212) : const Color(0xFFF8F9FA);
  Color get surface => dark ? const Color(0xFF252525) : const Color(0xFFF8F8F8);
  Color get inputBg => dark ? const Color(0xFF2A2A2A) : const Color(0xFFF3F3F5);
  Color get border => dark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.08);
  Color get borderFuerte => dark
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.black.withValues(alpha: 0.12);

  /// Texto dorado legible en los dos modos.
  Color get goldTexto => dark ? EsColor.goldLight : EsColor.goldOscuro;
}

/// Tipografía (Montserrat), con los mismos tamaños de la web ajustados al celular.
class EsTexto {
  EsTexto._();

  static TextStyle _m(double size, FontWeight w, Color c,
          {double? ls, double? h}) =>
      GoogleFonts.montserrat(
          fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h);

  /// Título del módulo (web: 24/800).
  static TextStyle titulo(Color c) => _m(22, FontWeight.w800, c, h: 1.15);
  static TextStyle subtitulo(Color c) => _m(13, FontWeight.w400, c, h: 1.35);
  static TextStyle tituloHoja(Color c) => _m(16, FontWeight.w700, c);
  static TextStyle cuerpo(Color c) => _m(13, FontWeight.w500, c, h: 1.35);
  static TextStyle cuerpoFuerte(Color c) => _m(13, FontWeight.w700, c);
  static TextStyle pequeno(Color c) => _m(11, FontWeight.w500, c);

  /// Etiqueta de campo (web: 11/700 MAYÚSCULAS).
  static TextStyle etiqueta(Color c) =>
      _m(10.5, FontWeight.w700, c, ls: 0.55);

  /// Encabezado de sección (web: encabezado de tabla, dorado y en mayúsculas).
  static TextStyle seccion() =>
      _m(10.5, FontWeight.w700, EsColor.gold, ls: 0.6);
  static TextStyle kpiValor(Color c) => _m(22, FontWeight.w800, c, h: 1.1);
  static TextStyle pill(Color c) => _m(11, FontWeight.w700, c);
  static TextStyle id(Color c) => TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: c);
}

/// Radios y espaciados de la web.
class EsMedida {
  EsMedida._();
  static const double radioInput = 8;
  static const double radioBoton = 10;
  static const double radioCard = 12;
  static const double radioModal = 16;
  static const double margen = 16; // margen lateral de las pantallas en el celular
}

/// Formato de pesos colombianos: $1.234.567
String pesos(num valor) {
  final entero = valor.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write('.');
    buffer.write(entero[i]);
  }
  return '${valor < 0 ? '-' : ''}\$$buffer';
}

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
];

/// "2026-12-06" → "6 dic 2026"
String fechaCorta(String? yyyyMmDd) {
  if (yyyyMmDd == null || yyyyMmDd.length < 10) return '—';
  final f = DateTime.tryParse(yyyyMmDd.substring(0, 10));
  if (f == null) return yyyyMmDd;
  return '${f.day} ${_meses[f.month - 1]} ${f.year}';
}

/// DateTime → "6 dic, 3:45 p. m."
String fechaHora(DateTime f) {
  final h = f.hour % 12 == 0 ? 12 : f.hour % 12;
  final mm = f.minute.toString().padLeft(2, '0');
  final ampm = f.hour < 12 ? 'a. m.' : 'p. m.';
  return '${f.day} ${_meses[f.month - 1]}, $h:$mm $ampm';
}

/// DateTime → "2026-12-06"
String isoFecha(DateTime f) =>
    '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';
