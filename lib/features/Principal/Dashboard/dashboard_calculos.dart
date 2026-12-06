import '../../../core/datos/taller_datos.dart';
import '../../../core/datos/taller_modelos.dart';
import '../../../core/tema/eslabon_tema.dart';

/// Cálculos del Dashboard (lo mismo que hace dashboard_service.py en el backend de la web).

enum TipoPeriodo { mes, trimestre, semestre, anio }

const _nombresMes = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];
const _mesCorto = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

/// Periodo a consultar: tipo + año + número (mes 1-12, trimestre 1-4, semestre 1-2; 1 si es año).
class Periodo {
  Periodo(this.tipo, this.anio, this.numero);

  factory Periodo.actual(TipoPeriodo tipo) {
    final h = DateTime.now();
    return Periodo(tipo, h.year, switch (tipo) {
      TipoPeriodo.mes => h.month,
      TipoPeriodo.trimestre => (h.month - 1) ~/ 3 + 1,
      TipoPeriodo.semestre => (h.month - 1) ~/ 6 + 1,
      TipoPeriodo.anio => 1,
    });
  }

  final TipoPeriodo tipo;
  final int anio;
  final int numero;

  int get _meses => switch (tipo) {
        TipoPeriodo.mes => 1,
        TipoPeriodo.trimestre => 3,
        TipoPeriodo.semestre => 6,
        TipoPeriodo.anio => 12,
      };

  int get _mesInicio => tipo == TipoPeriodo.anio ? 1 : (numero - 1) * _meses + 1;

  DateTime get desde => DateTime(anio, _mesInicio, 1);
  DateTime get hasta => DateTime(anio, _mesInicio + _meses, 0, 23, 59, 59); // último día

  bool contiene(DateTime f) => !f.isBefore(desde) && !f.isAfter(hasta);

  bool get enCurso => contiene(DateTime.now());
  bool get esFuturo => desde.isAfter(DateTime.now());

  Periodo get anterior {
    final total = tipo == TipoPeriodo.anio ? 1 : 12 ~/ _meses;
    if (tipo == TipoPeriodo.anio) return Periodo(tipo, anio - 1, 1);
    return numero == 1 ? Periodo(tipo, anio - 1, total) : Periodo(tipo, anio, numero - 1);
  }

  Periodo get siguiente {
    final total = tipo == TipoPeriodo.anio ? 1 : 12 ~/ _meses;
    if (tipo == TipoPeriodo.anio) return Periodo(tipo, anio + 1, 1);
    return numero == total ? Periodo(tipo, anio + 1, 1) : Periodo(tipo, anio, numero + 1);
  }

  String get etiqueta => switch (tipo) {
        TipoPeriodo.mes => '${_nombresMes[numero - 1]} $anio',
        TipoPeriodo.trimestre => 'Trimestre $numero de $anio',
        TipoPeriodo.semestre => 'Semestre $numero de $anio',
        TipoPeriodo.anio => 'Año $anio',
      };

  /// Qué es cada barra de las gráficas.
  String get unidadTramo => tipo == TipoPeriodo.mes ? 'Semana' : 'Mes';

  /// Tramos de las gráficas: semanas del mes o meses del periodo.
  List<(String, DateTime, DateTime)> get tramos {
    if (tipo == TipoPeriodo.mes) {
      final fin = DateTime(anio, numero + 1, 0).day;
      return [
        for (var i = 0; i * 7 < fin; i++)
          (
            'S${i + 1}',
            DateTime(anio, numero, i * 7 + 1),
            DateTime(anio, numero, (i * 7 + 7 > fin ? fin : i * 7 + 7), 23, 59, 59),
          ),
      ];
    }
    return [
      for (var m = _mesInicio; m < _mesInicio + _meses; m++)
        (_mesCorto[m - 1], DateTime(anio, m, 1), DateTime(anio, m + 1, 0, 23, 59, 59)),
    ];
  }
}

/// Variación % frente al periodo anterior (null = no hay con qué comparar).
double? variacion(num actual, num anterior) => anterior == 0 ? null : (actual - anterior) / anterior * 100;

/// Ingreso de una remisión entregada.
class IngresoRemision {
  IngresoRemision(this.entrega);
  final Entrega entrega;
  String get idRemision => entrega.idRemision;
  String get cliente => entrega.cliente;
  DateTime get fecha => DateTime.parse(entrega.fechaFinalizacion);
  int get prendas => entrega.cantidadEntregada;
  double get valor => entrega.precioTotal;
  double get pagado => entrega.pagada ? valor : 0;
  double get pendiente => valor - pagado;
  String get estadoPago => entrega.pagada ? 'Pagada' : 'Pendiente';
}

class Dashboard {
  Dashboard(this.d);
  final TallerDatos d;

  static DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);
  static DateTime get _hoy => _dia(DateTime.now());

  // ------------------------------------------------------------
  // Requiere atención hoy
  // ------------------------------------------------------------
  List<Remision> get porAprobar =>
      d.remisiones.where((r) => r.estado == EstadoRemision.pendiente).toList()
        ..sort((a, b) => a.fechaRecibo.compareTo(b.fechaRecibo));

  /// Producción en curso más próxima a su fecha de entrega.
  Produccion? get produccionPrioritaria {
    final l = d.producciones.where((p) => p.estado == EstadoProduccion.enProduccion).toList()
      ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    return l.isEmpty ? null : l.first;
  }

  int diasPara(String fecha) => DateTime.parse(fecha).difference(_hoy).inDays;

  List<Remision> get listasParaEntregar =>
      d.remisiones.where((r) => r.estado == EstadoRemision.terminada).toList();

  /// Remisiones sin entregar cuya fecha de entrega ya pasó.
  List<Remision> get atrasadas => d.remisiones
      .where((r) =>
          (r.estado == EstadoRemision.aprobada ||
              r.estado == EstadoRemision.enProduccion ||
              r.estado == EstadoRemision.terminada) &&
          DateTime.parse(r.fechaEntrega).isBefore(_hoy))
      .toList();

  List<Entrega> get porCobrar => d.entregas.where((e) => !e.pagada).toList()
    ..sort((a, b) => a.fechaFinalizacion.compareTo(b.fechaFinalizacion));

  List<InsumoTaller> get stockBajo => d.insumosTaller.where((i) => i.stockBajo).toList();

  // ------------------------------------------------------------
  // Ingresos por remisiones
  // ------------------------------------------------------------
  List<IngresoRemision> ingresosDe(Periodo p) => [
        for (final e in d.entregas)
          if (p.contiene(DateTime.parse(e.fechaFinalizacion))) IngresoRemision(e),
      ]..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Las últimas N remisiones entregadas.
  List<IngresoRemision> ultimas(int n) {
    final l = d.entregas.map(IngresoRemision.new).toList()..sort((a, b) => b.fecha.compareTo(a.fecha));
    return l.take(n).toList();
  }

  List<IngresoRemision> elegidas(Set<String> ids) =>
      d.entregas.where((e) => ids.contains(e.idRemision)).map(IngresoRemision.new).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  // ------------------------------------------------------------
  // Producción
  // ------------------------------------------------------------
  int unidadesConfeccionadas(DateTime desde, DateTime hasta) => d.registros
      .where((r) => !r.fecha.isBefore(desde) && !r.fecha.isAfter(hasta))
      .fold<int>(0, (s, r) => s + r.cantidad);

  List<Entrega> entregasDe(Periodo p) =>
      d.entregas.where((e) => p.contiene(DateTime.parse(e.fechaFinalizacion))).toList();

  /// (a tiempo, tarde)
  (int, int) entregasATiempo(Periodo p) {
    var a = 0, t = 0;
    for (final e in entregasDe(p)) {
      if (!DateTime.parse(e.fechaFinalizacion).isAfter(DateTime.parse(e.remision.fechaEntrega))) {
        a++;
      } else {
        t++;
      }
    }
    return (a, t);
  }

  /// Días promedio desde que llega la remisión hasta que se entrega.
  double? diasPromedio(Periodo p) {
    final l = entregasDe(p);
    if (l.isEmpty) return null;
    final total = l.fold<int>(0, (s, e) =>
        s + DateTime.parse(e.fechaFinalizacion).difference(DateTime.parse(e.remision.fechaRecibo)).inDays);
    return total / l.length;
  }

  List<(String, int)> unidadesPorEmpleado(Periodo p) {
    final m = <String, int>{};
    for (final r in d.registros.where((r) => p.contiene(r.fecha))) {
      m[r.empleado] = (m[r.empleado] ?? 0) + r.cantidad;
    }
    final l = m.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
    return l;
  }

  // ------------------------------------------------------------
  // Empleados
  // ------------------------------------------------------------
  int get activos => d.empleados.length;
  int get presentesHoy => d.empleados.where((e) => e.asistencia == EstadoAsistencia.presente).length;
  int get enTaller => d.empleados.where((e) => e.enTaller).length;
  int get conTarea => d.empleados.where((e) => d.tareaPendienteDe(e) != null).length;
  int get conNovedad => d.empleados
      .where((e) =>
          e.asistencia == EstadoAsistencia.permiso ||
          e.asistencia == EstadoAsistencia.incapacidad ||
          e.asistencia == EstadoAsistencia.vacaciones)
      .length;

  Iterable<(DateTime, String, double)> _asistenciaDe(String idEmpleado, DateTime desde, DateTime hasta) =>
      (d.asistencia[idEmpleado] ?? const []).where((x) => !x.$1.isBefore(desde) && !x.$1.isAfter(hasta));

  /// (presentes, faltas, novedades, horas)
  (int, int, int, double) resumenAsistencia(DateTime desde, DateTime hasta, {String? empleado}) {
    var pres = 0, faltas = 0, nov = 0;
    var horas = 0.0;
    for (final e in d.empleados.where((e) => empleado == null || e.id == empleado)) {
      for (final x in _asistenciaDe(e.id, desde, hasta)) {
        if (x.$2 == EstadoAsistencia.presente) {
          pres++;
        } else if (x.$2 == EstadoAsistencia.noPresente) {
          faltas++;
        } else {
          nov++;
        }
        horas += x.$3;
      }
    }
    return (pres, faltas, nov, horas);
  }

  double? porcentajeAsistencia(DateTime desde, DateTime hasta, {String? empleado}) {
    final (p, f, n, _) = resumenAsistencia(desde, hasta, empleado: empleado);
    final total = p + f + n;
    return total == 0 ? null : p / total * 100;
  }

  /// Desempeño de cada empleado en el periodo, ordenado por unidades.
  List<DesempenoEmpleado> desempeno(Periodo p) {
    final l = <DesempenoEmpleado>[];
    for (final e in d.empleados) {
      final regs = d.registros.where((r) => r.asignacion.empleado.id == e.id && p.contiene(r.fecha)).toList();
      final buenas = regs.fold<int>(0, (s, r) => s + r.cantidad);
      final malas = regs.fold<int>(0, (s, r) => s + r.cantidadDefectuosa);
      final (pres, _, _, horas) = resumenAsistencia(p.desde, p.hasta, empleado: e.id);
      final procesos = <String, int>{};
      for (final r in regs) {
        procesos[r.asignacion.paso.proceso] = (procesos[r.asignacion.paso.proceso] ?? 0) + r.cantidad;
      }
      String? principal;
      var max = 0;
      procesos.forEach((k, v) {
        if (v > max) {
          max = v;
          principal = k;
        }
      });
      l.add(DesempenoEmpleado(
        empleado: e,
        unidades: buenas,
        defectuosas: malas,
        calidad: buenas + malas == 0 ? null : buenas / (buenas + malas) * 100,
        diasPresente: pres,
        asistencia: porcentajeAsistencia(p.desde, p.hasta, empleado: e.id),
        horas: horas,
        unidadesPorDia: pres == 0 ? null : buenas / pres,
        procesoPrincipal: principal,
        porProceso: procesos,
      ));
    }
    l.sort((a, b) => b.unidades.compareTo(a.unidades));
    return l;
  }

  /// Quién rinde mejor en cada proceso: (proceso, empleado, unidades).
  List<(String, String, int)> mejorPorProceso(Periodo p) {
    final mejor = <String, (String, int)>{};
    for (final x in desempeno(p)) {
      x.porProceso.forEach((proceso, u) {
        final actual = mejor[proceso];
        if (actual == null || u > actual.$2) mejor[proceso] = (x.empleado.nombre, u);
      });
    }
    return mejor.entries.map((e) => (e.key, e.value.$1, e.value.$2)).toList()
      ..sort((a, b) => b.$3.compareTo(a.$3));
  }

  // ------------------------------------------------------------
  // Compras (para la gráfica; el módulo de Compras es de otro compañero)
  // ------------------------------------------------------------
  List<CompraResumen> comprasDe(Periodo p) => d.compras.where((c) => p.contiene(c.fecha)).toList();

  /// (proveedor, total) de mayor a menor.
  List<(String, double)> comprasPorProveedor(Periodo p) {
    final m = <String, double>{};
    for (final c in comprasDe(p)) {
      m[c.proveedor] = (m[c.proveedor] ?? 0) + c.total;
    }
    return m.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  }

  // ------------------------------------------------------------
  // Clientes
  // ------------------------------------------------------------
  /// Top 5 clientes por el valor de sus remisiones entregadas: (cliente, valor, prendas, entregas, participación).
  List<(String, double, int, int, double)> topClientes(Periodo p) {
    final ingresos = ingresosDe(p);
    final total = ingresos.fold<double>(0, (s, i) => s + i.valor);
    final m = <String, (double, int, int)>{};
    for (final i in ingresos) {
      final a = m[i.cliente] ?? (0.0, 0, 0);
      m[i.cliente] = (a.$1 + i.valor, a.$2 + i.prendas, a.$3 + 1);
    }
    final l = m.entries
        .map((e) => (e.key, e.value.$1, e.value.$2, e.value.$3, total == 0 ? 0.0 : e.value.$1 / total * 100))
        .toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return l.take(5).toList();
  }

  List<Remision> remisionesRecibidas(Periodo p) =>
      d.remisiones.where((r) => p.contiene(DateTime.parse(r.fechaRecibo))).toList();
}

class DesempenoEmpleado {
  DesempenoEmpleado({
    required this.empleado,
    required this.unidades,
    required this.defectuosas,
    required this.calidad,
    required this.diasPresente,
    required this.asistencia,
    required this.horas,
    required this.unidadesPorDia,
    required this.procesoPrincipal,
    required this.porProceso,
  });

  final Empleado empleado;
  final int unidades;
  final int defectuosas;
  final double? calidad;
  final int diasPresente;
  final double? asistencia;
  final double horas;
  final double? unidadesPorDia;
  final String? procesoPrincipal;
  final Map<String, int> porProceso;
}

/// 12345 → "12.345"
String numero(num n) => pesos(n).replaceFirst('\$', '');
