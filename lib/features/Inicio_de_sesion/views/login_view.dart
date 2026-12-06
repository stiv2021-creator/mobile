import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/sesion/sesion.dart';
import '../../../core/tema/eslabon_tema.dart';
import '../../../core/widgets/es_widgets.dart';
import '../../../core/widgets/logo_eslabon.dart';
import '../../../main.dart';

/// Inicio de sesión de la app móvil.
/// Es la versión para celular del de la web: el logo de Eslabón se cose sobre el hilo
/// dorado del fondo y debajo va la tarjeta con el formulario. No hay landing: la app abre aquí.
class LoginView extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const LoginView({super.key, this.onLoginSuccess});

  /// La animación del logo sale una sola vez por cada vez que se abre la app.
  /// Si se cierra sesión y se vuelve aquí, el logo ya aparece completo.
  static bool _yaVisto = false;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _focoContrasena = FocusNode();

  bool _verContrasena = false;
  bool _cargando = false;
  late bool _mostrarFormulario;
  late final bool _animar;

  String? _errorCorreo;
  String? _errorContrasena;
  String? _errorGeneral;

  @override
  void initState() {
    super.initState();
    _animar = !LoginView._yaVisto;
    _mostrarFormulario = !_animar;
    LoginView._yaVisto = true;
  }

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    _focoContrasena.dispose();
    super.dispose();
  }

  // ---------- Validaciones (las mismas reglas de la web) ----------
  static final _formatoCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  String? _validarCorreo(String v) {
    final c = v.trim();
    if (c.isEmpty) return 'Escribe tu correo electrónico';
    if (c.length > 100) return 'El correo no puede tener más de 100 caracteres';
    if (!_formatoCorreo.hasMatch(c)) return 'Escribe un correo válido, por ejemplo nombre@gmail.com';
    return null;
  }

  String? _validarContrasena(String v) {
    if (v.isEmpty) return 'Escribe tu contraseña';
    if (v.length > 64) return 'La contraseña no puede tener más de 64 caracteres';
    return null;
  }

  Future<void> _ingresar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorGeneral = null;
      _errorCorreo = _validarCorreo(_correo.text);
      _errorContrasena = _validarContrasena(_contrasena.text);
    });
    if (_errorCorreo != null || _errorContrasena != null) return;

    setState(() => _cargando = true);
    // TODO(backend): llamar a POST /api/auth/login y guardar el token.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Sesion.iniciar(_correo.text);
    setState(() => _cargando = false);
    avisar(context, '¡Bienvenido, ${Sesion.nombre}!');
    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final ancho = MediaQuery.of(context).size.width;
    // Logo: 62 % del ancho del celular, entre 200 y 280 px
    final anchoLogo = (ancho * 0.62).clamp(200.0, 280.0).toDouble();

    return Scaffold(
      backgroundColor: t.bg,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Halo dorado suave (como la web)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.55),
                  radius: 0.9,
                  colors: [
                    EsColor.gold.withValues(alpha: t.dark ? 0.13 : 0.10),
                    EsColor.gold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // Hilo dorado que cruza la pantalla
          Positioned.fill(child: HiloFondo(dark: t.dark, animar: _animar)),
          // Franja dorada superior
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 4,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [EsColor.gold, EsColor.goldLight]),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 14, 0),
                    child: _BotonModo(dark: t.dark),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LogoEslabon(
                              ancho: anchoLogo,
                              animar: _animar,
                              alTerminar: () {
                                if (mounted && !_mostrarFormulario) {
                                  setState(() => _mostrarFormulario = true);
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            _Aparecer(
                              visible: _mostrarFormulario,
                              child: _chipTaller(t),
                            ),
                            const SizedBox(height: 18),
                            _Aparecer(
                              visible: _mostrarFormulario,
                              retraso: const Duration(milliseconds: 120),
                              child: _tarjeta(t),
                            ),
                            const SizedBox(height: 18),
                            _Aparecer(
                              visible: _mostrarFormulario,
                              retraso: const Duration(milliseconds: 260),
                              child: Text(
                                'Taller y Confecciones CDS · Medellín, Antioquia',
                                textAlign: TextAlign.center,
                                style: EsTexto.pequeno(t.subtle),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipTaller(EsTema t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: EsColor.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: EsColor.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 13, color: t.goldTexto),
          const SizedBox(width: 6),
          Text(
            'TALLER DE CONFECCIÓN',
            style: GoogleFonts.montserrat(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: t.goldTexto,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta(EsTema t) {
    return Container(
      decoration: BoxDecoration(
        color: t.dark
            ? const Color(0xFF181818).withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: t.dark ? 0.45 : 0.10),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3, color: EsColor.gold),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'SISTEMA DE GESTIÓN — ESLABÓN',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: t.subtle,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _Delimitador(),
                  const SizedBox(height: 16),
                  Text(
                    'Bienvenido de nuevo',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                        fontSize: 23, fontWeight: FontWeight.w800, color: t.fg),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Inicia sesión con tu correo y contraseña',
                    textAlign: TextAlign.center,
                    style: EsTexto.subtitulo(t.subtle),
                  ),
                  const SizedBox(height: 20),
                  if (_errorGeneral != null) ...[
                    EsAviso(
                      texto: _errorGeneral!,
                      color: EsColor.danger,
                      icono: Icons.error_outline_rounded,
                    ),
                    const SizedBox(height: 14),
                  ],
                  const EsEtiquetaCampo('Correo electrónico'),
                  TextField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    maxLength: 100,
                    autofillHints: const [AutofillHints.email],
                    style: EsTexto.cuerpo(t.fg).copyWith(fontSize: 14),
                    onChanged: (v) {
                      if (_errorCorreo != null) {
                        setState(() => _errorCorreo = _validarCorreo(v));
                      }
                    },
                    onSubmitted: (_) => _focoContrasena.requestFocus(),
                    decoration: esDecoracionCampo(
                      context,
                      hint: 'nombre@gmail.com',
                      icono: Icons.mail_outline_rounded,
                      error: _errorCorreo,
                    ).copyWith(counterText: ''),
                  ),
                  const SizedBox(height: 14),
                  const EsEtiquetaCampo('Contraseña'),
                  TextField(
                    controller: _contrasena,
                    focusNode: _focoContrasena,
                    obscureText: !_verContrasena,
                    textInputAction: TextInputAction.done,
                    maxLength: 64,
                    autofillHints: const [AutofillHints.password],
                    style: EsTexto.cuerpo(t.fg).copyWith(fontSize: 14),
                    onChanged: (_) {
                      if (_errorContrasena != null) {
                        setState(() => _errorContrasena = null);
                      }
                    },
                    onSubmitted: (_) => _ingresar(),
                    decoration: esDecoracionCampo(
                      context,
                      hint: '••••••••',
                      icono: Icons.lock_outline_rounded,
                      error: _errorContrasena,
                      sufijo: IconButton(
                        tooltip: _verContrasena ? 'Ocultar contraseña' : 'Ver contraseña',
                        icon: Icon(
                          _verContrasena
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 19,
                          color: t.subtle,
                        ),
                        onPressed: () =>
                            setState(() => _verContrasena = !_verContrasena),
                      ),
                    ).copyWith(counterText: ''),
                  ),
                  const SizedBox(height: 22),
                  EsBotonPrincipal(
                    texto: 'Iniciar Sesión',
                    icono: Icons.login_rounded,
                    cargando: _cargando,
                    onPressed: _ingresar,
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

/// Línea dorada con un rombo en el centro (delimitador de la tarjeta en la web).
class _Delimitador extends StatelessWidget {
  const _Delimitador();

  @override
  Widget build(BuildContext context) {
    Widget linea(bool izquierda) => Expanded(
          child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: izquierda
                    ? [EsColor.gold.withValues(alpha: 0), EsColor.gold]
                    : [EsColor.gold, EsColor.gold.withValues(alpha: 0)],
              ),
            ),
          ),
        );
    return Row(
      children: [
        linea(true),
        const SizedBox(width: 10),
        Transform.rotate(
          angle: 0.785398, // 45°
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [EsColor.gold, EsColor.goldLight]),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
        const SizedBox(width: 10),
        linea(false),
      ],
    );
  }
}

/// Botón sol / luna. Cambia el modo de TODA la app y queda guardado.
class _BotonModo extends StatelessWidget {
  const _BotonModo({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    return Tooltip(
      message: 'Cambiar modo',
      child: Material(
        color: t.cardBg,
        shape: CircleBorder(side: BorderSide(color: t.border)),
        elevation: 2,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context
              .read<ThemeProvider>()
              .setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              dark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: 19,
              color: dark ? EsColor.gold : const Color(0xFF333333),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aparece subiendo suavemente (como .au-aparecer de la web).
class _Aparecer extends StatelessWidget {
  const _Aparecer({
    required this.visible,
    required this.child,
    this.retraso = Duration.zero,
  });

  final bool visible;
  final Widget child;
  final Duration retraso;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(visible),
      tween: Tween(begin: 0, end: visible ? 1 : 0),
      duration: const Duration(milliseconds: 650) + retraso,
      curve: Interval(
        retraso.inMilliseconds / (650 + retraso.inMilliseconds),
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (_, v, hijo) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: hijo),
      ),
      child: child,
    );
  }
}
