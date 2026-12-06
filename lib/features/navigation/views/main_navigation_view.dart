import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/sesion/sesion.dart';
import '../../../core/tema/eslabon_tema.dart';
import '../../../core/widgets/es_widgets.dart';
import '../../../core/widgets/logo_eslabon.dart';

// ==========================================
// IMPORTACIONES DE VISTAS
// ==========================================
import '../../produccion_inventario/insumos/views/insumos_mobile_view.dart';
import '../../produccion_inventario/compras/views/compras_mobile_view.dart';
import '../../catalogos/clientes/views/clientes_view.dart';
import '../../Proveedores/views/proveedores_view.dart';
import '../../operaciones/remisiones/views/remisiones_view.dart';
import '../../operaciones/remision_entrega/views/remision_entrega_view.dart';
import '../../produccion_inventario/produccion/views/produccion_view.dart';
import '../../operaciones/registro_diario/views/registro_diario_view.dart';
import '../../personal/empleados/views/empleados_view.dart';
import '../../Principal/Dashboard/Dashboard.dart';
import '../widgets/theme_dropdown_widget.dart';

/// Una opción del menú.
class _Opcion {
  const _Opcion(this.titulo, this.icono, this.vista);
  final String titulo;
  final IconData icono;
  final Widget vista;
}

/// Macroproceso del menú con sus subprocesos (igual que el menú lateral de la web).
class _Macroproceso {
  const _Macroproceso(this.titulo, this.icono, this.subprocesos);
  final String titulo;
  final IconData icono;
  final List<int> subprocesos;
}

/// Estructura principal: menú lateral organizado como el de la web (macroprocesos con sus
/// subprocesos debajo) y barra inferior con Dashboard, Remisión, Producción y Compras.
class MainNavigationView extends StatefulWidget {
  const MainNavigationView({super.key});

  @override
  State<MainNavigationView> createState() => _MainNavigationViewState();
}

class _MainNavigationViewState extends State<MainNavigationView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Índices de cada vista
  static const _dashboard = 0;
  static const _clientes = 1;
  static const _remisiones = 2;
  static const _entregas = 3;
  static const _compras = 4;
  static const _proveedores = 5;
  static const _insumos = 6;
  static const _produccion = 7;
  static const _registro = 8;
  static const _empleados = 9;

  late final List<_Opcion> _opciones = [
    // El Dashboard abre los módulos desde sus tarjetas y notificaciones
    _Opcion('Dashboard', Icons.grid_view_rounded, DashboardPage(onIr: _irModulo)),
    const _Opcion('Clientes', Icons.person_outline_rounded, ClientesView()),
    const _Opcion('Remisiones', Icons.description_outlined, RemisionesView()),
    const _Opcion('Remisiones de entrega', Icons.local_shipping_outlined, RemisionEntregaView()),
    const _Opcion('Compras', Icons.shopping_bag_outlined, ComprasMobileView()),
    const _Opcion('Proveedores', Icons.storefront_outlined, ProveedoresView()),
    const _Opcion('Insumos', Icons.inventory_2_outlined, InsumosMobileView()),
    const _Opcion('Producciones en curso', Icons.precision_manufacturing_outlined, ProduccionView()),
    const _Opcion('Registro diario', Icons.assignment_outlined, RegistroDiarioView()),
    const _Opcion('Empleados', Icons.badge_outlined, EmpleadosView()),
  ];

  /// Menú como en la web: Dashboard y luego cada macroproceso con sus subprocesos.
  static const _macroprocesos = <_Macroproceso>[
    _Macroproceso('Ventas', Icons.shopping_cart_outlined, [_clientes, _remisiones, _entregas]),
    _Macroproceso('Compras e Inventario', Icons.inventory_2_outlined, [_compras, _proveedores, _insumos]),
    _Macroproceso('Producción', Icons.factory_outlined, [_produccion, _registro, _empleados]),
  ];

  /// Barra inferior: (índice de vista o -1 = menú, etiqueta corta, ícono)
  static const _barra = <(int, String, IconData)>[
    (_dashboard, 'Dashboard', Icons.grid_view_rounded),
    (_remisiones, 'Remisión', Icons.description_outlined),
    (_produccion, 'Producción', Icons.precision_manufacturing_outlined),
    (_compras, 'Compras', Icons.shopping_bag_outlined),
    (-1, 'Menú', Icons.menu_rounded),
  ];

  int _actual = _dashboard;

  /// Lo usa el Dashboard para abrir un módulo.
  void _irModulo(String modulo) {
    final i = switch (modulo) {
      'remisiones' => _remisiones,
      'produccion' => _produccion,
      'entregas' => _entregas,
      'registro' => _registro,
      'insumos' => _insumos,
      'compras' => _compras,
      _ => _dashboard,
    };
    setState(() => _actual = i);
  }

  void _ir(int indice, {bool cerrarMenu = false}) {
    if (cerrarMenu) Navigator.pop(context);
    setState(() => _actual = indice);
  }

  Future<void> _cerrarSesion() async {
    final ok = await confirmar(
      context,
      titulo: '¿Cerrar sesión?',
      mensaje: 'Tendrás que volver a ingresar tu correo y contraseña.',
      textoConfirmar: 'Sí, cerrar sesión',
      color: EsColor.danger,
      icono: Icons.logout_rounded,
    );
    if (!ok || !mounted) return;
    Sesion.cerrar();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      endDrawer: _menuLateral(t),
      body: _opciones[_actual].vista,
      bottomNavigationBar: _barraInferior(t),
    );
  }

  // ============================================================
  // BARRA INFERIOR
  // ============================================================
  Widget _barraInferior(EsTema t) {
    return Container(
      decoration: BoxDecoration(
        color: t.cardBg,
        border: Border(top: BorderSide(color: t.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: t.dark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (final (indice, etiqueta, icono) in _barra)
                Expanded(
                  child: _ItemBarra(
                    etiqueta: etiqueta,
                    icono: icono,
                    activo: indice == _actual,
                    onTap: () => indice == -1 ? _scaffoldKey.currentState?.openEndDrawer() : _ir(indice),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MENÚ LATERAL (como el de la web)
  // ============================================================
  Widget _menuLateral(EsTema t) {
    return Drawer(
      backgroundColor: t.cardBg,
      width: MediaQuery.of(context).size.width * 0.84,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(EsMedida.radioModal + 4)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Encabezado: logo, modo claro/oscuro y cerrar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 6, 10),
              child: Row(
                children: [
                  const LogoEslabon(ancho: 112, animar: false),
                  const Spacer(),
                  const ThemeDropdownWidget(),
                  IconButton(
                    tooltip: 'Cerrar menú',
                    icon: Icon(Icons.close_rounded, color: t.subtle),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [EsColor.gold, EsColor.goldLight.withValues(alpha: 0.1)]),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                    child: Text(
                      'PRINCIPAL',
                      style: GoogleFonts.montserrat(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: EsColor.gold.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  _ItemMenu(
                    titulo: _opciones[_dashboard].titulo,
                    icono: _opciones[_dashboard].icono,
                    activo: _actual == _dashboard,
                    onTap: () => _ir(_dashboard, cerrarMenu: true),
                  ),
                  for (final m in _macroprocesos) ...[
                    const SizedBox(height: 10),
                    _TituloMacroproceso(
                      titulo: m.titulo,
                      icono: m.icono,
                      activo: m.subprocesos.contains(_actual),
                    ),
                    // Subprocesos con una línea dorada a la izquierda que los agrupa
                    Container(
                      margin: const EdgeInsets.only(left: 22, top: 2),
                      padding: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: EsColor.gold.withValues(alpha: 0.3), width: 1.5)),
                      ),
                      child: Column(
                        children: [
                          for (final i in m.subprocesos)
                            _ItemMenu(
                              titulo: _opciones[i].titulo,
                              icono: _opciones[i].icono,
                              activo: i == _actual,
                              compacto: true,
                              onTap: () => _ir(i, cerrarMenu: true),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(height: 3, color: EsColor.gold.withValues(alpha: 0.55)),
                ],
              ),
            ),
            // Pie: usuario y cerrar sesión
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(EsMedida.radioCard),
                      border: Border.all(color: t.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [EsColor.gold, EsColor.goldLight]),
                          ),
                          child: Text(
                            Sesion.iniciales,
                            style: GoogleFonts.montserrat(
                                fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF121212)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Sesion.nombre.isEmpty ? 'Administrador' : Sesion.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: EsTexto.cuerpoFuerte(t.fg),
                              ),
                              Text(
                                Sesion.correo.isEmpty ? Sesion.rol : '${Sesion.rol} · ${Sesion.correo}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: EsTexto.pequeno(t.subtle),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: EsBotonBorde(
                      texto: 'Cerrar sesión',
                      icono: Icons.logout_rounded,
                      color: EsColor.danger,
                      onPressed: () {
                        Navigator.pop(context);
                        _cerrarSesion();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Título del macroproceso (Ventas, Compras e Inventario, Producción).
class _TituloMacroproceso extends StatelessWidget {
  const _TituloMacroproceso({required this.titulo, required this.icono, required this.activo});

  final String titulo;
  final IconData icono;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: EsColor.gold.withValues(alpha: activo ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, size: 17, color: EsColor.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: GoogleFonts.montserrat(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: activo ? t.goldTexto : t.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opción del menú lateral: la activa va en dorado con fondo suave y una franja (como la web).
class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.titulo,
    required this.icono,
    required this.activo,
    required this.onTap,
    this.compacto = false,
  });

  final String titulo;
  final IconData icono;
  final bool activo;
  final VoidCallback onTap;

  /// Subproceso (va dentro de un macroproceso).
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final color = activo ? t.goldTexto : t.fg.withValues(alpha: 0.78);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: activo ? EsColor.gold.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(EsMedida.radioBoton),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: compacto ? 42 : 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            // Franja dorada a la izquierda (sin radio: Material ya recorta las esquinas)
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: activo ? EsColor.gold : Colors.transparent, width: 3),
              ),
            ),
            child: Row(
              children: [
                Icon(icono, size: compacto ? 17 : 19, color: activo ? EsColor.gold : t.subtle),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titulo,
                    style: GoogleFonts.montserrat(
                      fontSize: compacto ? 13 : 13.5,
                      fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón de la barra inferior con el indicador dorado arriba.
class _ItemBarra extends StatelessWidget {
  const _ItemBarra({
    required this.etiqueta,
    required this.icono,
    required this.activo,
    required this.onTap,
  });

  final String etiqueta;
  final IconData icono;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final color = activo ? EsColor.gold : t.subtle;
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: activo ? 28 : 0,
            decoration: const BoxDecoration(
              color: EsColor.gold,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
            ),
          ),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
            decoration: BoxDecoration(
              color: activo ? EsColor.gold.withValues(alpha: 0.14) : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(icono, size: 21, color: color),
          ),
          const SizedBox(height: 3),
          Text(
            etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.montserrat(
              fontSize: 10.5,
              fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
              color: activo ? t.goldTexto : t.subtle,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
