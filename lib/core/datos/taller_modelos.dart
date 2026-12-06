import 'dart:typed_data';

/// Modelos de la app móvil. Tienen los mismos campos y reglas que la API de la web
/// (remisionService.ts, produccionService.ts, registroDiarioService.ts, entregaService.ts),
/// así que conectarlos al backend es solo cambiar de dónde salen los datos.

// ============================================================
// CATÁLOGOS (clientes, empleados, máquinas, procesos, piezas, insumos)
// ============================================================

class Cliente {
  Cliente({required this.nit, required this.nombre, this.activo = true});
  final String nit;
  final String nombre;
  final bool activo;
}

/// Estado de asistencia de hoy (igual que en Asistencia de la web).
class EstadoAsistencia {
  EstadoAsistencia._();
  static const presente = 'Presente';
  static const noPresente = 'No presente';
  static const permiso = 'Permiso';
  static const incapacidad = 'Incapacidad';
  static const vacaciones = 'Vacaciones';
}

class Empleado {
  Empleado({
    required this.id,
    required this.nombre,
    required this.cargo,
    this.asistencia = EstadoAsistencia.presente,
    this.enTaller = true,
  });

  final String id;
  final String nombre;
  final String cargo;

  /// Cómo llegó hoy. Solo a los que están en el taller (entrada sin salida) se les asigna.
  String asistencia;
  bool enTaller;
}

/// Máquina física del taller.
class Maquina {
  Maquina({required this.id, required this.nombre, required this.tipo, this.activa = true});
  final String id;
  final String nombre;
  final String tipo; // tipo de máquina (Parámetros)
  final bool activa;
}

/// Proceso del catálogo (Parámetros → Procesos) con los tipos de máquina que sirven.
class ProcesoCatalogo {
  const ProcesoCatalogo(this.nombre, this.tiposMaquina);
  final String nombre;

  /// Vacío = sirve cualquier máquina.
  final List<String> tiposMaquina;
}

/// Insumo del inventario del taller.
class InsumoTaller {
  InsumoTaller({
    required this.id,
    required this.nombre,
    required this.stock,
    required this.stockMinimo,
    required this.unidad,
  });
  final String id;
  final String nombre;
  int stock;
  final int stockMinimo;
  final String unidad;
  bool get stockBajo => stock <= stockMinimo;
}

// ============================================================
// REMISIONES
// ============================================================

/// Pendiente → Aprobada / Rechazada → En producción → Terminada → Entregada
class EstadoRemision {
  EstadoRemision._();
  static const pendiente = 'Pendiente';
  static const aprobada = 'Aprobada';
  static const rechazada = 'Rechazada';
  static const enProduccion = 'En producción';
  static const terminada = 'Terminada';
  static const entregada = 'Entregada';
  static const todos = [pendiente, aprobada, rechazada, enProduccion, terminada, entregada];
}

/// Talla de la remisión: prenda + talla + unidades (id_detalle_de_remision).
class LineaRemision {
  LineaRemision({
    required this.id,
    required this.prenda,
    required this.talla,
    required this.cantidad,
  });

  final String id;
  final String prenda; // nombre_de_la_pieza
  final String talla;
  final int cantidad;
}

/// Insumo que el cliente envía con la remisión ("Hilo · negro 45 m").
class InsumoEnviado {
  InsumoEnviado({
    required this.id,
    required this.nombre,
    required this.cantidad,
    required this.unidad,
    this.usada = 0,
  });

  final String id;
  String nombre;
  int cantidad;
  String unidad;

  /// Lo que ya se asignó a tareas de producción.
  int usada;
  int get disponible => cantidad - usada;
}

/// Archivo adjunto (ficha técnica, remisión firmada, comprobante).
class Soporte {
  Soporte({required this.nombre, required this.fecha, this.bytes});

  final String nombre;
  final DateTime fecha;

  /// Foto tomada en el celular. Los de ejemplo no traen bytes.
  final Uint8List? bytes;
}

/// Cambio de estado (línea de tiempo) de una remisión o de una producción.
class CambioEstado {
  CambioEstado({
    required this.anterior,
    required this.nuevo,
    required this.responsable,
    required this.fechaHora,
    this.tipoResponsable = 'Administrador',
  });

  final String? anterior; // null = se acaba de crear
  final String nuevo;
  final String responsable;
  final String tipoResponsable; // Administrador | Cliente | Sistema
  final DateTime fechaHora;
}

class Remision {
  Remision({
    required this.id,
    required this.nitCliente,
    required this.cliente,
    required this.fichaTecnica,
    required this.fechaRecibo,
    required this.fechaEntrega,
    required this.costoPrenda,
    required this.estado,
    required this.detalles,
    List<InsumoEnviado>? insumos,
    List<CambioEstado>? seguimiento,
    this.observaciones,
  })  : insumos = insumos ?? [],
        seguimiento = seguimiento ?? [];

  final String id;
  String nitCliente;
  String cliente;
  Soporte fichaTecnica;
  String fechaRecibo; // fecha de creación
  String fechaEntrega; // fecha de entrega esperada
  double costoPrenda;
  String estado;
  List<LineaRemision> detalles;
  List<InsumoEnviado> insumos;
  final List<CambioEstado> seguimiento;

  /// Motivo del rechazo.
  String? observaciones;

  int get totalPrendas => detalles.fold<int>(0, (s, d) => s + d.cantidad);
  double get costoTotal => totalPrendas * costoPrenda;
  bool get insumosEnviados => insumos.isNotEmpty;

  DateTime get fechaCreacion => DateTime.parse(fechaRecibo);
}

// ============================================================
// PRODUCCIÓN
// ============================================================

/// Por asignar (recién enviada desde la remisión) → En producción → Finalizada
class EstadoProduccion {
  EstadoProduccion._();
  static const porAsignar = 'Por asignar';
  static const enProduccion = 'En producción';
  static const finalizada = 'Finalizada';
  static const todos = [porAsignar, enProduccion, finalizada];
}

/// Proceso que lleva la prenda según la ficha técnica (ej. "Bordado — logo en el pecho").
class PasoProduccion {
  PasoProduccion({
    required this.id,
    required this.proceso,
    this.descripcion,
    this.veces = 1,
    this.maquinas = const [],
  });

  final String id;
  final String proceso;
  String? descripcion;

  /// Veces que se hace a cada prenda (1–20). Tope por talla = prendas × veces.
  int veces;

  /// Tipos de máquina que sirven para el proceso (vacío = cualquiera).
  final List<String> maquinas;

  String get nombre => descripcion == null || descripcion!.trim().isEmpty
      ? proceso
      : '$proceso — ${descripcion!.trim()}';
}

/// Reproceso de piezas defectuosas dentro de la misma producción.
class Reproceso {
  Reproceso({
    required this.id,
    required this.numero,
    required this.cantidades,
    required this.pasos,
    required this.creadoPor,
    required this.fecha,
    this.observacion,
    this.cancelado = false,
  });

  final String id;
  final int numero;

  /// Piezas a reprocesar por talla (id de la línea → cantidad).
  final Map<String, int> cantidades;
  final List<PasoProduccion> pasos;
  final String creadoPor;
  final DateTime fecha;
  final String? observacion;
  bool cancelado;

  int get totalPiezas => cantidades.values.fold<int>(0, (s, v) => s + v);
}

/// Situación de un reproceso (igual que la web).
class SituacionReproceso {
  SituacionReproceso._();
  static const porAsignar = 'Por asignar';
  static const enCurso = 'En curso';
  static const terminado = 'Terminado';
  static const cancelado = 'Cancelado';
}

/// Tarea asignada a un empleado en una máquina.
class Asignacion {
  Asignacion({
    required this.id,
    required this.idProduccion,
    required this.idRemision,
    required this.paso,
    required this.linea,
    required this.empleado,
    required this.maquina,
    required this.pieza,
    required this.cantidadAsignada,
    required this.fechaAsignada,
    this.cantidadRealizada = 0,
    this.cantidadDefectuosa = 0,
    this.reproceso,
    this.insumoId,
    this.insumoNombre,
    this.insumoDelCliente = false,
    this.cantidadInsumo = 0,
  });

  final String id; // id_detalle_de_produccion
  final String idProduccion;
  final String idRemision;
  PasoProduccion paso;
  LineaRemision linea;
  Empleado empleado;
  Maquina maquina;
  String pieza; // tipo de pieza
  int cantidadAsignada;
  final String fechaAsignada;
  int cantidadRealizada; // terminadas (buenas)
  int cantidadDefectuosa;

  /// Tarea de un reproceso (null = producción normal).
  final Reproceso? reproceso;

  /// Insumo opcional: del taller (descuenta stock) o enviado por el cliente.
  String? insumoId;
  String? insumoNombre;
  bool insumoDelCliente;
  int cantidadInsumo;

  /// Asignada − terminadas − defectuosas
  int get cantidadPendiente => cantidadAsignada - cantidadRealizada - cantidadDefectuosa;
  int get cantidadReportada => cantidadRealizada + cantidadDefectuosa;

  double get porcentaje =>
      cantidadAsignada == 0 ? 0 : cantidadReportada / cantidadAsignada * 100;
}

class Produccion {
  Produccion({
    required this.id,
    required this.remision,
    required this.estado,
    required this.fechaInicio,
    List<PasoProduccion>? pasos,
    List<Asignacion>? asignaciones,
    List<CambioEstado>? seguimiento,
    List<Reproceso>? reprocesos,
  })  : pasos = pasos ?? [],
        asignaciones = asignaciones ?? [],
        seguimiento = seguimiento ?? [],
        reprocesos = reprocesos ?? [];

  final String id; // id_produccion
  final Remision remision;
  String estado;
  final String fechaInicio;
  final List<PasoProduccion> pasos;
  final List<Asignacion> asignaciones;
  final List<CambioEstado> seguimiento;
  final List<Reproceso> reprocesos;

  String get idRemision => remision.id;
  String get cliente => remision.cliente;
  String get fechaEntrega => remision.fechaEntrega;
  Soporte get fichaTecnica => remision.fichaTecnica;
  List<LineaRemision> get lineas => remision.detalles;

  int get totalPrendas => remision.totalPrendas;
  int get totalAsignado => asignaciones.fold<int>(0, (s, a) => s + a.cantidadAsignada);
  int get totalRealizado => asignaciones.fold<int>(0, (s, a) => s + a.cantidadRealizada);
  int get totalDefectuoso => asignaciones.fold<int>(0, (s, a) => s + a.cantidadDefectuosa);
  int get totalPendiente => asignaciones.fold<int>(0, (s, a) => s + a.cantidadPendiente);

  Iterable<Asignacion> _de(PasoProduccion p, LineaRemision l) =>
      asignaciones.where((a) => a.paso.id == p.id && a.linea.id == l.id);

  int asignadoEn(PasoProduccion p, LineaRemision l, {String? excepto}) => _de(p, l)
      .where((a) => a.id != excepto)
      .fold<int>(0, (s, a) => s + a.cantidadAsignada);

  int realizadoEn(PasoProduccion p, LineaRemision l) =>
      _de(p, l).fold<int>(0, (s, a) => s + a.cantidadRealizada);

  /// Cuánto se puede asignar en total de un paso para una talla (prendas × veces).
  int topePaso(PasoProduccion p, LineaRemision l, {Reproceso? reproceso}) =>
      (reproceso == null ? l.cantidad : (reproceso.cantidades[l.id] ?? 0)) * p.veces;

  /// Prendas de una talla que pasaron por todos sus procesos (incluye las recuperadas).
  int terminadasDe(LineaRemision l) {
    if (pasos.isEmpty) return 0;
    var minimo = l.cantidad;
    for (final p in pasos) {
      final hechas = realizadoEn(p, l) ~/ p.veces;
      if (hechas < minimo) minimo = hechas;
    }
    final total = minimo + recuperadasDe(l);
    return total > l.cantidad ? l.cantidad : total;
  }

  /// Prendas de la talla que salieron bien de un reproceso.
  int recuperadasDe(LineaRemision l) {
    var total = 0;
    for (final r in reprocesos.where((r) => !r.cancelado)) {
      final piezas = r.cantidades[l.id] ?? 0;
      if (piezas == 0 || r.pasos.isEmpty) continue;
      var minimo = piezas;
      for (final p in r.pasos) {
        final hechas = realizadoEn(p, l) ~/ p.veces;
        if (hechas < minimo) minimo = hechas;
      }
      total += minimo;
    }
    return total;
  }

  int defectuosasDe(LineaRemision l) => asignaciones
      .where((a) => a.linea.id == l.id)
      .fold<int>(0, (s, a) => s + a.cantidadDefectuosa);

  /// Defectuosas de la talla que todavía no se han mandado a un reproceso.
  int defectuosasDisponibles(LineaRemision l) {
    final enReproceso = reprocesos
        .where((r) => !r.cancelado)
        .fold<int>(0, (s, r) => s + (r.cantidades[l.id] ?? 0));
    final d = defectuosasDe(l) - enReproceso;
    return d < 0 ? 0 : d;
  }

  int get defectuosasDisponiblesTotal =>
      lineas.fold<int>(0, (s, l) => s + defectuosasDisponibles(l));

  int get prendasTerminadas => lineas.fold<int>(0, (s, l) => s + terminadasDe(l));

  /// Unidades que hay que hacer: por cada talla y paso, prendas × veces (más los reprocesos).
  int get totalRequerido {
    var total = 0;
    for (final l in lineas) {
      for (final p in pasos) {
        total += topePaso(p, l);
      }
    }
    for (final r in reprocesos.where((r) => !r.cancelado)) {
      for (final l in lineas) {
        for (final p in r.pasos) {
          total += topePaso(p, l, reproceso: r);
        }
      }
    }
    return total;
  }

  double get porcentajeAvance => totalRequerido == 0
      ? 0
      : (totalRealizado / totalRequerido * 100).clamp(0, 100).toDouble();

  /// Tallas y pasos que todavía no tienen todas sus unidades asignadas.
  List<String> get faltantes {
    final r = <String>[];
    for (final p in pasos) {
      for (final l in lineas) {
        final falta = topePaso(p, l) - asignadoEn(p, l);
        if (falta > 0) r.add('${p.nombre} · ${l.prenda} ${l.talla}: faltan $falta');
      }
    }
    for (final rep in reprocesos.where((x) => !x.cancelado)) {
      for (final p in rep.pasos) {
        for (final l in lineas) {
          final falta = topePaso(p, l, reproceso: rep) - asignadoEn(p, l);
          if (falta > 0) {
            r.add('Reproceso #${rep.numero} · ${p.nombre} · ${l.talla}: faltan $falta');
          }
        }
      }
    }
    return r;
  }

  String situacionDe(Reproceso r) {
    if (r.cancelado) return SituacionReproceso.cancelado;
    final tareas = asignaciones.where((a) => a.reproceso?.id == r.id).toList();
    if (tareas.isEmpty) return SituacionReproceso.porAsignar;
    var completo = tareas.every((a) => a.cantidadPendiente == 0);
    for (final p in r.pasos) {
      for (final l in lineas) {
        if (asignadoEn(p, l) < topePaso(p, l, reproceso: r)) completo = false;
      }
    }
    return completo ? SituacionReproceso.terminado : SituacionReproceso.enCurso;
  }

  Reproceso? get reprocesoAbierto {
    for (final r in reprocesos) {
      final s = situacionDe(r);
      if (s == SituacionReproceso.porAsignar || s == SituacionReproceso.enCurso) return r;
    }
    return null;
  }

  bool get reprocesoActivo => reprocesoAbierto != null;
}

// ============================================================
// REGISTRO DIARIO
// ============================================================

/// Lo que reporta un operario en su jornada para una tarea.
class RegistroDiario {
  RegistroDiario({
    required this.id,
    required this.fecha,
    required this.asignacion,
    required this.cantidad,
    this.cantidadDefectuosa = 0,
    this.motivoDefecto,
    this.reportadoPor,
  });

  final String id;
  final DateTime fecha;
  final Asignacion asignacion;
  int cantidad; // terminadas (buenas)
  int cantidadDefectuosa;
  String? motivoDefecto;

  /// Quién lo registró (el operario o el administrador).
  final String? reportadoPor;

  String get empleado => asignacion.empleado.nombre;
  String get idProduccion => asignacion.idProduccion;
  String get idRemision => asignacion.idRemision;
  String get prenda => asignacion.linea.prenda;
  String get talla => asignacion.linea.talla;
  String get paso => asignacion.paso.nombre;
  String get maquina => asignacion.maquina.nombre;
  String get pieza => asignacion.pieza;
}

// ============================================================
// REMISIÓN DE ENTREGA
// ============================================================

class EstadoEntrega {
  EstadoEntrega._();
  static const pendiente = 'Pendiente de pago';
  static const pagada = 'Pagada';
}

class Entrega {
  Entrega({
    required this.id,
    required this.remision,
    required this.fechaFinalizacion,
    this.remisionFirmada,
    this.comprobantePago,
    this.estado = EstadoEntrega.pendiente,
    this.fechaPago,
  });

  final String id; // id_entrega
  final Remision remision;
  final String fechaFinalizacion;
  Soporte? remisionFirmada;
  Soporte? comprobantePago;
  String estado;
  DateTime? fechaPago;

  String get idRemision => remision.id;
  String get nitCliente => remision.nitCliente;
  String get cliente => remision.cliente;

  /// Siempre el total de prendas de la remisión.
  int get cantidadEntregada => remision.totalPrendas;

  /// Prendas × costo por prenda (lo pone el sistema).
  double get precioTotal => remision.costoTotal;

  bool get pagada => estado == EstadoEntrega.pagada;
}

/// Pieza defectuosa reportada en la producción de una remisión (solo consulta).
class PiezaDefectuosa {
  PiezaDefectuosa({
    required this.fecha,
    required this.empleado,
    required this.prenda,
    required this.talla,
    required this.paso,
    required this.cantidad,
    this.motivo,
  });

  final DateTime fecha;
  final String empleado;
  final String prenda;
  final String talla;
  final String paso;
  final int cantidad;
  final String? motivo;
}

// ============================================================
// COMPRAS (solo para las gráficas del Dashboard; el módulo es de otro compañero)
// ============================================================

class CompraResumen {
  CompraResumen({required this.id, required this.proveedor, required this.fecha, required this.total, required this.estado});
  final String id;
  final String proveedor;
  final DateTime fecha;
  final double total;
  final String estado;
}

// ============================================================
// NOTIFICACIONES
// ============================================================

class Notificacion {
  Notificacion({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.detalle,
    required this.fecha,
    required this.modulo,
    required this.nivel,
  });

  final String id;
  final String tipo; // remision | produccion | registro | entrega | stock
  final String titulo;
  final String detalle;
  final DateTime fecha;

  /// Módulo que se abre al tocarla.
  final String modulo;
  final String nivel; // info | success | warning | danger
}
