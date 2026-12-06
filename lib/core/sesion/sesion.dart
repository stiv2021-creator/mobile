/// Usuario que inició sesión en la app.
///
/// Por ahora la sesión es local (datos de ejemplo). Cuando la app se conecte al backend
/// de FastAPI, aquí se guardan el token y el usuario que devuelve POST /api/auth/login.
class Sesion {
  Sesion._();

  static String nombre = '';
  static String correo = '';
  static String rol = 'Administrador';

  static bool get activa => correo.isNotEmpty;

  /// "daniel.cardona@gmail.com" → "Daniel Cardona"
  static void iniciar(String correoUsuario) {
    correo = correoUsuario.trim().toLowerCase();
    final local = correo.split('@').first;
    final partes = local
        .split(RegExp(r'[._\-0-9]+'))
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase() + p.substring(1))
        .toList();
    nombre = partes.isEmpty ? 'Administrador' : partes.take(2).join(' ');
  }

  static void cerrar() {
    nombre = '';
    correo = '';
  }

  static String get iniciales {
    final p = nombre.split(' ').where((x) => x.isNotEmpty).toList();
    if (p.isEmpty) return 'AD';
    if (p.length == 1) return p.first.substring(0, p.first.length >= 2 ? 2 : 1).toUpperCase();
    return (p[0][0] + p[1][0]).toUpperCase();
  }
}
