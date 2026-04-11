import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/client_home_screen.dart';
import 'package:estetica_canina_m/presentation/screens/worker_home_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {

  bool _esCliente  = true;
  bool _cargando   = false;
  bool _verPass    = false;

  final _telCtrl  = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;

  static const _verdeCliente   = Color(0xFF00695C);
  static const _naranjaEstil   = Color(0xFFE65100);
  Color get _color => _esCliente ? _verdeCliente : _naranjaEstil;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 350));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _telCtrl.dispose(); _userCtrl.dispose(); _passCtrl.dispose();
    super.dispose();
  }

  void _cambiarModo(bool esCliente) {
    setState(() {
      _esCliente = esCliente;
      _telCtrl.clear(); _userCtrl.clear(); _passCtrl.clear();
    });
    _animCtrl.forward(from: 0);
  }

  // ─── Lógica de autenticación ────────────────────────────────────────────
  Future<void> _login() async {
    if (_esCliente && _telCtrl.text.trim().isEmpty) {
      _snack('Ingresa tu número de teléfono.'); return;
    }
    if (!_esCliente &&
        (_userCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty)) {
      _snack('Completa usuario y contraseña.'); return;
    }

    setState(() => _cargando = true);

    final api = ApiService();
    Map<String, dynamic> resp;
    try {
      resp = _esCliente
          ? await api.loginCliente(_telCtrl.text.trim())
          : await api.iniciarSesion(_userCtrl.text.trim(), _passCtrl.text);
    } catch (_) {
      if (mounted) setState(() => _cargando = false);
      _snack('Error de conexión. Verifica la red.', rojo: true); return;
    }

    if (!mounted) return;
    setState(() => _cargando = false);

    // ── ¿Hubo error? ──────────────────────────────────────────────────────
    // Django puede responder:
    //   { ok: false, error: "mensaje" }  →  error del servidor
    //   { error: "mensaje" }             →  error generado localmente en api_service
    final bool fallo = (resp['ok'] == false) || resp.containsKey('error');
    if (fallo) {
      // Mostramos el mensaje REAL que mandó Django (cuenta inactiva, no encontrado, etc.)
      final msg = resp['error']?.toString() ??
          'No se pudo completar el inicio de sesión.';
      _snack(msg, rojo: true); return;
    }

    // ── Login exitoso ─────────────────────────────────────────────────────
    final prefs = await SharedPreferences.getInstance();

    if (_esCliente) {
      final id = resp['cliente_id'] ?? resp['clave'];
      if (id == null) { _snack('Respuesta inesperada del servidor.', rojo: true); return; }
      await prefs.setString('cliente_id', id.toString());
      await prefs.setString('cliente_nombre', resp['nombre']?.toString() ?? '');
      await prefs.setString('user_type', 'cliente');

      if (!mounted) return;
      _snack('¡Bienvenido, ${resp['nombre'] ?? 'Cliente'}! 🐾', rojo: false);
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const ClientHomeScreen()));

    } else {
      // Verificar que sea estilista
      final dynamic rawPuesto = resp['puesto_id'] ?? resp['puesto'] ?? 0;
      final int puestoId = rawPuesto is int
          ? rawPuesto : int.tryParse(rawPuesto?.toString() ?? '0') ?? 0;
      final String rol = (resp['rol'] ?? '').toString().toLowerCase();
      final bool esEstilista =
          (puestoId == 1 || puestoId == 3) || rol == 'estilista';

      if (!esEstilista) {
        _snack('Acceso denegado: la app es exclusiva para Estilistas.',
            rojo: true); return;
      }

      final dynamic rawId = resp['empleado_id'] ?? resp['clave'] ??
          resp['id'] ?? resp['empleado'];
      final int empId = rawId is int
          ? rawId : int.tryParse(rawId?.toString() ?? '0') ?? 0;

      await prefs.setInt('empleado_id', empId);
      await prefs.setString('empleado_nombre', resp['nombre']?.toString() ?? 'Estilista');
      await prefs.setString('user_type', 'worker');

      if (!mounted) return;
      _snack('¡Bienvenido, ${resp['nombre'] ?? 'Estilista'}! ✂️', rojo: false);
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const WorkerHomeScreen()));
    }
  }

  void _snack(String msg, {bool rojo = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(rojo ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(msg,
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13))),
      ]),
      backgroundColor: rojo ? Colors.red.shade700 : _color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: Duration(seconds: rojo ? 4 : 2),
    ));
  }

  // ─── UI ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF5F7FA),
    body: SingleChildScrollView(
      child: Column(children: [
        _header(),
        const SizedBox(height: 28),
        _toggle(),
        const SizedBox(height: 32),
        _formulario(),
        const SizedBox(height: 36),
      ]),
    ),
  );

  Widget _header() => AnimatedContainer(
    duration: const Duration(milliseconds: 400),
    height: 280,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: _esCliente
            ? [const Color(0xFF00897B), const Color(0xFF004D40)]
            : [const Color(0xFFFF6D00), const Color(0xFFBF360C)],
      ),
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(48),
        bottomRight: Radius.circular(48),
      ),
      boxShadow: [BoxShadow(
        color: _color.withOpacity(0.35), blurRadius: 24,
        offset: const Offset(0, 8),
      )],
    ),
    child: Stack(children: [
      Positioned(top: -30, right: -30, child: _circulo(160)),
      Positioned(bottom: -20, left: -20, child: _circulo(120)),
      Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 48),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(
              _esCliente ? Icons.pets_rounded : Icons.content_cut_rounded,
              size: 64, color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text('SGEC Móvil', style: GoogleFonts.poppins(
              fontSize: 30, fontWeight: FontWeight.bold,
              color: Colors.white, letterSpacing: 0.5)),
          Text(
            _esCliente ? 'Portal del Cliente' : 'Portal del Estilista',
            style: GoogleFonts.poppins(fontSize: 15, color: Colors.white70)),
        ],
      )),
    ]),
  );

  Widget _circulo(double s) => Container(
    width: s, height: s,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withOpacity(0.06),
    ),
  );

  Widget _toggle() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07),
            blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        _toggleBtn('Soy Cliente', Icons.person_outline, true),
        _toggleBtn('Soy Estilista', Icons.content_cut_rounded, false),
      ]),
    ),
  );

  Widget _toggleBtn(String label, IconData icon, bool esCliente) {
    final activo = _esCliente == esCliente;
    final c = esCliente ? _verdeCliente : _naranjaEstil;
    return Expanded(
      child: GestureDetector(
        onTap: () => _cambiarModo(esCliente),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: activo ? c : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18,
                  color: activo ? Colors.white : Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(label, style: GoogleFonts.poppins(
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: activo ? Colors.white : Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formulario() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: FadeTransition(
      opacity: _fadeAnim,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _esCliente ? 'Ingresa tu teléfono' : 'Ingresa tus credenciales',
            style: GoogleFonts.poppins(fontSize: 17,
                fontWeight: FontWeight.w700, color: Colors.black87)),
          Text(
            _esCliente
                ? 'Usa el número registrado en la estética'
                : 'Credenciales otorgadas por tu empleador',
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 20),
          if (_esCliente)
            _campo(ctrl: _telCtrl, label: 'Número de teléfono',
                hint: 'Ej. 6641234567', icon: Icons.phone_android_rounded,
                tipo: TextInputType.phone)
          else ...[
            _campo(ctrl: _userCtrl, label: 'Usuario',
                hint: 'Tu nombre de usuario', icon: Icons.person_rounded),
            const SizedBox(height: 14),
            _campo(ctrl: _passCtrl, label: 'Contraseña',
                hint: '••••••••', icon: Icons.lock_rounded, esPass: true),
          ],
          const SizedBox(height: 28),
          _boton(),
          const SizedBox(height: 16),
          Center(child: Text(
            _esCliente
                ? '¿No tienes cuenta? Acércate a recepción.'
                : 'Credenciales otorgadas por administración.',
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          )),
        ],
      ),
    ),
  );

  Widget _campo({
    required TextEditingController ctrl,
    required String label, required String hint, required IconData icon,
    bool esPass = false, TextInputType tipo = TextInputType.text,
  }) => Container(
    decoration: BoxDecoration(
      color: Colors.white, borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
          blurRadius: 12, offset: const Offset(0, 4))],
    ),
    child: TextField(
      controller: ctrl,
      obscureText: esPass && !_verPass,
      keyboardType: tipo,
      style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
        hintText: hint,
        hintStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade400),
        prefixIcon: Icon(icon, color: _color, size: 22),
        suffixIcon: esPass ? IconButton(
          icon: Icon(_verPass
              ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: Colors.grey.shade400, size: 20),
          onPressed: () => setState(() => _verPass = !_verPass),
        ) : null,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        floatingLabelBehavior: FloatingLabelBehavior.never,
      ),
    ),
  );

  Widget _boton() => AnimatedContainer(
    duration: const Duration(milliseconds: 300),
    height: 56,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: _esCliente
            ? [const Color(0xFF00897B), const Color(0xFF004D40)]
            : [const Color(0xFFFF6D00), const Color(0xFFBF360C)],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(
          color: _color.withOpacity(0.40), blurRadius: 16,
          offset: const Offset(0, 6))],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _cargando ? null : _login,
        child: Center(
          child: _cargando
              ? const SizedBox(width: 24, height: 24,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.login_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text('Iniciar Sesión', style: GoogleFonts.poppins(
                      fontSize: 17, fontWeight: FontWeight.bold,
                      color: Colors.white, letterSpacing: 0.3)),
                ]),
        ),
      ),
    ),
  );
}
