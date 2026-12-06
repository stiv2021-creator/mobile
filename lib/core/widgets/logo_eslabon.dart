import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../datos/logo_trazos.dart';
import '../tema/eslabon_tema.dart';

// ============================================================
// LOGO DE ESLABÓN QUE SE COSE
// ============================================================

/// Logo real de Eslabón dibujado con trazos, igual que en el inicio de sesión de la web:
/// primero la aguja con su hilo, luego los eslabones (de derecha a izquierda) y al final
/// ESLABÓN letra por letra. Cada trazo se cose (contorno) y después se rellena de dorado.
class LogoEslabon extends StatefulWidget {
  const LogoEslabon({
    super.key,
    this.ancho = 220,
    this.animar = true,
    this.alTerminar,
  });

  final double ancho;

  /// false: el logo aparece completo, sin animación.
  final bool animar;

  /// Se llama cuando termina de coserse (sirve para mostrar lo que va después).
  final VoidCallback? alTerminar;

  /// Igual que VELOCIDAD_LOGO en la web (más bajo = más rápido).
  static const double velocidad = 0.55;

  /// Segundos que tarda todo el logo, incluido el relleno final.
  static double get duracionTotal {
    var fin = 0.0;
    for (final t in logoTrazos) {
      final f = (t.retraso + t.duracion) * velocidad;
      if (f > fin) fin = f;
    }
    return fin + 0.4;
  }

  @override
  State<LogoEslabon> createState() => _LogoEslabonState();
}

class _LogoEslabonState extends State<LogoEslabon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: Duration(
          milliseconds: (LogoEslabon.duracionTotal * 1000).round()),
    );
    if (!widget.animar) _c.value = 1; // sale completo desde el primer cuadro
    // Si el sistema pide reducir el movimiento, el logo sale completo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sinMovimiento = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (widget.animar && !sinMovimiento) {
        _c.forward().whenComplete(() => widget.alTerminar?.call());
      } else {
        _c.value = 1;
        widget.alTerminar?.call();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alto = widget.ancho * logoAlto / logoAncho;
    return Semantics(
      label: 'Eslabón',
      image: true,
      child: SizedBox(
        width: widget.ancho,
        height: alto,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            painter: _LogoPainter(
                segundos: _c.value * LogoEslabon.duracionTotal,
                completo: _c.value >= 1),
          ),
        ),
      ),
    );
  }
}

/// Trazos ya convertidos a Path (se calculan una sola vez).
class _TrazosCache {
  _TrazosCache._();

  static List<Path>? _paths;
  static List<List<PathMetric>>? _metricas;

  static List<Path> get paths {
    _paths ??= logoTrazos.map((t) {
      final p = Path()..fillType = PathFillType.evenOdd;
      for (final c in t.contornos) {
        p.moveTo(c[0], c[1]);
        for (var i = 2; i + 1 < c.length; i += 2) {
          p.lineTo(c[i], c[i + 1]);
        }
        p.close();
      }
      return p;
    }).toList();
    return _paths!;
  }

  static List<List<PathMetric>> get metricas {
    _metricas ??= paths.map((p) => p.computeMetrics().toList()).toList();
    return _metricas!;
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.segundos, required this.completo});

  final double segundos;
  final bool completo;

  static double _curva(double x) => Curves.easeInOutCubic.transform(x);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / logoAncho;
    canvas.save();
    canvas.scale(k);
    canvas.translate(-logoX, -logoY);

    final paths = _TrazosCache.paths;
    final metricas = _TrazosCache.metricas;
    const v = LogoEslabon.velocidad;

    for (var i = 0; i < logoTrazos.length; i++) {
      final t = logoTrazos[i];
      if (completo) {
        canvas.drawPath(paths[i], Paint()..color = EsColor.gold);
        continue;
      }
      final inicio = t.retraso * v;
      final dur = t.duracion * v;
      final avance = ((segundos - inicio) / dur).clamp(0.0, 1.0).toDouble();
      if (avance <= 0) continue;
      final relleno = ((segundos - (inicio + dur - 0.05)) / 0.4).clamp(0.0, 1.0).toDouble();

      // Relleno dorado que aparece cuando el contorno ya está cosido
      if (relleno > 0) {
        canvas.drawPath(
            paths[i], Paint()..color = EsColor.gold.withValues(alpha: relleno));
      }
      // Contorno que se va cosiendo
      if (relleno < 1) {
        final lapiz = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3 / k // 1.3 px en pantalla
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = EsColor.goldLight.withValues(alpha: 1 - relleno);
        final a = _curva(avance);
        for (final m in metricas[i]) {
          canvas.drawPath(m.extractPath(0, m.length * a), lapiz);
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.segundos != segundos || old.completo != completo;
}

// ============================================================
// HILO DORADO DEL FONDO
// ============================================================

/// Hilo dorado que atraviesa el fondo con puntadas que avanzan despacio
/// (el mismo de la portada y del inicio de sesión de la web).
/// En el celular el recorrido se estira para ocupar toda la pantalla vertical.
class HiloFondo extends StatefulWidget {
  const HiloFondo({super.key, required this.dark, this.animar = true});

  final bool dark;

  /// true: el hilo se dibuja al entrar; false: aparece completo.
  final bool animar;

  @override
  State<HiloFondo> createState() => _HiloFondoState();
}

class _HiloFondoState extends State<HiloFondo> with TickerProviderStateMixin {
  late final AnimationController _dibujo;
  late final AnimationController _puntadas;

  @override
  void initState() {
    super.initState();
    _dibujo = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600));
    if (!widget.animar) _dibujo.value = 1;
    _puntadas =
        AnimationController(vsync: this, duration: const Duration(seconds: 6));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sinMovimiento = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (widget.animar && !sinMovimiento) {
        _dibujo.forward();
      } else {
        _dibujo.value = 1;
      }
      if (!sinMovimiento) _puntadas.repeat();
    });
  }

  @override
  void dispose() {
    _dibujo.dispose();
    _puntadas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_dibujo, _puntadas]),
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _HiloPainter(
              dark: widget.dark,
              dibujo: Curves.easeInOutCubic.transform(_dibujo.value),
              fase: _puntadas.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _HiloPainter extends CustomPainter {
  _HiloPainter({required this.dark, required this.dibujo, required this.fase});

  final bool dark;
  final double dibujo; // 0..1: cuánto del hilo está dibujado
  final double fase; // 0..1: movimiento de las puntadas

  Path _camino(HiloTrazo h, Size s) {
    // Se estira el recorrido (1440 × 800) a la pantalla. Así el hilo cruza todo el celular.
    double x(double v) => v / 1440 * s.width;
    double y(double v) => 0.06 * s.height + v / 800 * s.height * 0.9;
    final p = h.puntos;
    final path = Path()..moveTo(x(p[0]), y(p[1]));
    for (var i = 2; i + 5 < p.length; i += 6) {
      path.cubicTo(x(p[i]), y(p[i + 1]), x(p[i + 2]), y(p[i + 3]), x(p[i + 4]),
          y(p[i + 5]));
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final colorHilo = dark ? EsColor.gold : const Color(0xFFB0861A);
    final colorPuntada = dark ? EsColor.goldLight : EsColor.goldOscuro;

    for (final h in hilosFondo) {
      final camino = _camino(h, size);
      final metricas = camino.computeMetrics().toList();

      // Sombra suave en modo claro
      if (!dark) {
        final sombra = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = h.grueso ? 4 : 2.4
          ..color = const Color(0xFF6B4E0E).withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
        for (final m in metricas) {
          canvas.drawPath(
              m.extractPath(0, m.length * dibujo).shift(const Offset(1.5, 2.5)),
              sombra);
        }
      }

      // Hilo
      final hilo = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = h.grueso ? (dark ? 1.6 : 2.2) : (dark ? 0.8 : 1.2)
        ..color = colorHilo.withValues(
            alpha: h.grueso ? (dark ? 0.55 : 0.8) : (dark ? 0.3 : 0.48));
      for (final m in metricas) {
        canvas.drawPath(m.extractPath(0, m.length * dibujo), hilo);
      }

      // Puntadas: aparecen cuando el hilo terminó de dibujarse y avanzan despacio
      final visibles = ((dibujo - 0.85) / 0.15).clamp(0.0, 1.0).toDouble();
      if (visibles <= 0) continue;
      final puntada = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = h.grueso ? (dark ? 2.6 : 3.0) : (dark ? 1.8 : 2.2)
        ..color = colorPuntada.withValues(
            alpha: visibles *
                (h.grueso ? (dark ? 0.5 : 0.85) : (dark ? 0.27 : 0.5)));
      const largo = 8.0, hueco = 44.0, paso = largo + hueco;
      for (final m in metricas) {
        var d = (fase * paso * 3) % paso - paso; // múltiplo de paso: el ciclo no salta
        while (d < m.length) {
          final a = d.clamp(0.0, m.length).toDouble();
          final b = (d + largo).clamp(0.0, m.length).toDouble();
          if (b > a) canvas.drawPath(m.extractPath(a, b), puntada);
          d += paso;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HiloPainter old) =>
      old.dibujo != dibujo || old.fase != fase || old.dark != dark;
}
