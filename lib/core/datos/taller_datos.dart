import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../sesion/sesion.dart';
import '../tema/eslabon_tema.dart';
import 'taller_modelos.dart';

/// Datos de Remisiones, Producción, Registro diario, Remisiones de entrega y Dashboard.
///
/// Hoy son datos de ejemplo en memoria, con las MISMAS reglas que valida el backend de la web.
/// Para conectar la API, cada método se cambia por su llamada (están anotadas en cada sección).
///
/// Es un ChangeNotifier: todas las pantallas se actualizan juntas
/// (aprobar una remisión crea su producción, reportar avance mueve el dashboard, etc.).
class TallerDatos extends ChangeNotifier {
  TallerDatos._() {
    _cargarEjemplos();
  }

  static final TallerDatos instancia = TallerDatos._();

  // ---------- Catálogos ----------
  final List<Cliente> clientes = [];
  final List<Empleado> empleados = [];
  final List<Maquina> maquinas = [];
  final List<InsumoTaller> insumosTaller = [];

  static const List<ProcesoCatalogo> procesosCatalogo = [
    ProcesoCatalogo('Unión de piezas', ['Plana', 'Fileteadora']),
    ProcesoCatalogo('Pegado de cuello', ['Plana', 'Collarín']),
    ProcesoCatalogo('Pegado de mangas', ['Plana', 'Fileteadora']),
    ProcesoCatalogo('Pegado de cremallera', ['Plana']),
    ProcesoCatalogo('Pretina y bolsillos', ['Plana']),
    ProcesoCatalogo('Dobladillo', ['Plana', 'Recubridora']),
    ProcesoCatalogo('Ojal y botón', ['Ojaladora', 'Botonadora']),
    ProcesoCatalogo('Bordado', ['Bordadora']),
    ProcesoCatalogo('Estampado', ['Estampadora']),
    ProcesoCatalogo('Pegado de tiras', ['Plana', 'Recubridora']),
  ];

  static const List<String> tiposPieza = [
    'Delantero', 'Espalda', 'Manga', 'Cuello', 'Puño', 'Pretina', 'Bolsillo', 'Tiras',
  ];

  static const List<String> tallas = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'Única'];

  /// Unidades de los insumos enviados (insumosEnviados.ts de la web).
  static const List<String> unidadesInsumo = [
    'Unidad', 'Metros', 'Yardas', 'Rollo', 'Carrete', 'Paquete', 'Kilogramo',
  ];
  static const List<String> unidadesConEspecificacion = ['Unidad', 'Paquete', 'Carrete'];
  static const List<String> insumosEstandar = [
    'Hilo', 'Hilo poliéster', 'Hilo algodón', 'Hilaza', 'Botones', 'Broches', 'Cremallera',
    'Tela', 'Tela antifluido', 'Tela drill', 'Tela lino', 'Tela jersey', 'Entretela',
    'Elástico', 'Cordón', 'Reata', 'Velcro', 'Sesgo', 'Encaje', 'Etiquetas', 'Marquillas',
    'Remaches', 'Ojaletes', 'Hebillas', 'Apliques', 'Bolsas de empaque',
  ];
  static const int maxInsumosPorRemision = 20;
  static const int maxCantidadInsumo = 10000;
  static const String separadorInsumo = ' · ';

  // ---------- Datos ----------
  final List<Remision> remisiones = [];
  final List<Produccion> producciones = [];
  final List<RegistroDiario> registros = [];
  final List<Entrega> entregas = [];
  final List<CompraResumen> compras = [];

  /// Asistencia de los últimos días: empleado → (día, estado, horas).
  final Map<String, List<(DateTime, String, double)>> asistencia = {};

  final Set<String> _notificacionesLeidas = {};

  int _sigRemision = 0, _sigProduccion = 0, _sigEntrega = 0, _sigRegistro = 0;
  int _sigTarea = 0, _sigPaso = 0, _sigLinea = 0, _sigInsumo = 0, _sigReproceso = 0;

  String get _responsable => Sesion.nombre.isEmpty ? 'Administrador' : Sesion.nombre;

  static String _id(String prefijo, int n, [int digitos = 3]) =>
      '$prefijo-${n.toString().padLeft(digitos, '0')}';

  // ============================================================
  // REMISIONES  (API: /api/remisiones)
  // ============================================================

  Remision? remision(String id) {
    for (final r in remisiones) {
      if (r.id == id) return r;
    }
    return null;
  }

  Produccion? produccionDeRemision(String idRemision) {
    for (final p in producciones) {
      if (p.idRemision == idRemision) return p;
    }
    return null;
  }

  Entrega? entregaDeRemision(String idRemision) {
    for (final e in entregas) {
      if (e.idRemision == idRemision) return e;
    }
    return null;
  }

  List<CambioEstado> seguimientoRemision(String idRemision) =>
      remision(idRemision)?.seguimiento ?? [];

  /// POST /api/remisiones. Queda "Pendiente".
  Remision crearRemision({
    required Cliente cliente,
    required Soporte ficha,
    required String fechaRecibo,
    required String fechaEntrega,
    required double costoPrenda,
    required List<(String, String, int)> detalles, // (prenda, talla, cantidad)
    required List<(String, int, String)> insumos, // (nombre, cantidad, unidad)
  }) {
    _sigRemision++;
    final r = Remision(
      id: _id('REM', _sigRemision, 4),
      nitCliente: cliente.nit,
      cliente: cliente.nombre,
      fichaTecnica: ficha,
      fechaRecibo: fechaRecibo,
      fechaEntrega: fechaEntrega,
      costoPrenda: costoPrenda,
      estado: EstadoRemision.pendiente,
      detalles: _lineas(detalles),
      insumos: _insumos(insumos),
      seguimiento: [
        CambioEstado(
            anterior: null,
            nuevo: EstadoRemision.pendiente,
            responsable: _responsable,
            fechaHora: DateTime.now()),
      ],
    );
    remisiones.insert(0, r);
    notifyListeners();
    return r;
  }

  /// PUT /api/remisiones/{id}. Solo mientras está "Pendiente".
  void actualizarRemision(
    Remision r, {
    required Cliente cliente,
    required Soporte ficha,
    required String fechaRecibo,
    required String fechaEntrega,
    required double costoPrenda,
    required List<(String, String, int)> detalles,
    required List<(String, int, String)> insumos,
  }) {
    if (r.estado != EstadoRemision.pendiente) {
      throw ErrorTaller('Solo se edita una remisión "Pendiente".');
    }
    r
      ..nitCliente = cliente.nit
      ..cliente = cliente.nombre
      ..fichaTecnica = ficha
      ..fechaRecibo = fechaRecibo
      ..fechaEntrega = fechaEntrega
      ..costoPrenda = costoPrenda
      ..detalles = _lineas(detalles)
      ..insumos = _insumos(insumos);
    notifyListeners();
  }

  List<LineaRemision> _lineas(List<(String, String, int)> d) => [
        for (final x in d)
          LineaRemision(id: _id('DR', ++_sigLinea), prenda: x.$1, talla: x.$2, cantidad: x.$3),
      ];

  List<InsumoEnviado> _insumos(List<(String, int, String)> d) => [
        for (final x in d)
          InsumoEnviado(id: _id('IE', ++_sigInsumo), nombre: x.$1, cantidad: x.$2, unidad: x.$3),
      ];

  /// PATCH /aprobar. La remisión pasa a "Aprobada" y la base de datos crea la producción
  /// "Por asignar" con sus tallas; la remisión queda "En producción".
  Produccion aprobarRemision(Remision r) {
    if (r.estado != EstadoRemision.pendiente) {
      throw ErrorTaller('La remisión ya no está "Pendiente".');
    }
    if (r.detalles.isEmpty) throw ErrorTaller('No se aprueba una remisión sin prendas.');
    _cambiarRemision(r, EstadoRemision.aprobada);
    _sigProduccion++;
    final p = Produccion(
      id: _id('PRD', _sigProduccion),
      remision: r,
      estado: EstadoProduccion.porAsignar,
      fechaInicio: isoFecha(DateTime.now()),
      seguimiento: [
        CambioEstado(
            anterior: null,
            nuevo: EstadoProduccion.porAsignar,
            responsable: _responsable,
            fechaHora: DateTime.now()),
      ],
    );
    producciones.insert(0, p);
    _cambiarRemision(r, EstadoRemision.enProduccion, sistema: true);
    notifyListeners();
    return p;
  }

  /// PATCH /rechazar. Solo "Pendiente" o "Aprobada"; el motivo lo ve el cliente.
  void rechazarRemision(Remision r, String motivo) {
    if (r.estado != EstadoRemision.pendiente && r.estado != EstadoRemision.aprobada) {
      throw ErrorTaller('Solo se rechaza una remisión "Pendiente" o "Aprobada".');
    }
    if (motivo.trim().length < 3) throw ErrorTaller('Escribe el motivo del rechazo.');
    r.observaciones = motivo.trim();
    _cambiarRemision(r, EstadoRemision.rechazada);
    notifyListeners();
  }

  /// DELETE. Solo "Pendiente" o "Rechazada": se borran sus prendas, insumos e historial.
  void eliminarRemision(Remision r) {
    if (r.estado != EstadoRemision.pendiente && r.estado != EstadoRemision.rechazada) {
      throw ErrorTaller('Solo se elimina una remisión "Pendiente" o "Rechazada".');
    }
    remisiones.remove(r);
    notifyListeners();
  }

  /// POST /api/entregas. Solo remisiones "Terminadas"; precio y fecha los pone el sistema.
  /// La remisión pasa a "Entregada".
  Entrega enviarAEntrega(Remision r) {
    if (r.estado != EstadoRemision.terminada) {
      throw ErrorTaller('Solo se envían remisiones "Terminadas".');
    }
    if (entregaDeRemision(r.id) != null) {
      throw ErrorTaller('La remisión ya fue enviada a remisión de entrega.');
    }
    _sigEntrega++;
    final e = Entrega(
        id: _id('ENT', _sigEntrega), remision: r, fechaFinalizacion: isoFecha(DateTime.now()));
    entregas.insert(0, e);
    _cambiarRemision(r, EstadoRemision.entregada);
    notifyListeners();
    return e;
  }

  void _cambiarRemision(Remision r, String nuevo, {bool sistema = false}) {
    r.seguimiento.add(CambioEstado(
      anterior: r.estado,
      nuevo: nuevo,
      responsable: sistema ? 'Sistema' : _responsable,
      tipoResponsable: sistema ? 'Sistema' : 'Administrador',
      fechaHora: DateTime.now(),
    ));
    r.estado = nuevo;
  }

  /// Remisiones Terminadas que todavía no se han enviado a remisión de entrega.
  List<Remision> get remisionesPorEntregar =>
      remisiones.where((r) => r.estado == EstadoRemision.terminada).toList();

  /// Sugerencias de insumos: inventario del taller + lista estándar, sin repetidos.
  List<String> get sugerenciasInsumos {
    final vistos = <String>{};
    return [
      for (final n in [...insumosTaller.map((i) => i.nombre), ...insumosEstandar])
        if (vistos.add(n.trim().toLowerCase())) n,
    ];
  }

  // ============================================================
  // PRODUCCIÓN  (API: /api/producciones, /api/asignaciones)
  // ============================================================

  Produccion? produccion(String id) {
    for (final p in producciones) {
      if (p.id == id) return p;
    }
    return null;
  }

  ProcesoCatalogo? procesoCatalogo(String nombre) {
    for (final p in procesosCatalogo) {
      if (p.nombre == nombre) return p;
    }
    return null;
  }

  /// PUT /producciones/{id}/pasos. `pasos`: (paso existente o null, proceso, descripción, veces).
  void guardarPasos(Produccion p, List<(PasoProduccion?, String, String, int)> pasos) {
    if (p.estado == EstadoProduccion.finalizada) {
      throw ErrorTaller('La producción está finalizada.');
    }
    if (pasos.isEmpty) throw ErrorTaller('Agrega al menos un proceso.');
    if (pasos.any((x) => x.$4 < 1 || x.$4 > 20)) {
      throw ErrorTaller('Las veces de cada proceso deben ser un número entero de 1 a 20.');
    }
    final claves = pasos.map((x) => '${x.$2}|${x.$3.trim().toLowerCase()}').toList();
    if (claves.toSet().length != claves.length) {
      throw ErrorTaller(
          'Si repites un proceso, ponle una descripción distinta a cada uno (ej. Bordado — logo en el pecho).');
    }
    // No se quita un proceso que ya tiene tareas
    for (final viejo in p.pasos) {
      final sigue = pasos.any((x) => identical(x.$1, viejo));
      if (!sigue && p.asignaciones.any((a) => a.paso.id == viejo.id)) {
        throw ErrorTaller('«${viejo.nombre}» ya tiene tareas asignadas: no se puede quitar.');
      }
    }
    // No se bajan las veces por debajo de lo ya asignado
    for (final x in pasos) {
      final viejo = x.$1;
      if (viejo == null) continue;
      for (final l in p.lineas) {
        final asignado = p.asignadoEn(viejo, l);
        if (asignado > l.cantidad * x.$4) {
          throw ErrorTaller(
              '«${viejo.nombre}» talla ${l.talla} ya tiene $asignado asignadas: las veces no pueden bajar a ${x.$4}.');
        }
      }
    }
    final nuevos = <PasoProduccion>[];
    for (final x in pasos) {
      if (x.$1 != null) {
        x.$1!
          ..descripcion = x.$3.trim().isEmpty ? null : x.$3.trim()
          ..veces = x.$4;
        nuevos.add(x.$1!);
      } else {
        nuevos.add(PasoProduccion(
          id: _id('PS', ++_sigPaso),
          proceso: x.$2,
          descripcion: x.$3.trim().isEmpty ? null : x.$3.trim(),
          veces: x.$4,
          maquinas: procesoCatalogo(x.$2)?.tiposMaquina ?? const [],
        ));
      }
    }
    p.pasos
      ..clear()
      ..addAll(nuevos);
    notifyListeners();
  }

  /// Tarea pendiente que tiene un empleado (en una producción sin finalizar).
  Asignacion? tareaPendienteDe(Empleado e, {String? excepto}) {
    for (final p in producciones) {
      if (p.estado == EstadoProduccion.finalizada) continue;
      for (final a in p.asignaciones) {
        if (a.id != excepto && a.empleado.id == e.id && a.cantidadPendiente > 0) return a;
      }
    }
    return null;
  }

  Asignacion? tareaPendienteEnMaquina(Maquina m, {String? excepto}) {
    for (final p in producciones) {
      if (p.estado == EstadoProduccion.finalizada) continue;
      for (final a in p.asignaciones) {
        if (a.id != excepto && a.maquina.id == m.id && a.cantidadPendiente > 0) return a;
      }
    }
    return null;
  }

  /// Por qué no se le puede asignar a este empleado (null = disponible).
  String? motivoEmpleadoNoDisponible(Empleado e, {String? excepto}) {
    if (!e.enTaller) {
      return e.asistencia == EstadoAsistencia.presente
          ? '${e.nombre} no está en el taller ahora (salió y no ha vuelto).'
          : '${e.nombre} no tiene entrada registrada hoy (${e.asistencia}).';
    }
    final t = tareaPendienteDe(e, excepto: excepto);
    if (t != null) {
      return '${e.nombre} está ocupado: tiene ${t.cantidadPendiente} und pendientes en la tarea ${t.id}.';
    }
    return null;
  }

  String? motivoMaquinaNoDisponible(Maquina m, PasoProduccion? paso, {String? excepto}) {
    if (!m.activa) return '${m.nombre} está en mantenimiento.';
    if (paso != null && paso.maquinas.isNotEmpty && !paso.maquinas.contains(m.tipo)) {
      return '${m.nombre} (${m.tipo}) no sirve para ${paso.proceso}.';
    }
    final t = tareaPendienteEnMaquina(m, excepto: excepto);
    if (t != null) return '${m.nombre} está ocupada con la tarea ${t.id} (${t.empleado.nombre}).';
    return null;
  }

  /// Valida una tarea nueva o editada (las mismas reglas de la web).
  String? validarTarea(Produccion p, BorradorTarea t, {Asignacion? editando}) {
    if (p.estado == EstadoProduccion.finalizada) return 'La producción está finalizada.';
    if (t.linea == null) return 'Selecciona la talla.';
    if (t.paso == null) return 'Selecciona el proceso.';
    if (t.pieza == null) return 'Selecciona la pieza.';
    if (t.empleado == null) return 'Selecciona el empleado.';
    if (t.maquina == null) return 'Selecciona la máquina.';
    if (editando == null || t.empleado!.id != editando.empleado.id) {
      final m = motivoEmpleadoNoDisponible(t.empleado!, excepto: editando?.id);
      if (m != null) return m;
    }
    if (editando == null || t.maquina!.id != editando.maquina.id) {
      final m = motivoMaquinaNoDisponible(t.maquina!, t.paso, excepto: editando?.id);
      if (m != null) return m;
    }
    final cant = t.cantidad;
    if (cant <= 0) return 'La cantidad asignada debe ser un número entero mayor a 0.';
    final usado = p.asignadoEn(t.paso!, t.linea!, excepto: editando?.id);
    final tope = p.topePaso(t.paso!, t.linea!, reproceso: t.reproceso);
    final cambiaCupo = editando == null ||
        cant > editando.cantidadAsignada ||
        t.paso!.id != editando.paso.id ||
        t.linea!.id != editando.linea.id;
    if (cambiaCupo && usado >= tope) {
      return '${t.paso!.nombre} ya está asignado completo para la talla ${t.linea!.talla} ($usado de $tope und).';
    }
    if (cambiaCupo && usado + cant > tope) {
      final base = t.reproceso == null ? t.linea!.cantidad : (t.reproceso!.cantidades[t.linea!.id] ?? 0);
      return '${t.paso!.nombre} en la talla ${t.linea!.talla}: $base prendas × ${t.paso!.veces} = $tope und; ya hay $usado asignadas (quedan ${tope - usado}).';
    }
    if (editando != null) {
      final rep = editando.cantidadReportada;
      if (cant < rep) {
        return 'El empleado ya reportó $rep unidades (terminadas + defectuosas); no puedes asignarle menos.';
      }
      if (rep > 0 &&
          (t.empleado!.id != editando.empleado.id ||
              t.linea!.id != editando.linea.id ||
              t.paso!.id != editando.paso.id ||
              t.pieza != editando.pieza)) {
        return 'La tarea ya tiene reportes: solo puedes cambiar la cantidad, la máquina o el insumo. '
            'Para pasar lo que falta a otra persona, bájale la cantidad y crea una tarea nueva.';
      }
    }
    if (t.insumoId != null) {
      if (t.cantidadInsumo <= 0) return 'La cantidad de insumo debe ser un número entero mayor a 0.';
      final original = editando != null && editando.insumoId == t.insumoId ? editando.cantidadInsumo : 0;
      final disponible = disponibleInsumo(p, t.insumoId!, t.insumoDelCliente);
      if (t.cantidadInsumo > disponible + original) {
        return 'Solo hay ${disponible + original} disponibles de ese insumo.';
      }
    }
    return null;
  }

  int disponibleInsumo(Produccion p, String id, bool delCliente) {
    if (delCliente) {
      for (final i in p.remision.insumos) {
        if (i.id == id) return i.disponible;
      }
      return 0;
    }
    for (final i in insumosTaller) {
      if (i.id == id) return i.stock;
    }
    return 0;
  }

  String _nombreInsumo(Produccion p, String id, bool delCliente) {
    if (delCliente) {
      for (final i in p.remision.insumos) {
        if (i.id == id) return i.nombre;
      }
    } else {
      for (final i in insumosTaller) {
        if (i.id == id) return i.nombre;
      }
    }
    return id;
  }

  void _moverInsumo(Produccion p, String? id, bool delCliente, int cantidad) {
    if (id == null || cantidad == 0) return;
    if (delCliente) {
      for (final i in p.remision.insumos) {
        if (i.id == id) i.usada += cantidad;
      }
    } else {
      for (final i in insumosTaller) {
        if (i.id == id) i.stock -= cantidad;
      }
    }
  }

  /// POST /producciones/{id}/asignaciones
  Asignacion asignarTarea(Produccion p, BorradorTarea t) {
    final e = validarTarea(p, t);
    if (e != null) throw ErrorTaller(e);
    final a = Asignacion(
      id: _id('DP', ++_sigTarea),
      idProduccion: p.id,
      idRemision: p.idRemision,
      paso: t.paso!,
      linea: t.linea!,
      empleado: t.empleado!,
      maquina: t.maquina!,
      pieza: t.pieza!,
      cantidadAsignada: t.cantidad,
      fechaAsignada: isoFecha(DateTime.now()),
      reproceso: t.reproceso,
      insumoId: t.insumoId,
      insumoNombre: t.insumoId == null ? null : _nombreInsumo(p, t.insumoId!, t.insumoDelCliente),
      insumoDelCliente: t.insumoDelCliente,
      cantidadInsumo: t.insumoId == null ? 0 : t.cantidadInsumo,
    );
    _moverInsumo(p, a.insumoId, a.insumoDelCliente, a.cantidadInsumo);
    p.asignaciones.add(a);
    notifyListeners();
    return a;
  }

  /// PUT /asignaciones/{id}
  void editarTarea(Produccion p, Asignacion a, BorradorTarea t) {
    final e = validarTarea(p, t, editando: a);
    if (e != null) throw ErrorTaller(e);
    _moverInsumo(p, a.insumoId, a.insumoDelCliente, -a.cantidadInsumo); // devuelve el anterior
    a
      ..paso = t.paso!
      ..linea = t.linea!
      ..empleado = t.empleado!
      ..maquina = t.maquina!
      ..pieza = t.pieza!
      ..cantidadAsignada = t.cantidad
      ..insumoId = t.insumoId
      ..insumoNombre = t.insumoId == null ? null : _nombreInsumo(p, t.insumoId!, t.insumoDelCliente)
      ..insumoDelCliente = t.insumoDelCliente
      ..cantidadInsumo = t.insumoId == null ? 0 : t.cantidadInsumo;
    _moverInsumo(p, a.insumoId, a.insumoDelCliente, a.cantidadInsumo);
    notifyListeners();
  }

  /// DELETE /asignaciones/{id}. El insumo vuelve al inventario y la máquina queda libre.
  void eliminarTarea(Produccion p, Asignacion a) {
    if (p.estado == EstadoProduccion.finalizada) throw ErrorTaller('La producción está finalizada.');
    if (a.cantidadReportada > 0) {
      throw ErrorTaller('La tarea ya tiene reportes: bájale la cantidad en vez de eliminarla.');
    }
    _moverInsumo(p, a.insumoId, a.insumoDelCliente, -a.cantidadInsumo);
    p.asignaciones.remove(a);
    notifyListeners();
  }

  String? motivoNoIniciar(Produccion p) {
    if (p.estado != EstadoProduccion.porAsignar) return 'Solo se inicia una producción "Por asignar".';
    if (p.pasos.isEmpty) return 'Define los procesos de la ficha técnica y asigna al menos una tarea.';
    if (p.asignaciones.isEmpty) return 'Asigna al menos una tarea antes de iniciar la producción.';
    return null;
  }

  List<String> motivosNoFinalizar(Produccion p) {
    final r = <String>[];
    if (p.estado != EstadoProduccion.enProduccion) {
      r.add('Solo se finaliza una producción "En producción".');
      return r;
    }
    if (p.faltantes.isNotEmpty) {
      r.add('Faltan unidades por asignar en ${p.faltantes.length} talla(s) y proceso(s).');
    }
    if (p.totalPendiente > 0) r.add('Hay ${p.totalPendiente} unidad(es) asignadas sin reportar.');
    if (p.reprocesoActivo) r.add('Tiene un reproceso abierto.');
    return r;
  }

  /// PATCH /iniciar
  void iniciar(Produccion p) {
    final m = motivoNoIniciar(p);
    if (m != null) throw ErrorTaller(m);
    _cambiarProduccion(p, EstadoProduccion.enProduccion);
    notifyListeners();
  }

  /// PATCH /finalizar. La remisión queda "Terminada".
  void finalizar(Produccion p) {
    final m = motivosNoFinalizar(p);
    if (m.isNotEmpty) throw ErrorTaller(m.join(' '));
    _cambiarProduccion(p, EstadoProduccion.finalizada);
    _cambiarRemision(p.remision, EstadoRemision.terminada, sistema: true);
    notifyListeners();
  }

  void _cambiarProduccion(Produccion p, String nuevo) {
    p.seguimiento.add(CambioEstado(
        anterior: p.estado, nuevo: nuevo, responsable: _responsable, fechaHora: DateTime.now()));
    p.estado = nuevo;
  }

  /// Por qué no se puede abrir un reproceso (null = sí se puede).
  String? motivoNoReprocesar(Produccion p) {
    if (p.estado != EstadoProduccion.enProduccion) {
      return p.estado == EstadoProduccion.finalizada
          ? 'La producción está finalizada.'
          : 'Se puede reprocesar cuando la producción esté En producción.';
    }
    if (p.reprocesoActivo) return 'Ya hay un reproceso abierto: termínalo o cancélalo primero.';
    if (p.defectuosasDisponiblesTotal == 0) return 'No hay piezas defectuosas para reprocesar.';
    return null;
  }

  /// POST /producciones/{id}/reprocesos
  Reproceso crearReproceso(
    Produccion p, {
    required Map<String, int> cantidades,
    required List<(String, String, int)> pasos, // (proceso, descripción, veces)
    String? observacion,
  }) {
    final m = motivoNoReprocesar(p);
    if (m != null) throw ErrorTaller(m);
    final tallasOk = Map.fromEntries(cantidades.entries.where((e) => e.value > 0));
    if (tallasOk.isEmpty) {
      throw ErrorTaller('Escribe cuántas piezas de cada talla se van a reprocesar.');
    }
    for (final l in p.lineas) {
      final c = tallasOk[l.id] ?? 0;
      if (c > p.defectuosasDisponibles(l)) {
        throw ErrorTaller('Talla ${l.talla}: solo hay ${p.defectuosasDisponibles(l)} defectuosas para reprocesar.');
      }
    }
    if (pasos.isEmpty) throw ErrorTaller('Agrega los procesos que lleva el reproceso.');
    final claves = pasos.map((x) => '${x.$1}|${x.$2.trim().toLowerCase()}').toList();
    if (claves.toSet().length != claves.length) {
      throw ErrorTaller('Si repites un proceso, ponle una descripción distinta a cada uno.');
    }
    if (pasos.any((x) => x.$3 < 1 || x.$3 > 20)) {
      throw ErrorTaller('Las veces de cada proceso deben ser un número entero de 1 a 20.');
    }
    final r = Reproceso(
      id: _id('RP', ++_sigReproceso),
      numero: p.reprocesos.length + 1,
      cantidades: tallasOk,
      pasos: [
        for (final x in pasos)
          PasoProduccion(
            id: _id('PS', ++_sigPaso),
            proceso: x.$1,
            descripcion: x.$2.trim().isEmpty ? null : x.$2.trim(),
            veces: x.$3,
            maquinas: procesoCatalogo(x.$1)?.tiposMaquina ?? const [],
          ),
      ],
      creadoPor: _responsable,
      fecha: DateTime.now(),
      observacion: observacion == null || observacion.trim().isEmpty ? null : observacion.trim(),
    );
    p.reprocesos.add(r);
    notifyListeners();
    return r;
  }

  /// PATCH /reprocesos/{id}/cancelar. Solo si no tiene tareas.
  void cancelarReproceso(Produccion p, Reproceso r) {
    if (p.asignaciones.any((a) => a.reproceso?.id == r.id)) {
      throw ErrorTaller('El reproceso ya tiene tareas: no se puede cancelar.');
    }
    r.cancelado = true;
    notifyListeners();
  }

  // ============================================================
  // REGISTRO DIARIO  (API: /api/registros-diarios)
  // ============================================================

  /// Tareas a las que se les puede reportar avance (producción en curso y con pendiente).
  List<Asignacion> get tareasAbiertas => [
        for (final p in producciones)
          if (p.estado == EstadoProduccion.enProduccion)
            for (final a in p.asignaciones)
              if (a.cantidadPendiente > 0) a,
      ];

  String? validarReporte(Asignacion a, int terminadas, int defectuosas, {RegistroDiario? anterior}) {
    if (terminadas < 0 || defectuosas < 0) return 'Las cantidades no pueden ser negativas.';
    if (terminadas == 0 && defectuosas == 0) {
      return 'Reporta al menos una pieza terminada o defectuosa (pueden ser 0, pero no las dos).';
    }
    final p = produccion(a.idProduccion);
    if (p == null || p.estado != EstadoProduccion.enProduccion) {
      return 'Solo se reporta en producciones "En producción".';
    }
    final disponible = a.cantidadPendiente +
        (anterior == null ? 0 : anterior.cantidad + anterior.cantidadDefectuosa);
    if (terminadas + defectuosas > disponible) {
      return 'Solo quedan $disponible unidad(es) por reportar en esta tarea.';
    }
    return null;
  }

  RegistroDiario registrarAvance(Asignacion a, int terminadas, int defectuosas, {String? motivo}) {
    final error = validarReporte(a, terminadas, defectuosas);
    if (error != null) throw ErrorTaller(error);
    a.cantidadRealizada += terminadas;
    a.cantidadDefectuosa += defectuosas;
    final r = RegistroDiario(
      id: _id('RGD', ++_sigRegistro),
      fecha: DateTime.now(),
      asignacion: a,
      cantidad: terminadas,
      cantidadDefectuosa: defectuosas,
      motivoDefecto: defectuosas > 0 ? _limpio(motivo) : null,
      reportadoPor: _responsable,
    );
    registros.insert(0, r);
    notifyListeners();
    return r;
  }

  void corregirRegistro(RegistroDiario r, int terminadas, int defectuosas, {String? motivo}) {
    final error = validarReporte(r.asignacion, terminadas, defectuosas, anterior: r);
    if (error != null) throw ErrorTaller(error);
    final a = r.asignacion;
    a.cantidadRealizada += terminadas - r.cantidad;
    a.cantidadDefectuosa += defectuosas - r.cantidadDefectuosa;
    r.cantidad = terminadas;
    r.cantidadDefectuosa = defectuosas;
    r.motivoDefecto = defectuosas > 0 ? _limpio(motivo) : null;
    notifyListeners();
  }

  bool sePuedeModificar(RegistroDiario r) =>
      produccion(r.idProduccion)?.estado == EstadoProduccion.enProduccion;

  void eliminarRegistro(RegistroDiario r) {
    if (!sePuedeModificar(r)) {
      throw ErrorTaller('La producción ya terminó: el registro no se puede eliminar.');
    }
    r.asignacion.cantidadRealizada -= r.cantidad;
    r.asignacion.cantidadDefectuosa -= r.cantidadDefectuosa;
    registros.remove(r);
    notifyListeners();
  }

  static String? _limpio(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  // ============================================================
  // REMISIONES DE ENTREGA  (API: /api/entregas)
  // ============================================================

  List<PiezaDefectuosa> defectuosasDe(String idRemision) => [
        for (final r in registros)
          if (r.idRemision == idRemision && r.cantidadDefectuosa > 0)
            PiezaDefectuosa(
              fecha: r.fecha,
              empleado: r.empleado,
              prenda: r.prenda,
              talla: r.talla,
              paso: r.paso,
              cantidad: r.cantidadDefectuosa,
              motivo: r.motivoDefecto,
            ),
      ];

  void subirRemisionFirmada(Entrega e, Uint8List bytes, String nombre) {
    if (e.pagada) throw ErrorTaller('La entrega ya está pagada: no se puede cambiar.');
    e.remisionFirmada = Soporte(nombre: nombre, fecha: DateTime.now(), bytes: bytes);
    notifyListeners();
  }

  void subirComprobante(Entrega e, Uint8List bytes, String nombre) {
    if (e.pagada) throw ErrorTaller('La entrega ya está pagada: no se puede cambiar.');
    e.comprobantePago = Soporte(nombre: nombre, fecha: DateTime.now(), bytes: bytes);
    notifyListeners();
  }

  void marcarPagada(Entrega e) {
    if (e.pagada) throw ErrorTaller('La entrega ya está pagada.');
    if (e.comprobantePago == null) throw ErrorTaller('Sube primero el comprobante de pago.');
    e.estado = EstadoEntrega.pagada;
    e.fechaPago = DateTime.now();
    notifyListeners();
  }

  // ============================================================
  // NOTIFICACIONES  (API: GET /api/notificaciones)
  // Salen del historial que ya existe: no cambian la base de datos.
  // ============================================================

  List<Notificacion> get notificaciones {
    final n = <Notificacion>[];
    final hace14 = DateTime.now().subtract(const Duration(days: 14));
    for (final r in remisiones) {
      for (var i = 0; i < r.seguimiento.length; i++) {
        final c = r.seguimiento[i];
        if (c.fechaHora.isBefore(hace14)) continue;
        final id = 'rem-${r.id}-$i';
        if (c.anterior == null) {
          n.add(Notificacion(id: id, tipo: 'remision', titulo: 'Nueva remisión',
              detalle: '${c.responsable} registró la remisión ${r.id} de ${r.cliente}.',
              fecha: c.fechaHora, modulo: 'remisiones', nivel: 'warning'));
        } else if (c.nuevo == EstadoRemision.terminada) {
          n.add(Notificacion(id: id, tipo: 'remision', titulo: 'Remisión lista para entregar',
              detalle: 'La remisión ${r.id} de ${r.cliente} está terminada.',
              fecha: c.fechaHora, modulo: 'remisiones', nivel: 'success'));
        } else if (c.nuevo == EstadoRemision.entregada) {
          n.add(Notificacion(id: id, tipo: 'entrega', titulo: 'Remisión entregada',
              detalle: '${c.responsable} creó la remisión de entrega de ${r.id} (${r.cliente}).',
              fecha: c.fechaHora, modulo: 'entregas', nivel: 'success'));
        } else if (c.nuevo == EstadoRemision.rechazada) {
          n.add(Notificacion(id: id, tipo: 'remision', titulo: 'Remisión rechazada',
              detalle: '${c.responsable} rechazó la remisión ${r.id} de ${r.cliente}.',
              fecha: c.fechaHora, modulo: 'remisiones', nivel: 'danger'));
        }
      }
    }
    for (final p in producciones) {
      for (var i = 0; i < p.seguimiento.length; i++) {
        final c = p.seguimiento[i];
        if (c.fechaHora.isBefore(hace14)) continue;
        if (c.anterior == null) {
          n.add(Notificacion(id: 'prd-${p.id}-$i', tipo: 'produccion', titulo: 'Nueva producción por asignar',
              detalle: 'Se creó la producción ${p.id} para la remisión ${p.idRemision} (${p.cliente}).',
              fecha: c.fechaHora, modulo: 'produccion', nivel: 'info'));
        } else if (c.nuevo == EstadoProduccion.finalizada) {
          n.add(Notificacion(id: 'prd-${p.id}-$i', tipo: 'produccion', titulo: 'Producción finalizada',
              detalle: 'La producción ${p.id} de la remisión ${p.idRemision} (${p.cliente}) terminó.',
              fecha: c.fechaHora, modulo: 'produccion', nivel: 'success'));
        }
      }
    }
    // Registro de desempeño (lo que pide la ficha para la app móvil)
    for (final r in registros.take(30)) {
      if (r.fecha.isBefore(hace14)) continue;
      n.add(Notificacion(
        id: 'rgd-${r.id}',
        tipo: 'registro',
        titulo: r.cantidadDefectuosa > 0 ? 'Registro con piezas defectuosas' : 'Nuevo registro de desempeño',
        detalle: '${r.empleado} reportó ${r.cantidad} terminadas'
            '${r.cantidadDefectuosa > 0 ? ' y ${r.cantidadDefectuosa} defectuosas' : ''} en ${r.paso} (${r.idProduccion}).',
        fecha: r.fecha,
        modulo: 'registro',
        nivel: r.cantidadDefectuosa > 0 ? 'danger' : 'info',
      ));
    }
    for (final i in insumosTaller.where((i) => i.stockBajo)) {
      n.add(Notificacion(id: 'stk-${i.id}-${i.stock}', tipo: 'stock', titulo: 'Insumo con stock bajo',
          detalle: '${i.nombre}: quedan ${i.stock} ${i.unidad.toLowerCase()} (mínimo ${i.stockMinimo}).',
          fecha: DateTime.now().subtract(const Duration(hours: 2)), modulo: 'insumos', nivel: 'warning'));
    }
    n.sort((a, b) => b.fecha.compareTo(a.fecha));
    return n.take(40).toList();
  }

  bool leida(Notificacion n) => _notificacionesLeidas.contains(n.id);
  int get noLeidas => notificaciones.where((n) => !leida(n)).length;

  void marcarLeidas() {
    _notificacionesLeidas.addAll(notificaciones.map((n) => n.id));
    notifyListeners();
  }

  // ============================================================
  // DATOS DE EJEMPLO
  // ============================================================

  void _cargarEjemplos() {
    final hoy = DateTime.now();
    String dia(int menos) => isoFecha(hoy.subtract(Duration(days: menos)));
    DateTime hace(int dias, int hora, [int minuto = 0]) {
      final d = hoy.subtract(Duration(days: dias));
      return DateTime(d.year, d.month, d.day, hora, minuto);
    }

    // ---- Catálogos ----
    clientes.addAll([
      Cliente(nit: '900123456-1', nombre: 'Seguridad Atlas S.A.S'),
      Cliente(nit: '811045632-7', nombre: 'Colegio San José'),
      Cliente(nit: '890905211-4', nombre: 'Clínica Las Vegas'),
      Cliente(nit: '900456789-2', nombre: 'Supermercados La Economía'),
      Cliente(nit: '901234567-8', nombre: 'Restaurante El Fogón'),
      Cliente(nit: '800987654-3', nombre: 'Textiles Antioquia', activo: false),
    ]);
    Cliente cli(String nit) => clientes.firstWhere((c) => c.nit == nit);

    final luz = Empleado(id: 'EMP-001', nombre: 'Luz Marina Restrepo', cargo: 'Operaria');
    final jhon = Empleado(id: 'EMP-002', nombre: 'Jhon Fredy Ossa', cargo: 'Operario');
    final gloria = Empleado(id: 'EMP-003', nombre: 'Gloria Patiño', cargo: 'Operaria');
    final andres = Empleado(id: 'EMP-004', nombre: 'Andrés Zapata', cargo: 'Bordador');
    final paola = Empleado(id: 'EMP-005', nombre: 'Paola Giraldo', cargo: 'Operaria');
    final mario = Empleado(
        id: 'EMP-006', nombre: 'Mario Cardona', cargo: 'Operario',
        asistencia: EstadoAsistencia.incapacidad, enTaller: false);
    final sandra = Empleado(
        id: 'EMP-007', nombre: 'Sandra Muñoz', cargo: 'Operaria',
        asistencia: EstadoAsistencia.noPresente, enTaller: false);
    final carolina = Empleado(id: 'EMP-008', nombre: 'Carolina Ríos', cargo: 'Operaria');
    empleados.addAll([luz, jhon, gloria, andres, paola, carolina, mario, sandra]);

    Maquina maq(String id, String nombre, String tipo, [bool activa = true]) =>
        Maquina(id: id, nombre: nombre, tipo: tipo, activa: activa);
    final plana1 = maq('MAQ-001', 'Plana 01', 'Plana');
    final plana2 = maq('MAQ-002', 'Plana 02', 'Plana');
    final plana3 = maq('MAQ-003', 'Plana 03', 'Plana');
    final file2 = maq('MAQ-004', 'Fileteadora 02', 'Fileteadora');
    final coll1 = maq('MAQ-005', 'Collarín 01', 'Collarín');
    final bord1 = maq('MAQ-006', 'Bordadora 01', 'Bordadora');
    final estamp1 = maq('MAQ-007', 'Estampadora 01', 'Estampadora');
    maquinas.addAll([
      plana1, plana2, plana3, file2, coll1, bord1, estamp1,
      maq('MAQ-008', 'Recubridora 01', 'Recubridora'),
      maq('MAQ-009', 'Ojaladora 01', 'Ojaladora'),
      maq('MAQ-010', 'Plana 04', 'Plana', false),
    ]);

    insumosTaller.addAll([
      InsumoTaller(id: 'INS-001', nombre: 'Hilo poliéster negro', stock: 6, stockMinimo: 10, unidad: 'Conos'),
      InsumoTaller(id: 'INS-002', nombre: 'Botones blancos 1 cm', stock: 850, stockMinimo: 200, unidad: 'Unidades'),
      InsumoTaller(id: 'INS-003', nombre: 'Entretela', stock: 4, stockMinimo: 5, unidad: 'Metros'),
      InsumoTaller(id: 'INS-004', nombre: 'Marquillas Eslabón', stock: 1200, stockMinimo: 300, unidad: 'Unidades'),
      InsumoTaller(id: 'INS-005', nombre: 'Hilo algodón blanco', stock: 22, stockMinimo: 10, unidad: 'Conos'),
    ]);

    // ---- Remisiones ----
    Remision rem(
      int n, String nit, String prenda, List<(String, int)> tallasCant, double costo,
      int diasRecibo, int diasEntrega, String estado, {
      List<(String, int, String)> insumos = const [],
      String? motivo,
      String ficha = 'ficha.pdf',
    }) {
      final c = cli(nit);
      final r = Remision(
        id: _id('REM', n, 4),
        nitCliente: c.nit,
        cliente: c.nombre,
        fichaTecnica: Soporte(nombre: ficha, fecha: hace(diasRecibo, 9)),
        fechaRecibo: dia(diasRecibo),
        fechaEntrega: dia(diasEntrega),
        costoPrenda: costo,
        estado: estado,
        detalles: [
          for (final t in tallasCant)
            LineaRemision(id: _id('DR', ++_sigLinea), prenda: prenda, talla: t.$1, cantidad: t.$2),
        ],
        insumos: _insumos(insumos),
        observaciones: motivo,
      );
      // Línea de tiempo según hasta dónde llegó
      final pasos = <String>[EstadoRemision.pendiente];
      if (estado == EstadoRemision.rechazada) {
        pasos.add(EstadoRemision.rechazada);
      } else if (estado != EstadoRemision.pendiente) {
        pasos.addAll([EstadoRemision.aprobada, EstadoRemision.enProduccion]);
        if (estado == EstadoRemision.terminada || estado == EstadoRemision.entregada) {
          pasos.add(EstadoRemision.terminada);
        }
        if (estado == EstadoRemision.entregada) pasos.add(EstadoRemision.entregada);
      }
      final total = diasRecibo - (diasEntrega < 0 ? 0 : diasEntrega);
      for (var i = 0; i < pasos.length; i++) {
        final dias = diasRecibo - (i == 0 ? 0 : (i <= 2 ? 1 : (total * i / pasos.length).round()));
        final sistema = pasos[i] == EstadoRemision.enProduccion || pasos[i] == EstadoRemision.terminada;
        r.seguimiento.add(CambioEstado(
          anterior: i == 0 ? null : pasos[i - 1],
          nuevo: pasos[i],
          responsable: i == 0 ? (n.isOdd ? c.nombre : 'Daniel Cardona') : (sistema ? 'Sistema' : 'Daniel Cardona'),
          tipoResponsable: i == 0 && n.isOdd ? 'Cliente' : (sistema ? 'Sistema' : 'Administrador'),
          fechaHora: hace(dias < 0 ? 0 : dias, 9 + i * 2, 10 + i * 7),
        ));
      }
      remisiones.add(r);
      _sigRemision = n > _sigRemision ? n : _sigRemision;
      return r;
    }

    final r6 = rem(6, '900456789-2', 'Gorra bordada', [('Única', 90)], 15000, 140, 118, EstadoRemision.entregada);
    final r4 = rem(4, '901234567-8', 'Delantal de cocina', [('Única', 40)], 22000, 112, 92, EstadoRemision.entregada);
    final r2 = rem(2, '890905211-4', 'Bata de laboratorio', [('M', 30), ('L', 25)], 31000, 88, 70, EstadoRemision.entregada);
    final r1 = rem(1, '900456789-2', 'Camiseta promocional', [('M', 40), ('L', 30)], 18000, 72, 50, EstadoRemision.entregada);
    final r3 = rem(3, '890905211-4', 'Uniforme quirúrgico', [('S', 30), ('M', 50), ('L', 40)], 21500, 55, 36, EstadoRemision.entregada);
    final r5 = rem(5, '811045632-7', 'Camibuso polo', [('M', 45)], 26000, 42, 27, EstadoRemision.entregada,
        insumos: [('Hilo · azul oscuro 5000 m', 4, 'Carrete')], ficha: 'polo_san_jose.jpg');
    final r7 = rem(7, '900123456-1', 'Pantalón de dotación', [('30', 30), ('32', 30)], 38000, 27, 14, EstadoRemision.entregada,
        ficha: 'pantalon_atlas.pdf');
    final r9 = rem(9, '900456789-2', 'Delantal', [('Única', 80)], 18500, 11, -1, EstadoRemision.enProduccion,
        ficha: 'delantal_economia.jpg');
    final r10 = rem(10, '901234567-8', 'Chaqueta de chef', [('M', 15), ('L', 10)], 45000, 16, -3, EstadoRemision.terminada,
        ficha: 'chaqueta_chef.pdf');
    rem(11, '811045632-7', 'Sudadera escolar', [('10', 20), ('12', 20)], 34000, 9, -20, EstadoRemision.rechazada,
        motivo: 'La ficha técnica no trae las medidas de la talla 12.');
    final r12 = rem(12, '900123456-1', 'Camisa manga larga', [('S', 40), ('M', 60), ('L', 30)], 32000, 8, -8,
        EstadoRemision.enProduccion,
        insumos: [('Botones · blancos 1 cm', 1300, 'Unidad'), ('Entretela', 15, 'Metros')], ficha: 'ficha_camisa_atlas.pdf');
    final r13 = rem(13, '811045632-7', 'Chaqueta escolar', [('8', 25), ('10', 35), ('12', 20)], 52000, 2, -14,
        EstadoRemision.enProduccion, insumos: [('Cremallera · azul 50 cm', 80, 'Unidad')], ficha: 'chaqueta_san_jose.jpg');
    final r14 = rem(14, '890905211-4', 'Uniforme quirúrgico', [('M', 50), ('L', 50)], 21500, 1, -20,
        EstadoRemision.enProduccion, ficha: 'uniforme_quirurgico.pdf');
    rem(15, '901234567-8', 'Camisa de mesero', [('S', 10), ('M', 20), ('L', 10)], 29000, 1, -15, EstadoRemision.pendiente,
        insumos: [('Botones · negros 1 cm', 280, 'Unidad')], ficha: 'camisa_mesero.jpg');
    rem(16, '900123456-1', 'Chaleco reflectivo', [('M', 50), ('L', 50), ('XL', 20)], 27000, 0, -25,
        EstadoRemision.pendiente, ficha: 'chaleco_atlas.pdf');
    remisiones.sort((a, b) => b.id.compareTo(a.id));

    // ---- Producciones ----
    PasoProduccion paso(String proceso, [String? desc, int veces = 1]) => PasoProduccion(
        id: _id('PS', ++_sigPaso), proceso: proceso, descripcion: desc, veces: veces,
        maquinas: procesoCatalogo(proceso)?.tiposMaquina ?? const []);

    Produccion prod(int n, Remision r, String estado, int diasCreada, {int? diasInicio, int? diasFin}) {
      final seg = <CambioEstado>[
        CambioEstado(anterior: null, nuevo: EstadoProduccion.porAsignar, responsable: 'Daniel Cardona',
            fechaHora: hace(diasCreada, 9, 20)),
      ];
      if (diasInicio != null) {
        seg.add(CambioEstado(anterior: EstadoProduccion.porAsignar, nuevo: EstadoProduccion.enProduccion,
            responsable: 'Camilo Valle', fechaHora: hace(diasInicio, 8, 5)));
      }
      if (diasFin != null) {
        seg.add(CambioEstado(anterior: EstadoProduccion.enProduccion, nuevo: EstadoProduccion.finalizada,
            responsable: 'Camilo Valle', fechaHora: hace(diasFin, 17, 30)));
      }
      _sigProduccion = n > _sigProduccion ? n : _sigProduccion;
      return Produccion(id: _id('PRD', n), remision: r, estado: estado, fechaInicio: dia(diasCreada), seguimiento: seg);
    }

    void tareas(Produccion p, List<(PasoProduccion, int, Empleado, Maquina, String, int, int, int, int)> t,
        {Reproceso? rep}) {
      // (paso, índice de talla, empleado, máquina, pieza, asignada, terminadas, defectuosas, días)
      for (final x in t) {
        p.asignaciones.add(Asignacion(
          id: _id('DP', ++_sigTarea), idProduccion: p.id, idRemision: p.idRemision,
          paso: x.$1, linea: p.lineas[x.$2], empleado: x.$3, maquina: x.$4, pieza: x.$5,
          cantidadAsignada: x.$6, cantidadRealizada: x.$7, cantidadDefectuosa: x.$8,
          fechaAsignada: dia(x.$9), reproceso: rep,
        ));
      }
    }

    // PRD-001 · camisas en curso (tiene defectuosas que se pueden reprocesar)
    final p1 = prod(1, r12, EstadoProduccion.enProduccion, 7, diasInicio: 6);
    p1.pasos.addAll([paso('Unión de piezas', 'hombros y costados'), paso('Pegado de cuello'), paso('Bordado', 'logo en el pecho')]);
    tareas(p1, [
      (p1.pasos[0], 0, luz, plana1, 'Delantero', 40, 40, 0, 6),
      (p1.pasos[0], 1, luz, plana1, 'Delantero', 60, 58, 2, 5),
      (p1.pasos[0], 2, jhon, file2, 'Espalda', 30, 18, 0, 4),
      (p1.pasos[1], 0, gloria, coll1, 'Cuello', 40, 25, 1, 4),
      (p1.pasos[2], 0, andres, bord1, 'Delantero', 40, 12, 0, 2),
    ]);
    p1.asignaciones.first.insumoId = r12.insumos.first.id;
    p1.asignaciones.first.insumoNombre = r12.insumos.first.nombre;
    p1.asignaciones.first.insumoDelCliente = true;
    p1.asignaciones.first.cantidadInsumo = 400;
    r12.insumos.first.usada = 400;

    // PRD-002 · chaquetas por asignar, ya con procesos y tareas (se puede iniciar)
    final p2 = prod(2, r13, EstadoProduccion.porAsignar, 1);
    p2.pasos.addAll([paso('Unión de piezas'), paso('Pegado de cremallera')]);
    tareas(p2, [
      (p2.pasos[0], 0, paola, plana2, 'Delantero', 25, 0, 0, 0),
    ]);

    // PRD-003 · recién llegada: sin procesos ni tareas
    final p3 = prod(3, r14, EstadoProduccion.porAsignar, 0);

    // PRD-004 · todo asignado y reportado (se puede finalizar)
    final p4 = prod(4, r9, EstadoProduccion.enProduccion, 10, diasInicio: 9);
    p4.pasos.addAll([paso('Pegado de tiras'), paso('Estampado', 'logo')]);
    tareas(p4, [
      (p4.pasos[0], 0, luz, plana3, 'Tiras', 80, 80, 0, 8),
      (p4.pasos[1], 0, andres, estamp1, 'Delantero', 80, 78, 2, 5),
    ]);
    // el reproceso de las 2 defectuosas ya terminó
    final rep4 = Reproceso(id: _id('RP', ++_sigReproceso), numero: 1, cantidades: {p4.lineas[0].id: 2},
        pasos: [paso('Estampado', 'logo')], creadoPor: 'Camilo Valle', fecha: hace(3, 15),
        observacion: 'Estampado corrido');
    p4.reprocesos.add(rep4);
    tareas(p4, [(rep4.pasos[0], 0, andres, estamp1, 'Delantero', 2, 2, 0, 3)], rep: rep4);

    // PRD-005 a PRD-007 · finalizadas
    final p5 = prod(5, r7, EstadoProduccion.finalizada, 26, diasInicio: 25, diasFin: 15);
    p5.pasos.addAll([paso('Unión de piezas'), paso('Pretina y bolsillos')]);
    tareas(p5, [
      (p5.pasos[0], 0, gloria, plana2, 'Delantero', 30, 30, 0, 24),
      (p5.pasos[0], 1, jhon, plana3, 'Delantero', 30, 30, 0, 23),
      (p5.pasos[1], 0, luz, plana1, 'Pretina', 30, 30, 0, 20),
      (p5.pasos[1], 1, luz, plana1, 'Pretina', 30, 30, 0, 18),
    ]);
    final p6 = prod(6, r5, EstadoProduccion.finalizada, 41, diasInicio: 40, diasFin: 29);
    p6.pasos.addAll([paso('Pegado de cuello', 'polo'), paso('Bordado', 'escudo')]);
    tareas(p6, [
      (p6.pasos[0], 0, gloria, coll1, 'Cuello', 45, 42, 3, 39),
      (p6.pasos[1], 0, andres, bord1, 'Delantero', 45, 45, 0, 36),
    ]);
    final p7 = prod(7, r10, EstadoProduccion.finalizada, 15, diasInicio: 14, diasFin: 3);
    p7.pasos.addAll([paso('Unión de piezas'), paso('Ojal y botón')]);
    tareas(p7, [
      (p7.pasos[0], 0, paola, plana2, 'Delantero', 15, 15, 0, 13),
      (p7.pasos[0], 1, paola, plana2, 'Delantero', 10, 10, 0, 12),
      (p7.pasos[1], 0, jhon, maquinas[8], 'Delantero', 15, 15, 0, 8),
      (p7.pasos[1], 1, jhon, maquinas[8], 'Delantero', 10, 10, 0, 7),
    ]);
    producciones.addAll([p1, p2, p3, p4, p5, p6, p7]);

    // ---- Registros diarios que explican lo realizado en cada tarea ----
    final motivos = ['Costura torcida', 'Faltaron 2 mm en el cuello', 'Tela manchada'];
    var m = 0;
    final generados = <RegistroDiario>[];
    for (final p in producciones) {
      for (final a in p.asignaciones) {
        if (a.cantidadReportada == 0) continue;
        final base = DateTime.parse(a.fechaAsignada);
        final primera = (a.cantidadRealizada * 0.6).round();
        final partes = a.cantidadRealizada >= 20 ? [primera, a.cantidadRealizada - primera] : [a.cantidadRealizada];
        for (var i = 0; i < partes.length; i++) {
          final def = i == partes.length - 1 ? a.cantidadDefectuosa : 0;
          var fecha = DateTime(base.year, base.month, base.day + i, 11 + i * 4, 15 + i * 10);
          if (fecha.isAfter(hoy)) fecha = hoy.subtract(Duration(minutes: 40 + i * 30));
          generados.add(RegistroDiario(
            id: '', fecha: fecha, asignacion: a, cantidad: partes[i], cantidadDefectuosa: def,
            motivoDefecto: def > 0 ? motivos[m++ % motivos.length] : null, reportadoPor: a.empleado.nombre,
          ));
        }
      }
    }
    generados.sort((a, b) => a.fecha.compareTo(b.fecha));
    for (final g in generados) {
      registros.add(RegistroDiario(
        id: _id('RGD', ++_sigRegistro), fecha: g.fecha, asignacion: g.asignacion, cantidad: g.cantidad,
        cantidadDefectuosa: g.cantidadDefectuosa, motivoDefecto: g.motivoDefecto, reportadoPor: g.reportadoPor,
      ));
    }
    registros.sort((a, b) => b.fecha.compareTo(a.fecha));

    // ---- Remisiones de entrega (de las remisiones Entregadas) ----
    Entrega ent(Remision r, int diasFin, {int? diasPago, bool firma = true}) {
      final e = Entrega(
        id: _id('ENT', ++_sigEntrega),
        remision: r,
        fechaFinalizacion: dia(diasFin),
        remisionFirmada: firma ? Soporte(nombre: 'remision_firmada_${r.id}.jpg', fecha: hace(diasFin, 16)) : null,
        comprobantePago: diasPago == null ? null : Soporte(nombre: 'comprobante_${r.id}.pdf', fecha: hace(diasPago, 10)),
        estado: diasPago == null ? EstadoEntrega.pendiente : EstadoEntrega.pagada,
        fechaPago: diasPago == null ? null : hace(diasPago, 10),
      );
      return e;
    }

    entregas.addAll([
      ent(r6, 120, diasPago: 105),
      ent(r4, 90, diasPago: 80),
      ent(r2, 72, diasPago: 60),
      ent(r1, 52, diasPago: 45),
      ent(r3, 34, firma: false),
      ent(r5, 29, diasPago: 22),
      ent(r7, 13),
    ]);
    entregas.sort((a, b) => b.id.compareTo(a.id));

    // ---- Compras (solo para las gráficas del Dashboard) ----
    const proveedores = ['Hilos Medellín', 'Botones y Más', 'Textiles del Valle', 'Cremalleras Andinas'];
    for (var i = 0; i < 14; i++) {
      final dias = 3 + i * 11;
      compras.add(CompraResumen(
        id: _id('COM', 14 - i),
        proveedor: proveedores[i % proveedores.length],
        fecha: hace(dias, 10),
        total: (180000 + (i * 73000) % 420000).toDouble(),
        estado: i == 0 ? 'Pendiente' : 'Recibida',
      ));
    }

    // ---- Asistencia de los últimos 400 días (para el dashboard) ----
    for (final e in empleados) {
      final lista = <(DateTime, String, double)>[];
      for (var d = 400; d >= 0; d--) {
        final f = hoy.subtract(Duration(days: d));
        if (f.weekday == DateTime.sunday) continue;
        final semilla = (e.id.hashCode + d * 31) % 100;
        String estado;
        if (d == 0) {
          estado = e.asistencia;
        } else if (semilla < 4) {
          estado = EstadoAsistencia.noPresente;
        } else if (semilla < 7) {
          estado = EstadoAsistencia.permiso;
        } else {
          estado = EstadoAsistencia.presente;
        }
        final horas = estado == EstadoAsistencia.presente
            ? (f.weekday == DateTime.saturday ? 5.0 : 8.0 + (semilla % 3) * 0.5)
            : 0.0;
        lista.add((DateTime(f.year, f.month, f.day), estado, horas));
      }
      asistencia[e.id] = lista;
    }

  }
}

/// Lo que se llena en el formulario de una tarea (nueva o editada).
class BorradorTarea {
  BorradorTarea({
    this.linea,
    this.paso,
    this.pieza,
    this.empleado,
    this.maquina,
    this.cantidad = 0,
    this.reproceso,
    this.insumoId,
    this.insumoDelCliente = false,
    this.cantidadInsumo = 0,
  });

  factory BorradorTarea.desde(Asignacion a) => BorradorTarea(
        linea: a.linea,
        paso: a.paso,
        pieza: a.pieza,
        empleado: a.empleado,
        maquina: a.maquina,
        cantidad: a.cantidadAsignada,
        reproceso: a.reproceso,
        insumoId: a.insumoId,
        insumoDelCliente: a.insumoDelCliente,
        cantidadInsumo: a.cantidadInsumo,
      );

  LineaRemision? linea;
  PasoProduccion? paso;
  String? pieza;
  Empleado? empleado;
  Maquina? maquina;
  int cantidad;
  Reproceso? reproceso;
  String? insumoId;
  bool insumoDelCliente;
  int cantidadInsumo;
}

/// Error de una regla del negocio (el mensaje se muestra tal cual al usuario).
class ErrorTaller implements Exception {
  ErrorTaller(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}
