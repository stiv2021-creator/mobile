import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/datos/taller_datos.dart';
import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';

/// EDITAR una remisión (solo "Pendiente"). En la app móvil no se crean remisiones.
/// Cada campo se revisa mientras se escribe; si algo está mal se marca en rojo con el motivo
/// (las mismas reglas de RemisionesView.tsx).
class RemisionFormView extends StatefulWidget {
  const RemisionFormView({super.key, required this.remision});

  final Remision remision;

  @override
  State<RemisionFormView> createState() => _RemisionFormViewState();
}

class _FilaPrenda {
  _FilaPrenda({String nombre = '', this.talla = 'S', int cantidad = 0})
      : nombre = TextEditingController(text: nombre),
        cantidad = TextEditingController(text: cantidad == 0 ? '' : '$cantidad');
  final TextEditingController nombre;
  String talla;
  final TextEditingController cantidad;
  void dispose() {
    nombre.dispose();
    cantidad.dispose();
  }
}

class _FilaInsumo {
  _FilaInsumo({String insumo = '', String espec = '', int cantidad = 0, this.unidad = 'Unidad'})
      : nombre = TextEditingController(text: insumo),
        especificacion = TextEditingController(text: espec),
        cantidad = TextEditingController(text: cantidad == 0 ? '' : '$cantidad');
  final TextEditingController nombre;
  final TextEditingController especificacion;
  final TextEditingController cantidad;
  final FocusNode foco = FocusNode();
  String unidad;
  void dispose() {
    nombre.dispose();
    especificacion.dispose();
    cantidad.dispose();
    foco.dispose();
  }
}

class _RemisionFormViewState extends State<RemisionFormView> {
  final _datos = TallerDatos.instancia;

  Cliente? _cliente;
  late DateTime _fechaRecibo;
  DateTime? _fechaEntrega;
  final _costo = TextEditingController();
  Soporte? _ficha;
  final List<_FilaPrenda> _prendas = [];
  bool _conInsumos = false;
  final List<_FilaInsumo> _insumos = [];

  final Set<String> _tocados = {};
  bool _intento = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final r = widget.remision;
    for (final c in _datos.clientes) {
      if (c.nit == r.nitCliente) _cliente = c;
    }
    _fechaRecibo = DateTime.parse(r.fechaRecibo);
    _fechaEntrega = DateTime.parse(r.fechaEntrega);
    _costo.text = r.costoPrenda == r.costoPrenda.roundToDouble()
        ? r.costoPrenda.toStringAsFixed(0)
        : r.costoPrenda.toString();
    _ficha = r.fichaTecnica;
    _prendas.addAll(r.detalles.map((d) => _FilaPrenda(nombre: d.prenda, talla: d.talla, cantidad: d.cantidad)));
    _conInsumos = r.insumos.isNotEmpty;
    for (final i in r.insumos) {
      final k = i.nombre.indexOf(TallerDatos.separadorInsumo);
      _insumos.add(_FilaInsumo(
        insumo: k < 0 ? i.nombre : i.nombre.substring(0, k),
        espec: k < 0 ? '' : i.nombre.substring(k + TallerDatos.separadorInsumo.length),
        cantidad: i.cantidad,
        unidad: i.unidad,
      ));
    }
  }

  @override
  void dispose() {
    _costo.dispose();
    for (final p in _prendas) {
      p.dispose();
    }
    for (final i in _insumos) {
      i.dispose();
    }
    super.dispose();
  }

  double? get _costoNum => double.tryParse(_costo.text.trim().replaceAll(',', '.'));
  int get _totalPrendas => _prendas.fold<int>(0, (s, p) => s + (int.tryParse(p.cantidad.text.trim()) ?? 0));

  static final _letras = RegExp(r'[a-záéíóúüñ]', caseSensitive: false);

  static String _unir(String insumo, String espec) {
    final b = insumo.trim().replaceAll(RegExp(r'\s+'), ' ');
    final e = espec.trim().replaceAll(RegExp(r'\s+'), ' ');
    return e.isEmpty ? b : '$b${TallerDatos.separadorInsumo}$e';
  }

  // ---------- Validaciones (mismas reglas de la web) ----------
  Map<String, String> get _errores {
    final e = <String, String>{};
    if (_cliente == null) e['cliente'] = 'Seleccione el cliente de la remisión.';
    final costo = _costoNum;
    if (_costo.text.trim().isEmpty) {
      e['costo'] = 'Ingrese el costo por prenda.';
    } else if (costo == null || costo <= 0) {
      e['costo'] = 'El costo debe ser mayor a 0.';
    } else if (costo >= 100000000) {
      e['costo'] = 'El costo máximo es \$99.999.999.';
    } else if (((costo * 100).round() - costo * 100).abs() > 1e-6) {
      e['costo'] = 'Use máximo 2 decimales.';
    }
    if (_fechaEntrega == null) {
      e['fechaEntrega'] = 'Ingrese la fecha de entrega esperada.';
    } else if (_fechaEntrega!.isBefore(_fechaRecibo)) {
      e['fechaEntrega'] = 'Debe ser igual o posterior a la fecha de creación.';
    }
    if (_ficha == null) e['ficha'] = 'La ficha técnica es obligatoria (foto, máx. 5 MB).';

    final repetidas = <String, int>{};
    String clave(_FilaPrenda p) => '${p.nombre.text.trim().toLowerCase()}|${p.talla.toLowerCase()}';
    for (final p in _prendas) {
      if (p.nombre.text.trim().isNotEmpty) repetidas[clave(p)] = (repetidas[clave(p)] ?? 0) + 1;
    }
    for (var i = 0; i < _prendas.length; i++) {
      final p = _prendas[i];
      final nombre = p.nombre.text.trim();
      if (nombre.isEmpty) {
        e['det-$i-nombre'] = 'Escriba el nombre de la prenda.';
      } else if (nombre.length < 2) {
        e['det-$i-nombre'] = 'Mínimo 2 caracteres.';
      } else if (!_letras.hasMatch(nombre)) {
        e['det-$i-nombre'] = 'El nombre debe tener letras.';
      } else if ((repetidas[clave(p)] ?? 0) > 1) {
        e['det-$i-talla'] = '«$nombre» talla ${p.talla} está repetida: sume las cantidades en una sola línea.';
      }
      final c = int.tryParse(p.cantidad.text.trim());
      if (p.cantidad.text.trim().isEmpty || c == 0) {
        e['det-$i-cantidad'] = 'Ingrese la cantidad.';
      } else if (c == null || c <= 0) {
        e['det-$i-cantidad'] = 'Debe ser un número entero mayor a 0.';
      } else if (c > 100000) {
        e['det-$i-cantidad'] = 'Máximo 100.000 prendas por línea.';
      }
    }

    if (_conInsumos) {
      if (_insumos.isEmpty) {
        e['insumos'] = 'Agregue al menos un insumo o desactive esta opción.';
      } else if (_insumos.length > TallerDatos.maxInsumosPorRemision) {
        e['insumos'] = 'Máximo ${TallerDatos.maxInsumosPorRemision} insumos por remisión.';
      }
      for (var i = 0; i < _insumos.length; i++) {
        final ins = _insumos[i];
        final nombre = ins.nombre.text.trim();
        if (nombre.isEmpty) {
          e['ins-$i-nombre'] = 'Escriba o elija el insumo.';
        } else if (!_letras.hasMatch(nombre)) {
          e['ins-$i-nombre'] = 'El insumo debe tener letras.';
        }
        if (TallerDatos.unidadesConEspecificacion.contains(ins.unidad) &&
            ins.especificacion.text.trim().isEmpty) {
          e['ins-$i-espec'] = 'Obligatoria cuando la unidad es ${ins.unidad} (color, tamaño...).';
        } else if (_unir(nombre, ins.especificacion.text).length > 100) {
          e['ins-$i-espec'] = 'Insumo y especificación: máximo 100 caracteres en total.';
        }
        final c = int.tryParse(ins.cantidad.text.trim());
        if (ins.cantidad.text.trim().isEmpty || c == 0) {
          e['ins-$i-cantidad'] = 'Ingrese la cantidad.';
        } else if (c == null || c <= 0) {
          e['ins-$i-cantidad'] = 'Entero mayor a 0.';
        } else if (c > TallerDatos.maxCantidadInsumo) {
          e['ins-$i-cantidad'] = 'Máximo 10.000 por insumo.';
        }
      }
    }
    return e;
  }

  /// Error del campo, solo si ya se tocó o si ya se intentó guardar.
  String? _error(Map<String, String> e, String campo) =>
      _intento || _tocados.contains(campo) ? e[campo] : null;

  void _tocar(String campo) => setState(() => _tocados.add(campo));

  // ---------- Acciones ----------
  Future<void> _elegirFechaEntrega() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaEntrega ?? _fechaRecibo.add(const Duration(days: 15)),
      firstDate: _fechaRecibo,
      lastDate: DateTime(2030),
      helpText: 'Fecha de entrega esperada',
      cancelText: 'Cancelar',
      confirmText: 'Listo',
    );
    if (f == null) return;
    setState(() {
      _fechaEntrega = f;
      _tocados.add('fechaEntrega');
    });
  }

  Future<void> _elegirFicha(ImageSource fuente) async {
    try {
      final foto = await ImagePicker().pickImage(source: fuente, imageQuality: 85, maxWidth: 2000);
      if (foto == null) return;
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        avisar(context, 'La foto pesa más de 5 MB. Toma otra con menos resolución.', tipo: EsTipoAviso.error);
        return;
      }
      setState(() {
        _ficha = Soporte(nombre: foto.name.isEmpty ? 'ficha_tecnica.jpg' : foto.name, fecha: DateTime.now(), bytes: bytes);
        _tocados.add('ficha');
      });
    } catch (_) {
      if (mounted) {
        avisar(context, 'No se pudo abrir la ${fuente == ImageSource.camera ? 'cámara' : 'galería'}. Revisa los permisos de la app.',
            tipo: EsTipoAviso.error);
      }
    }
  }

  Future<void> _guardar() async {
    final errores = _errores;
    if (errores.isNotEmpty) {
      setState(() => _intento = true);
      avisar(
        context,
        errores.length == 1
            ? 'Hay 1 campo por corregir. Está marcado en rojo.'
            : 'Hay ${errores.length} campos por corregir. Están marcados en rojo.',
        tipo: EsTipoAviso.error,
      );
      return;
    }
    setState(() => _guardando = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      _datos.actualizarRemision(
        widget.remision,
        cliente: _cliente!,
        ficha: _ficha!,
        fechaRecibo: isoFecha(_fechaRecibo),
        fechaEntrega: isoFecha(_fechaEntrega!),
        costoPrenda: _costoNum!,
        detalles: [
          for (final p in _prendas) (p.nombre.text.trim(), p.talla, int.parse(p.cantidad.text.trim())),
        ],
        insumos: _conInsumos
            ? [
                for (final i in _insumos)
                  (_unir(i.nombre.text, i.especificacion.text), int.parse(i.cantidad.text.trim()), i.unidad),
              ]
            : <(String, int, String)>[],
      );
      avisar(context, 'Remisión ${widget.remision.id} actualizada correctamente.');
      Navigator.pop(context);
    } on ErrorTaller catch (e) {
      setState(() => _guardando = false);
      avisar(context, e.mensaje, tipo: EsTipoAviso.error);
    }
  }

  // ============================================================
  // UI
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final e = _errores;
    final costo = _costoNum ?? 0;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.bg,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: t.fg),
        titleSpacing: 0,
        title: Text('Editar remisión ${widget.remision.id}',
            style: GoogleFonts.montserrat(fontSize: 17, fontWeight: FontWeight.w800, color: t.fg)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(height: 2, color: EsColor.gold.withValues(alpha: 0.6)),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(color: t.cardBg, border: Border(top: BorderSide(color: t.border))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_totalPrendas prendas', style: EsTexto.pequeno(t.subtle)),
                    Text(pesos(_totalPrendas * costo),
                        style: GoogleFonts.montserrat(fontSize: 17, fontWeight: FontWeight.w800, color: t.fg)),
                  ],
                ),
              ),
              SizedBox(
                width: 190,
                child: EsBotonPrincipal(
                  texto: 'Actualizar remisión',
                  icono: Icons.save_outlined,
                  cargando: _guardando,
                  onPressed: _guardar,
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(EsMedida.margen, 16, EsMedida.margen, 24),
        children: [
          const EsAviso(texto: 'Solo se puede editar mientras la remisión está "Pendiente".'),
          const SizedBox(height: 16),
          // ---------- Información general ----------
          const EsTituloSeccion('Información general', icono: Icons.info_outline_rounded),
          const EsEtiquetaCampo('Cliente *'),
          DropdownButtonFormField<Cliente>(
            initialValue: _cliente,
            isExpanded: true,
            dropdownColor: t.cardBg,
            borderRadius: BorderRadius.circular(EsMedida.radioCard),
            decoration: esDecoracionCampo(context,
                hint: 'Seleccione el cliente', icono: Icons.business_outlined, error: _error(e, 'cliente')),
            items: [
              // Solo los clientes "Activos" (y el actual, por si se inactivó)
              for (final c in _datos.clientes.where((c) => c.activo || c == _cliente))
                DropdownMenuItem(
                  value: c,
                  child: Text('${c.nombre} · ${c.nit}',
                      overflow: TextOverflow.ellipsis, style: EsTexto.cuerpo(t.fg)),
                ),
            ],
            onChanged: (c) => setState(() {
              _cliente = c;
              _tocados.add('cliente');
            }),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EsEtiquetaCampo('Fecha de creación'),
                    InputDecorator(
                      decoration: esDecoracionCampo(context, icono: Icons.lock_clock_outlined),
                      child: Text(fechaCorta(isoFecha(_fechaRecibo)), style: EsTexto.cuerpo(t.subtle)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CampoFecha(
                  etiqueta: 'Fecha de entrega *',
                  fecha: _fechaEntrega,
                  error: _error(e, 'fechaEntrega'),
                  onTap: _elegirFechaEntrega,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const EsEtiquetaCampo('Costo por prenda *'),
          TextField(
            controller: _costo,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')), LengthLimitingTextInputFormatter(12)],
            style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 14),
            onChanged: (_) => _tocar('costo'),
            decoration: esDecoracionCampo(context,
                hint: 'Ej. 32000', icono: Icons.attach_money_rounded, error: _error(e, 'costo')),
          ),
          const SizedBox(height: 14),
          const EsEtiquetaCampo('Ficha técnica *'),
          _CampoFicha(
            ficha: _ficha,
            error: _error(e, 'ficha'),
            onCamara: () => _elegirFicha(ImageSource.camera),
            onGaleria: () => _elegirFicha(ImageSource.gallery),
          ),

          // ---------- Prendas ----------
          const SizedBox(height: 24),
          EsTituloSeccion('Prendas, tallas y cantidades', icono: Icons.checkroom_rounded,
              derecha: Text('${_prendas.length}', style: EsTexto.pequeno(t.subtle))),
          for (var i = 0; i < _prendas.length; i++) ...[
            _filaPrenda(t, e, i),
            const SizedBox(height: 10),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: EsBotonBorde(
              texto: 'Agregar prenda',
              icono: Icons.add_rounded,
              onPressed: () => setState(() => _prendas.add(_FilaPrenda())),
            ),
          ),

          // ---------- Insumos enviados ----------
          const SizedBox(height: 24),
          const EsTituloSeccion('Insumos que envía el cliente', icono: Icons.inventory_2_outlined),
          Container(
            decoration: BoxDecoration(
              color: t.cardBg,
              borderRadius: BorderRadius.circular(EsMedida.radioCard),
              border: Border.all(color: t.border),
            ),
            child: SwitchListTile.adaptive(
              value: _conInsumos,
              activeTrackColor: EsColor.gold,
              title: Text('El cliente envía materiales', style: EsTexto.cuerpoFuerte(t.fg)),
              subtitle: Text('Hilos, botones, cremalleras... (máx. 20)', style: EsTexto.pequeno(t.subtle)),
              onChanged: (v) => setState(() {
                _conInsumos = v;
                if (v && _insumos.isEmpty) _insumos.add(_FilaInsumo());
              }),
            ),
          ),
          if (_conInsumos) ...[
            if (_error(e, 'insumos') != null) ...[
              const SizedBox(height: 8),
              Text(_error(e, 'insumos')!, style: EsTexto.pequeno(EsColor.danger).copyWith(fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 10),
            for (var i = 0; i < _insumos.length; i++) ...[
              _filaInsumo(t, e, i),
              const SizedBox(height: 10),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: EsBotonBorde(
                texto: 'Agregar insumo',
                icono: Icons.add_rounded,
                onPressed: _insumos.length >= TallerDatos.maxInsumosPorRemision
                    ? null
                    : () => setState(() => _insumos.add(_FilaInsumo())),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filaPrenda(EsTema t, Map<String, String> e, int i) {
    final p = _prendas[i];
    final tallas = [...TallerDatos.tallas, if (!TallerDatos.tallas.contains(p.talla)) p.talla];
    return EsTarjeta(
      key: ObjectKey(p), // cada fila conserva su estado al quitar otra
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('PRENDA ${i + 1}', style: EsTexto.seccion()),
              const Spacer(),
              IconButton(
                tooltip: 'Quitar prenda',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, color: EsColor.danger, size: 20),
                onPressed: _prendas.length == 1
                    ? null
                    : () => setState(() {
                          final quitada = _prendas.removeAt(i);
                          WidgetsBinding.instance.addPostFrameCallback((_) => quitada.dispose());
                        }),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextField(
              controller: p.nombre,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              style: EsTexto.cuerpo(t.fg),
              onChanged: (_) => setState(() {
                _tocados.add('det-$i-nombre');
                _tocados.add('det-$i-talla');
              }),
              decoration: esDecoracionCampo(context, hint: 'Ej. Camisa polo', error: _error(e, 'det-$i-nombre'))
                  .copyWith(counterText: ''),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: p.talla,
                    dropdownColor: t.cardBg,
                    decoration: esDecoracionCampo(context, hint: 'Talla', error: _error(e, 'det-$i-talla')),
                    items: [
                      for (final x in tallas)
                        DropdownMenuItem(value: x, child: Text('Talla $x', style: EsTexto.cuerpo(t.fg))),
                    ],
                    onChanged: (v) => setState(() {
                      p.talla = v ?? p.talla;
                      _tocados.add('det-$i-talla');
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: p.cantidad,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    style: EsTexto.cuerpoFuerte(t.fg),
                    onChanged: (_) => _tocar('det-$i-cantidad'),
                    decoration: esDecoracionCampo(context, hint: 'Cant.', error: _error(e, 'det-$i-cantidad')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaInsumo(EsTema t, Map<String, String> e, int i) {
    final ins = _insumos[i];
    final obligatoria = TallerDatos.unidadesConEspecificacion.contains(ins.unidad);
    final sugerencias = _datos.sugerenciasInsumos;
    return EsTarjeta(
      key: ObjectKey(ins),
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('INSUMO ${i + 1}', style: EsTexto.seccion()),
              const Spacer(),
              IconButton(
                tooltip: 'Quitar insumo',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, color: EsColor.danger, size: 20),
                onPressed: () => setState(() {
                  final quitado = _insumos.removeAt(i);
                  WidgetsBinding.instance.addPostFrameCallback((_) => quitado.dispose());
                }),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: RawAutocomplete<String>(
              textEditingController: ins.nombre,
              focusNode: ins.foco,
              optionsBuilder: (v) {
                final q = v.text.trim().toLowerCase();
                if (q.isEmpty) return const Iterable<String>.empty();
                return sugerencias.where((s) => s.toLowerCase().contains(q)).take(8);
              },
              onSelected: (s) => setState(() => _tocados.add('ins-$i-nombre')),
              fieldViewBuilder: (ctx, controller, foco, alEnviar) => TextField(
                controller: controller,
                focusNode: foco,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                style: EsTexto.cuerpo(t.fg),
                onChanged: (_) => _tocar('ins-$i-nombre'),
                decoration: esDecoracionCampo(context,
                        hint: 'Buscar o escribir (ej. Hilo)',
                        icono: Icons.search_rounded,
                        error: _error(e, 'ins-$i-nombre'))
                    .copyWith(counterText: ''),
              ),
              optionsViewBuilder: (ctx, alElegir, opciones) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 6,
                  color: t.cardBg,
                  borderRadius: BorderRadius.circular(EsMedida.radioBoton),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240, maxWidth: 300),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shrinkWrap: true,
                      children: [
                        for (final o in opciones)
                          ListTile(
                            dense: true,
                            title: Text(o, style: EsTexto.cuerpo(t.fg)),
                            onTap: () => alElegir(o),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextField(
              controller: ins.especificacion,
              maxLength: 60,
              style: EsTexto.cuerpo(t.fg),
              onChanged: (_) => _tocar('ins-$i-espec'),
              decoration: esDecoracionCampo(context,
                      hint: obligatoria ? 'Obligatoria (ej. negro 45 m)' : 'Opcional (ej. negro)',
                      icono: Icons.tune_rounded,
                      error: _error(e, 'ins-$i-espec'))
                  .copyWith(counterText: ''),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: ins.cantidad,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                    style: EsTexto.cuerpoFuerte(t.fg),
                    onChanged: (_) => _tocar('ins-$i-cantidad'),
                    decoration: esDecoracionCampo(context, hint: 'Cant.', error: _error(e, 'ins-$i-cantidad')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: ins.unidad,
                    dropdownColor: t.cardBg,
                    decoration: esDecoracionCampo(context, hint: 'Unidad'),
                    items: [
                      for (final u in TallerDatos.unidadesInsumo)
                        DropdownMenuItem(value: u, child: Text(u, style: EsTexto.cuerpo(t.fg))),
                    ],
                    onChanged: (v) => setState(() {
                      ins.unidad = v ?? ins.unidad;
                      _tocados.add('ins-$i-espec');
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CampoFecha extends StatelessWidget {
  const _CampoFecha({required this.etiqueta, required this.fecha, required this.onTap, this.error});

  final String etiqueta;
  final DateTime? fecha;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsEtiquetaCampo(etiqueta),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(EsMedida.radioInput),
          child: InputDecorator(
            isEmpty: fecha == null,
            decoration: esDecoracionCampo(context, hint: 'Elegir', icono: Icons.calendar_today_outlined, error: error),
            child: Text(fecha == null ? '' : fechaCorta(isoFecha(fecha!)), style: EsTexto.cuerpo(t.fg)),
          ),
        ),
      ],
    );
  }
}

class _CampoFicha extends StatelessWidget {
  const _CampoFicha({required this.ficha, required this.onCamara, required this.onGaleria, this.error});

  final Soporte? ficha;
  final VoidCallback onCamara;
  final VoidCallback onGaleria;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final borde = error != null ? EsColor.danger : (ficha != null ? EsColor.gold.withValues(alpha: 0.5) : t.border);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: t.inputBg,
            borderRadius: BorderRadius.circular(EsMedida.radioCard),
            border: Border.all(color: borde, width: error != null ? 1.3 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: EsColor.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ficha?.bytes != null
                        ? Image.memory(ficha!.bytes!, fit: BoxFit.cover)
                        : Icon(ficha == null ? Icons.cloud_upload_outlined : Icons.description_outlined,
                            color: t.goldTexto),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      ficha?.nombre ?? 'Toma una foto de la ficha técnica o elígela de la galería',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ficha == null ? EsTexto.pequeno(t.subtle) : EsTexto.cuerpoFuerte(t.fg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: EsBotonBorde(
                      texto: ficha == null ? 'Tomar foto' : 'Otra foto',
                      icono: Icons.photo_camera_outlined,
                      onPressed: onCamara,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: EsBotonBorde(texto: 'Galería', icono: Icons.photo_library_outlined, onPressed: onGaleria),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(error!, style: EsTexto.pequeno(EsColor.danger).copyWith(fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}
