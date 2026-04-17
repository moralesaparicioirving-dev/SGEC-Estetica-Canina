import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'package:estetica_canina_m/presentation/screens/agendar_cita_screen.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PALETA CLIENTE
// ─────────────────────────────────────────────────────────────────────────────
const _pri    = Color(0xFF00695C);
const _priMid = Color(0xFF00897B);
const _priLt  = Color(0xFFE0F2F1);
const _acct   = Color(0xFF4DB6AC);

// Colores de estado de cita
Color _colorEstado(String estado) {
  final e = estado.toLowerCase();
  if (e.contains('pendiente'))    return const Color(0xFFFFA726);
  if (e.contains('confirmada'))   return const Color(0xFF42A5F5);
  if (e.contains('proceso'))      return const Color(0xFF26C6DA);
  if (e.contains('completada'))   return const Color(0xFF66BB6A);
  if (e.contains('cancelada'))    return const Color(0xFFEF5350);
  if (e.contains('reprogramada')) return const Color(0xFFAB47BC);
  if (e.contains('asisti'))       return const Color(0xFF78909C);
  return Colors.grey;
}

String _textoVacio(dynamic v, [String fallback = '—']) {
  if (v == null || v.toString().trim().isEmpty || v.toString() == 'null') {
    return fallback;
  }
  return v.toString();
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. CONTENEDOR PRINCIPAL
// ─────────────────────────────────────────────────────────────────────────────
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});
  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int    _idx    = 0;
  String _nombre = 'Cliente';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final n = p.getString('cliente_nombre') ?? 'Cliente';
      if (mounted) setState(() => _nombre = n);
    });
  }

  static const _screens = [
    _MisMascotasView(),
    _CatalogoView(),
    _CitasView(),
    _PerfilView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      // AppBar con gradiente
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_pri, _priMid],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.pets_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('¡Hola, $_nombre!',
                            style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        Text('SGEC · Portal Cliente',
                            style: GoogleFonts.poppins(
                                fontSize: 11, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _screens[_idx],
      // FAB solo en Citas
      floatingActionButton: _idx == 2
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AgendarCitaScreen()),
                );
                if (ok == true && mounted) setState(() {});
              },
              backgroundColor: _pri,
              elevation: 4,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text('Solicitar Cita',
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
      bottomNavigationBar: _navBar(),
    );
  }

  Widget _navBar() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, -3)),
      ],
    ),
    child: BottomNavigationBar(
      currentIndex: _idx,
      onTap: (i) => setState(() => _idx = i),
      selectedItemColor: _pri,
      unselectedItemColor: Colors.grey.shade400,
      backgroundColor: Colors.transparent,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle:
          GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11),
      unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.pets_rounded), label: 'Mascotas'),
        BottomNavigationBarItem(
            icon: Icon(Icons.auto_awesome_rounded), label: 'Catálogo'),
        BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_rounded), label: 'Citas'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded), label: 'Perfil'),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. TAB MASCOTAS
// ─────────────────────────────────────────────────────────────────────────────
class _MisMascotasView extends StatefulWidget {
  const _MisMascotasView();
  @override
  State<_MisMascotasView> createState() => _MisMascotasViewState();
}

class _MisMascotasViewState extends State<_MisMascotasView> {
  final _api = ApiService();
  List<Map<String, dynamic>> _mascotas = [];
  bool _loading = true;
  final Map<int, String> _fotosLocales = {};

  @override
  void initState() { super.initState(); _cargar(); }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    // Aquí descargas tus mascotas de la base de datos
    final data = await _api.obtenerMisMascotas(); 
    
    if (mounted) {
      setState(() {
        _mascotas = data;
        _loading = false;
      });

      // 🌟 1. Extraemos solo los IDs de las mascotas que acabamos de descargar
      final ids = _mascotas
          .map<int>((m) => m['clave'] is int ? m['clave'] as int : int.tryParse(m['clave'].toString()) ?? 0)
          .where((id) => id != 0)
          .toList();
      
      // 🌟 2. Mandamos a llamar la función para que cargue las fotos de esos IDs
      _cargarFotosGuardadas(ids);
    }
  }

  String _edad(String? f) {
    if (f == null || f.isEmpty) return 'No registrada';
    try {
      final n = DateTime.parse(f);
      final h = DateTime.now();
      int e = h.year - n.year;
      if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
      if (e <= 0) {
        int m = h.month - n.month + (h.year - n.year) * 12;
        if (h.day < n.day) m--;
        return m > 0 ? '$m meses' : 'Recién nacido';
      }
      return '$e años';
    } catch (_) { return 'Desconocida'; }
  }

  Future<void> _elegirFoto(int mascotaId) async {
    // ── Diálogo de selección de fuente ──────────────────────────────────────
    final ImageSource? fuente = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Foto de perfil',
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              Text('Elige el origen de la foto',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Colors.grey.shade600)),
              const SizedBox(height: 18),
              // Opción: Cámara
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                tileColor: _priLt.withOpacity(0.5),
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                      color: _pri, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: 22),
                ),
                title: Text('Tomar foto',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Usar la cámara del dispositivo',
                    style: GoogleFonts.poppins(fontSize: 11)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: Colors.grey),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              const SizedBox(height: 10),
              // Opción: Galería
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                tileColor: Colors.grey.shade100,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                      color: Colors.indigo.shade400,
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.photo_library_rounded,
                      color: Colors.white, size: 22),
                ),
                title: Text('Elegir de galería',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Seleccionar desde tus fotos',
                    style: GoogleFonts.poppins(fontSize: 11)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: Colors.grey),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );

    if (fuente == null) return; // El usuario canceló

    final picked = await ImagePicker()
        .pickImage(source: fuente, imageQuality: 80);

    if (picked == null) return;

    // 1. Obtenemos la carpeta permanente del teléfono
    final directorio = await getApplicationDocumentsDirectory();

    // 2. Armamos un nombre de archivo único para esta mascota
    final extension = p.extension(picked.path);
    final nombreArchivo = 'foto_mascota_$mascotaId$extension';
    final rutaFinal = p.join(directorio.path, nombreArchivo);

    // 3. Copiamos la foto temporal a la carpeta permanente
    final imagenPermanente = await File(picked.path).copy(rutaFinal);

    // 4. Guardamos la ruta en SharedPreferences para que no se olvide
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('path_mascota_$mascotaId', imagenPermanente.path);

    // 5. Actualizamos el mapa y la pantalla
    setState(() => _fotosLocales[mascotaId] = imagenPermanente.path);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(fuente == ImageSource.camera
              ? 'Foto tomada y guardada correctamente.'
              : 'Foto guardada correctamente.',
              style: GoogleFonts.poppins(fontSize: 13)),
        ]),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  Future<void> _cargarFotosGuardadas(List<int> idsMascotas) async {
    final prefs = await SharedPreferences.getInstance();
    
    for (var id in idsMascotas) {
      final ruta = prefs.getString('path_mascota_$id');
      
      // Si la ruta existe y el archivo sigue ahí, lo agregamos al mapa
      if (ruta != null && File(ruta).existsSync()) {
        setState(() {
          _fotosLocales[id] = ruta;
        });
      }
    }
  }

  Widget _avatar(int id) {
    final path = _fotosLocales[id];
    return GestureDetector(
      onTap: () => _elegirFoto(id),
      child: Stack(children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: _priLt,
          backgroundImage: path != null ? FileImage(File(path)) : null,
          child: path == null
              ? const Icon(Icons.pets_rounded, size: 34, color: _pri)
              : null,
        ),
        Positioned(
          bottom: 0, right: 0,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _pri, shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.camera_alt_rounded, size: 12,
                color: Colors.white),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _pri))
          : RefreshIndicator(
              onRefresh: _cargar, color: _pri,
              child: _mascotas.isEmpty
                  ? _Vacio(
                      icon: Icons.pets_rounded,
                      msg: 'Sin mascotas registradas',
                      sub: 'Agrega tu primera mascota 🐾',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: _mascotas.length,
                      itemBuilder: (_, i) {
                        final m = _mascotas[i];
                        final id = m['clave'] as int? ?? 0;
                        return _TarjetaMascota(
                          mascota: m,
                          edad: _edad(m['fechaNac']),
                          avatar: _avatar(id),
                          api: _api,
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (ctx) => Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: const _FormNuevaMascota(),
          ),
        ).then((v) { if (v == true) _cargar(); }),
        backgroundColor: _pri,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Agregar Mascota',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Tarjeta de mascota ───────────────────────────────────────────────────────
class _TarjetaMascota extends StatefulWidget {
  final Map<String, dynamic> mascota;
  final String edad;
  final Widget avatar;
  final ApiService api;
  const _TarjetaMascota({
    required this.mascota, required this.edad,
    required this.avatar, required this.api,
  });
  @override
  State<_TarjetaMascota> createState() => _TarjetaMascotaState();
}

class _TarjetaMascotaState extends State<_TarjetaMascota> {
  bool _expanded = false;
  Map<String, dynamic>? _ultimoSvc;
  bool _loadingSvc = false;

  Future<void> _cargarUltimoSvc() async {
    if (_ultimoSvc != null || _loadingSvc) return;
    setState(() => _loadingSvc = true);
    final id = widget.mascota['clave'] as int? ?? 0;
    final res = await widget.api.obtenerUltimoServicioMascota(id);
    if (mounted) setState(() { _ultimoSvc = res; _loadingSvc = false; });
  }

  @override
  Widget build(BuildContext context) {
    final m      = widget.mascota;
    final nombre = m['nombre'] ?? 'Sin nombre';
    final raza   = _textoVacio(m['raza_nombre'], 'Mestizo');
    final sexo   = _textoVacio(m['sexo'], 'No especificado');
    final obs    = _textoVacio(m['observaciones'],
        'Sin alergias o preferencias registradas.');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: _pri.withOpacity(0.08),
              blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: [
        // ── Cabecera ──
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              widget.avatar,
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.bold,
                      color: _pri)),
                  const SizedBox(height: 4),
                  _chip(Icons.category_rounded, raza),
                  const SizedBox(height: 2),
                  _chip(Icons.cake_rounded, 'Edad: ${widget.edad}'),
                  _chip(Icons.male_rounded, 'Sexo: $sexo'),
                  const SizedBox(height: 6),
                  const Divider(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 14, color: Colors.orange),
                    const SizedBox(width: 4),
                    Expanded(child: Text(obs,
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: Colors.grey.shade600))),
                  ]),
                ],
              )),
            ],
          ),
        ),

        // ── Botón último servicio ──
        InkWell(
          onTap: () {
            setState(() => _expanded = !_expanded);
            if (_expanded) _cargarUltimoSvc();
          },
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(20)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
            decoration: BoxDecoration(
              color: _priLt.withOpacity(0.6),
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: _pri, size: 20,
                ),
                const SizedBox(width: 6),
                Text('Último servicio',
                    style: GoogleFonts.poppins(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: _pri)),
              ],
            ),
          ),
        ),

        // ── Panel expandible ──
        if (_expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: _loadingSvc
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                        child: CircularProgressIndicator(color: _pri)))
                : _ultimoSvc == null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline_rounded,
                                size: 16, color: Colors.grey.shade400),
                            const SizedBox(width: 6),
                            Text('Sin servicios previos registrados.',
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: Colors.grey.shade500)),
                          ],
                        ),
                      )
                    : _PanelUltimoSvc(data: _ultimoSvc!),
          ),
      ]),
    );
  }

  Widget _chip(IconData ic, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Row(children: [
      Icon(ic, size: 13, color: _acct),
      const SizedBox(width: 4),
      Text(label, style: GoogleFonts.poppins(
          fontSize: 12, color: Colors.grey.shade700)),
    ]),
  );
}

class _PanelUltimoSvc extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PanelUltimoSvc({required this.data});

  @override
  Widget build(BuildContext context) {
    final fecha     = _textoVacio(data['fecha']);
    final hora      = _textoVacio(data['hora']);
    final estado    = _textoVacio(data['estado']);
    final obs       = _textoVacio(data['observaciones'], 'Sin observaciones.');
    final pelo      = _textoVacio(data['condicion_pelo']);
    final piel      = _textoVacio(data['condicion_piel']);
    final servicios = (data['servicios'] as List?)?.join(', ')
        ?? _textoVacio(null);
    final color     = _colorEstado(estado);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _priLt.withOpacity(0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _pri.withOpacity(0.12)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Estado badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Text(estado, style: GoogleFonts.poppins(
              fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ),
        const SizedBox(height: 10),
        _fila(Icons.calendar_today_rounded, 'Fecha', '$fecha  ·  $hora'),
        _fila(Icons.cleaning_services_rounded, 'Servicios', servicios),
        _fila(Icons.content_cut_rounded, 'Condición pelo', pelo),
        _fila(Icons.water_drop_rounded, 'Condición piel', piel),
        _fila(Icons.sticky_note_2_rounded, 'Observaciones', obs),
      ]),
    );
  }

  Widget _fila(IconData ic, String label, String val) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(ic, size: 14, color: _pri),
      const SizedBox(width: 7),
      Expanded(child: RichText(text: TextSpan(children: [
        TextSpan(text: '$label: ', style: GoogleFonts.poppins(
            fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
        TextSpan(text: val, style: GoogleFonts.poppins(
            fontSize: 12, color: Colors.grey.shade700)),
      ]))),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. TAB CATÁLOGO
// ─────────────────────────────────────────────────────────────────────────────
class _CatalogoView extends StatefulWidget {
  const _CatalogoView();
  @override
  State<_CatalogoView> createState() => _CatalogoViewState();
}

class _CatalogoViewState extends State<_CatalogoView> {
  final _api = ApiService();
  List<dynamic> _servicios = [];
  bool _loading = true;
  String _cat = 'Todos';

  final _tiempos = const {
    'Baño básico': '30-45', 'Baño medicado': '45-60',
    'Corte de pelo básico': '30-45', 'Corte de pelo especializado': '45-90',
    'Cepillado y desenredado': '20-40', 'Corte de uñas': '5-10',
    'Limpieza de oídos': '5-10', 'Limpieza dental': '10-20',
    'Desparasitación externa': '5-10', 'Desparasitación interna': '2-5',
    'Tratamiento de piel': '30-45', 'Spa canino': '60-90',
    'Perfume y accesorios': '2-5', 'Baño antipulgas': '45-60',
    'Baño y corte completo': '90-120',
  };

  final _categorias = const {
    'Baño básico': 'Baños', 'Baño medicado': 'Baños',
    'Baño antipulgas': 'Baños', 'Baño y corte completo': 'Baños',
    'Corte de pelo básico': 'Estética', 'Corte de pelo especializado': 'Estética',
    'Cepillado y desenredado': 'Estética', 'Perfume y accesorios': 'Estética',
    'Corte de uñas': 'Higiene', 'Limpieza de oídos': 'Higiene',
    'Limpieza dental': 'Higiene',
    'Tratamiento de piel': 'Salud', 'Spa canino': 'Salud',
    'Desparasitación externa': 'Salud', 'Desparasitación interna': 'Salud',
  };

  final _listaCats = const ['Todos', 'Baños', 'Estética', 'Higiene', 'Salud'];

  final _catIcons = const {
    'Todos': Icons.apps_rounded,
    'Baños': Icons.shower_rounded,
    'Estética': Icons.content_cut_rounded,
    'Higiene': Icons.cleaning_services_rounded,
    'Salud': Icons.favorite_rounded,
  };

  @override
  void initState() {
    super.initState();
    _api.obtenerServicios().then((s) {
      if (mounted) setState(() { _servicios = s; _loading = false; });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _pri));
    }

    final filtrados = _servicios.where((s) {
      if (_cat == 'Todos') return true;
      return (_categorias[s['nombre'] ?? ''] ?? 'Otros') == _cat;
    }).toList();

    return Column(children: [
      // ── Chips de categoría ──
      Container(
        height: 62,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _listaCats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final c = _listaCats[i];
            final sel = _cat == c;
            return GestureDetector(
              onTap: () => setState(() => _cat = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? _pri : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: sel ? _pri : Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(_catIcons[c] ?? Icons.star, size: 15,
                      color: sel ? Colors.white : Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(c, style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : Colors.grey.shade700)),
                ]),
              ),
            );
          },
        ),
      ),

      // ── Lista de servicios ──
      Expanded(
        child: filtrados.isEmpty
            ? _Vacio(
                icon: Icons.search_off_rounded,
                msg: 'Sin servicios en esta categoría',
                sub: '',
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                itemCount: filtrados.length,
                itemBuilder: (_, i) {
                  final s = filtrados[i];
                  final nombre  = s['nombre'] ?? '';
                  final desc    = _textoVacio(s['descripcion'],
                      'Sin descripción detallada.');
                  final duracion = _tiempos[nombre] ?? 'Variable';
                  final precio  = s['precio']?.toString() ?? '0';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: _priLt, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.pets_rounded, color: _pri, size: 20),
                      ),
                      title: Text(nombre, style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text('\$$precio MXN',
                          style: GoogleFonts.poppins(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: Colors.green.shade700)),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(height: 8),
                        Text('Descripción', style: GoogleFonts.poppins(
                            fontSize: 12, fontWeight: FontWeight.bold,
                            color: Colors.black87)),
                        const SizedBox(height: 4),
                        Text(desc, style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.grey.shade700)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(children: [
                            const Icon(Icons.timer_rounded,
                                size: 16, color: Colors.orange),
                            const SizedBox(width: 6),
                            Text('Duración estimada: $duracion min',
                                style: GoogleFonts.poppins(
                                    fontSize: 12, fontWeight: FontWeight.w500,
                                    color: Colors.orange.shade800)),
                          ]),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. TAB CITAS
// ─────────────────────────────────────────────────────────────────────────────
class _CitasView extends StatelessWidget {
  const _CitasView();
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          color: Colors.white,
          child: TabBar(
            labelColor: _pri,
            unselectedLabelColor: Colors.grey.shade500,
            indicatorColor: _pri,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: GoogleFonts.poppins(fontSize: 13),
            tabs: const [
              Tab(icon: Icon(Icons.upcoming_rounded, size: 18),
                  text: 'Próximas'),
              Tab(icon: Icon(Icons.history_rounded, size: 18),
                  text: 'Historial'),
            ],
          ),
        ),
      ),
      body: const TabBarView(children: [
        _ListaCitas(soloPendientes: true),
        _HistorialCitasView(),
      ]),
    ),
  );
}

// ── Próximas ─────────────────────────────────────────────────────────────────
class _ListaCitas extends StatefulWidget {
  final bool soloPendientes;
  const _ListaCitas({required this.soloPendientes});
  @override
  State<_ListaCitas> createState() => _ListaCitasState();
}

class _ListaCitasState extends State<_ListaCitas> {
  List<dynamic> _citas = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('cliente_id')
          ?? prefs.getString('user_id')
          ?? prefs.getInt('id')?.toString();
      if (id == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await ApiService().obtenerCitasCliente(id);
      if (mounted) {
        setState(() {
          _citas = data.where((c) {
            final e = (c['estado'] ?? '').toString().toLowerCase();
            final proxima = e.contains('pendiente') ||
                e.contains('aprobada') || e.contains('confirmada');
            return widget.soloPendientes ? proxima : !proxima;
          }).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _citas = []; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _pri));
    }
    if (_citas.isEmpty) {
      return _Vacio(
        icon: Icons.event_available_rounded,
        msg: 'Sin citas próximas',
        sub: 'Solicita una cita con el botón +',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetch, color: _pri,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: _citas.length,
        itemBuilder: (_, i) => _TarjetaCita(cita: _citas[i]),
      ),
    );
  }
}

// ── Historial con filtros ─────────────────────────────────────────────────────
class _HistorialCitasView extends StatefulWidget {
  const _HistorialCitasView();
  @override
  State<_HistorialCitasView> createState() => _HistorialCitasViewState();
}

class _HistorialCitasViewState extends State<_HistorialCitasView> {
  List<dynamic> _todas = [];
  List<dynamic> _filtradas = [];
  bool _loading = true;
  DateTime? _fechaFiltro;
  String?   _mascotaFiltro;
  List<String> _mascotas = [];

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('cliente_id')
          ?? prefs.getString('user_id')
          ?? prefs.getInt('id')?.toString();
      if (id == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await ApiService().obtenerCitasCliente(id);
      final hist = data.where((c) {
        final e = (c['estado'] ?? '').toString().toLowerCase();
        return !(e.contains('pendiente') ||
            e.contains('aprobada') || e.contains('confirmada'));
      }).toList();

      final nombres = hist
          .map((c) => (c['mascota_nombre'] ?? '').toString())
          .toSet().toList()..sort();

      if (mounted) {
        setState(() {
          _todas = hist;
          _filtradas = hist;
          _mascotas = nombres;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _todas = []; _filtradas = []; _loading = false; });
    }
  }

  void _aplicar() {
    setState(() {
      _filtradas = _todas.where((c) {
        bool f = true, m = true;
        if (_fechaFiltro != null) {
          try {
            final d = DateTime.parse(c['fecha']?.toString() ?? '');
            f = d.year == _fechaFiltro!.year &&
                d.month == _fechaFiltro!.month &&
                d.day == _fechaFiltro!.day;
          } catch (_) { f = false; }
        }
        if (_mascotaFiltro != null && _mascotaFiltro!.isNotEmpty) {
          m = (c['mascota_nombre'] ?? '')
              .toString().toLowerCase()
              .contains(_mascotaFiltro!.toLowerCase());
        }
        return f && m;
      }).toList();
    });
  }

  void _limpiar() => setState(() {
    _fechaFiltro = null; _mascotaFiltro = null; _filtradas = _todas;
  });

  Future<void> _elegirFecha() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _fechaFiltro ?? DateTime.now(),
      firstDate: DateTime(2020), lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: _pri)),
        child: child!,
      ),
    );
    if (p != null) { setState(() => _fechaFiltro = p); _aplicar(); }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _pri));

    return Column(children: [
      // ── Barra de filtros ──
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          // Fecha
          Expanded(
            child: GestureDetector(
              onTap: _elegirFecha,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: _fechaFiltro != null ? _priLt : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _fechaFiltro != null ? _pri : Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(Icons.calendar_today_rounded, size: 15,
                      color: _fechaFiltro != null ? _pri : Colors.grey.shade500),
                  const SizedBox(width: 6),
                  Expanded(child: Text(
                    _fechaFiltro != null
                        ? DateFormat('dd/MM/yy').format(_fechaFiltro!)
                        : 'Fecha',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: _fechaFiltro != null ? _pri : Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  )),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Mascota
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _mascotaFiltro != null ? _priLt : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _mascotaFiltro != null ? _pri : Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _mascotaFiltro,
                  isDense: true,
                  isExpanded: true,
                  icon: const Icon(Icons.arrow_drop_down_rounded, color: _pri),
                  hint: Row(children: [
                    Icon(Icons.pets_rounded, size: 15,
                        color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text('Mascota', style: GoogleFonts.poppins(
                        fontSize: 12, color: Colors.grey.shade600)),
                  ]),
                  items: _mascotas.map((n) => DropdownMenuItem(
                      value: n,
                      child: Text(n, style: GoogleFonts.poppins(fontSize: 12)))
                  ).toList(),
                  onChanged: (v) { setState(() => _mascotaFiltro = v); _aplicar(); },
                ),
              ),
            ),
          ),
          if (_fechaFiltro != null || _mascotaFiltro != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: _limpiar,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle),
                child: Icon(Icons.clear_rounded,
                    size: 16, color: Colors.red.shade400),
              ),
            ),
          ],
        ]),
      ),

      // ── Lista ──
      Expanded(
        child: _filtradas.isEmpty
            ? _Vacio(
                icon: _todas.isEmpty
                    ? Icons.history_rounded
                    : Icons.search_off_rounded,
                msg: _todas.isEmpty
                    ? 'Tu historial está vacío'
                    : 'Sin resultados',
                sub: _todas.isEmpty
                    ? 'Tus citas completadas aparecerán aquí'
                    : 'Prueba con otros filtros',
              )
            : RefreshIndicator(
                onRefresh: _fetch, color: _pri,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  itemCount: _filtradas.length,
                  itemBuilder: (_, i) => _TarjetaCita(cita: _filtradas[i]),
                ),
              ),
      ),
    ]);
  }
}

// ── Tarjeta de cita ───────────────────────────────────────────────────────────
class _TarjetaCita extends StatelessWidget {
  final dynamic cita;
  const _TarjetaCita({required this.cita});

  @override
  Widget build(BuildContext context) {
    final mascota  = _textoVacio(cita['mascota_nombre'], 'Mascota');
    final fecha    = _textoVacio(cita['fecha'], 'Sin fecha');
    final hora     = _textoVacio(cita['hora'], '--:--');
    final estado   = _textoVacio(cita['estado'], 'Pendiente');
    final total    = _textoVacio(cita['total'], '0.00');
    final estilista = _textoVacio(cita['empleado_nombre'], 'Por asignar');
    final observaciones = (cita['observaciones'] ?? '').toString().trim();
    final color    = _colorEstado(estado);

    final srvList = (cita['servicios'] as List? ?? []);
    final servicios = srvList.isNotEmpty
        ? srvList.map((s) => s['servicio_nombre']?.toString() ?? '').join(', ')
        : 'Sin especificar';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.12),
              blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: [
        // ── Header con color de estado ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.16), shape: BoxShape.circle),
              child: Icon(Icons.pets_rounded, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(mascota, style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.bold,
                color: Colors.black87))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(20)),
              child: Text(estado, style: GoogleFonts.poppins(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: Colors.white)),
            ),
          ]),
        ),

        // ── Cuerpo ──
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _ico(Icons.schedule_rounded),
              const SizedBox(width: 6),
              Text('$fecha  ·  $hora', style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey.shade700)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _ico(Icons.person_rounded),
              const SizedBox(width: 6),
              Text('Estilista: $estilista', style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey.shade700)),
            ]),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _ico(Icons.cleaning_services_rounded),
              const SizedBox(width: 6),
              Expanded(child: Text('Servicios: $servicios',
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: Colors.grey.shade700))),
            ]),
            const SizedBox(height: 12),
            // ── Observación del estilista (solo si existe) ──
            if (observaciones.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.sticky_note_2_rounded,
                        size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nota del estilista:',
                              style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.brown.shade700)),
                          const SizedBox(height: 2),
                          Text(observaciones,
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.brown.shade600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _priLt.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total a pagar:', style: GoogleFonts.poppins(
                      fontSize: 13, fontWeight: FontWeight.w500)),
                  Text('\$$total MXN', style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.bold, color: _pri)),
                ],
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _ico(IconData ic) =>
      Icon(ic, size: 15, color: Colors.grey.shade500);
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. TAB PERFIL
// ─────────────────────────────────────────────────────────────────────────────
class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (_, snap) {
        final nombre = snap.data?.getString('cliente_nombre') ?? 'Cliente';
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Avatar decorativo ──
            Center(child: Column(children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [_pri, _priMid]),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _pri.withOpacity(0.3),
                      blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: const Icon(Icons.person_rounded,
                    size: 52, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(nombre, style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.bold,
                  color: Colors.black87)),
              Text('Cliente registrado', style: GoogleFonts.poppins(
                  fontSize: 12, color: Colors.grey.shade600)),
            ])),
            const SizedBox(height: 30),

            // ── Opciones ──
            _opcion(
              context,
              icon: Icons.receipt_long_rounded,
              label: 'Historial de Pagos',
              sub: 'Consulta tus recibos y facturas',
              color: _pri,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const _PantallaHistorialPagos())),
            ),
            const Divider(height: 24),
            _opcion(
              context,
              icon: Icons.location_on_rounded,
              label: 'Nuestra Ubicación',
              sub: 'Av. de las Limas, Tijuana, B.C.',
              color: Colors.teal.shade600,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const _PantallaUbicacion())),
            ),
            const Divider(height: 24),
            _opcion(
              context,
              icon: Icons.logout_rounded,
              label: 'Cerrar Sesión',
              sub: 'Salir de tu cuenta',
              color: Colors.red.shade400,
              onTap: () async {
                final p = await SharedPreferences.getInstance();
                await p.clear();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (r) => false,
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _opcion(BuildContext ctx, {
    required IconData icon, required String label, required String sub,
    required Color color, required VoidCallback onTap,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, color: color, size: 24),
    ),
    title: Text(label, style: GoogleFonts.poppins(
        fontSize: 15, fontWeight: FontWeight.w600, color: color)),
    subtitle: Text(sub, style: GoogleFonts.poppins(
        fontSize: 11, color: Colors.grey.shade500)),
    trailing: const Icon(Icons.arrow_forward_ios_rounded,
        size: 14, color: Colors.grey),
    onTap: onTap,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// PANTALLA HISTORIAL DE PAGOS
// ─────────────────────────────────────────────────────────────────────────────
class _PantallaHistorialPagos extends StatefulWidget {
  const _PantallaHistorialPagos();
  @override
  State<_PantallaHistorialPagos> createState() =>
      _PantallaHistorialPagosState();
}

class _PantallaHistorialPagosState extends State<_PantallaHistorialPagos> {
  final _api = ApiService();
  List<Map<String, dynamic>> _pagos = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _cargar(); }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final data = await _api.obtenerHistorialPagos();
    if (mounted) setState(() { _pagos = data; _loading = false; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4FAF9),
    appBar: AppBar(
      flexibleSpace: Container(decoration: const BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [_pri, _priMid]),
      )),
      iconTheme: const IconThemeData(color: Colors.white),
      title: Text('Historial de Pagos', style: GoogleFonts.poppins(
          color: Colors.white, fontWeight: FontWeight.bold)),
      centerTitle: true,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _cargar, tooltip: 'Actualizar'),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: _pri))
        : _pagos.isEmpty
            ? _Vacio(icon: Icons.receipt_long_rounded,
                msg: 'Sin pagos registrados',
                sub: 'Tus recibos aparecerán aquí')
            : RefreshIndicator(
                onRefresh: _cargar, color: _pri,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pagos.length,
                  itemBuilder: (_, i) => _TarjetaPago(pago: _pagos[i]),
                ),
              ),
  );
}

class _TarjetaPago extends StatelessWidget {
  final Map<String, dynamic> pago;
  const _TarjetaPago({required this.pago});

  @override
  Widget build(BuildContext context) {
    final recibo   = pago['clave']?.toString() ?? '-';
    final fechaRaw = pago['fecha_pago']?.toString() ?? '';
    String fecha   = fechaRaw;
    try {
      fecha = DateFormat('dd/MM/yyyy  HH:mm').format(DateTime.parse(fechaRaw));
    } catch (_) {}
    final monto    = pago['monto_total']?.toString() ?? '0.00';
    final tipoPago = _textoVacio(pago['tipo_pago']);
    final mascota  = _textoVacio(pago['mascota_nombre']);
    final servicios = (pago['servicios_detalle'] as List?) ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: _pri.withOpacity(0.07),
            blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Encabezado ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: _priLt, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.receipt_rounded, color: _pri, size: 22),
                ),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Recibo #$recibo', style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.bold, color: _pri)),
                  Text(fecha, style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.grey.shade600)),
                ]),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('\$$monto', style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold,
                    color: Colors.green.shade700)),
                Text('MXN', style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.grey.shade500)),
              ]),
            ],
          ),
          const Divider(height: 18),

          // ── Info ──
          Row(children: [
            const Icon(Icons.pets_rounded, size: 15, color: Colors.grey),
            const SizedBox(width: 6),
            Text('Mascota: $mascota',
                style: GoogleFonts.poppins(fontSize: 13)),
          ]),
          const SizedBox(height: 5),
          Row(children: [
            _iconoPago(tipoPago),
            const SizedBox(width: 6),
            Text('Método: $tipoPago',
                style: GoogleFonts.poppins(fontSize: 13)),
          ]),

          // ── Servicios ──
          if (servicios.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Servicios incluidos:', style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.bold,
                      color: Colors.black87)),
                  const SizedBox(height: 8),
                  ...servicios.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 14, color: _pri),
                          const SizedBox(width: 6),
                          Text(s['nombre']?.toString() ?? '',
                              style: GoogleFonts.poppins(fontSize: 12)),
                        ]),
                        Text('\$${s['precio_aplicado']?.toString() ?? '0'}',
                            style: GoogleFonts.poppins(
                                fontSize: 12, fontWeight: FontWeight.w600,
                                color: Colors.green.shade700)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _iconoPago(String m) {
    final ml = m.toLowerCase();
    if (ml.contains('efectivo'))
      return const Icon(Icons.payments_rounded, size: 15, color: Colors.green);
    if (ml.contains('débito') || ml.contains('debito'))
      return const Icon(Icons.credit_card_rounded, size: 15, color: Colors.blue);
    if (ml.contains('crédito') || ml.contains('credito'))
      return Icon(Icons.credit_score_rounded, size: 15,
          color: Colors.purple.shade400);
    if (ml.contains('transferencia'))
      return const Icon(Icons.swap_horiz_rounded, size: 15, color: Colors.teal);
    return const Icon(Icons.payment_rounded, size: 15, color: Colors.grey);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FORMULARIO NUEVA MASCOTA
// ─────────────────────────────────────────────────────────────────────────────
class _FormNuevaMascota extends StatefulWidget {
  const _FormNuevaMascota();
  @override
  State<_FormNuevaMascota> createState() => _FormNuevaMascotaState();
}

class _FormNuevaMascotaState extends State<_FormNuevaMascota> {
  final _formKey   = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _obsCtrl    = TextEditingController();
  String? _fechaNac, _sexo;
  int?    _razaId;
  List<dynamic> _razas = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    ApiService().obtenerRazas().then(
        (r) => setState(() => _razas = r));
  }

  @override
  void dispose() {
    _nombreCtrl.dispose(); _obsCtrl.dispose(); super.dispose();
  }

  Future<void> _elegirFecha() async {
    final p = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000), lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: _pri)),
        child: child!,
      ),
    );
    if (p != null) setState(() => _fechaNac =
        '${p.year}-${p.month.toString().padLeft(2, '0')}'
        '-${p.day.toString().padLeft(2, '0')}');
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_razaId == null || _fechaNac == null || _sexo == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Completa todos los campos obligatorios.'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final idStr = prefs.getString('cliente_id')
          ?? prefs.getString('user_id')
          ?? prefs.getInt('cliente_id')?.toString();
      if (idStr == null) throw Exception('Error de sesión.');

      final resp = await ApiService().crearMascota({
        'nombre': _nombreCtrl.text.trim(),
        'fechaNac': _fechaNac,
        'sexo': _sexo,
        'observaciones': _obsCtrl.text.trim(),
        'cliente_id': int.parse(idStr),
        'raza_id': _razaId,
        'estado_id': 1,
      });
      if (resp['ok'] == true) {
        if (mounted) Navigator.pop(context, true);
      } else {
        throw Exception(resp['error'] ?? 'Error desconocido');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $e'), backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label, IconData ic) => InputDecoration(
    labelText: label,
    labelStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
    prefixIcon: Icon(ic, color: _pri, size: 20),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _pri, width: 1.5)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300)),
    fillColor: Colors.grey.shade50, filled: true,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle bar
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Row(children: [
            Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: _priLt, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.pets_rounded, color: _pri, size: 22)),
            const SizedBox(width: 10),
            Text('Nueva Mascota', style: GoogleFonts.poppins(
                fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 18),

          TextFormField(
            controller: _nombreCtrl,
            style: GoogleFonts.poppins(fontSize: 14),
            decoration: _dec('Nombre *', Icons.badge_rounded),
            validator: (v) => v!.isEmpty ? 'Requerido' : null,
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<int>(
            decoration: _dec('Raza *', Icons.category_rounded),
            value: _razaId,
            hint: Text(_razas.isEmpty ? 'Cargando...' : 'Selecciona una raza',
                style: GoogleFonts.poppins(fontSize: 13)),
            items: _razas.isEmpty ? null : _razas
                .map<DropdownMenuItem<int>>((r) => DropdownMenuItem(
                    value: r['clave'],
                    child: Text(r['nombre'],
                        style: GoogleFonts.poppins(fontSize: 13))))
                .toList(),
            onChanged: (v) => setState(() => _razaId = v),
          ),
          const SizedBox(height: 12),

          InkWell(
            onTap: _elegirFecha,
            child: InputDecorator(
              decoration: _dec('Fecha de Nacimiento *', Icons.cake_rounded),
              child: Text(
                _fechaNac ?? 'Toca para seleccionar',
                style: GoogleFonts.poppins(fontSize: 13,
                    color: _fechaNac == null
                        ? Colors.grey.shade500 : Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            decoration: _dec('Sexo *', Icons.male_rounded),
            items: const [
              DropdownMenuItem(value: 'Macho', child: Text('Macho')),
              DropdownMenuItem(value: 'Hembra', child: Text('Hembra')),
            ],
            onChanged: (v) => setState(() => _sexo = v),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _obsCtrl,
            maxLines: 2,
            style: GoogleFonts.poppins(fontSize: 13),
            decoration: _dec(
                'Alergias / Preferencias (Opcional)', Icons.warning_amber_rounded),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: _saving ? null : _guardar,
            style: ElevatedButton.styleFrom(
              backgroundColor: _pri, elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, color: Colors.white),
            label: Text(_saving ? 'Guardando...' : 'Guardar Mascota',
                style: GoogleFonts.poppins(fontSize: 15,
                    fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// PANTALLA UBICACIÓN — OpenStreetMap (Sensor GPS)
// ─────────────────────────────────────────────────────────────────────────────

// Coordenadas del local
const _latLocal = 32.459332;
const _lngLocal = -116.820583;

class _PantallaUbicacion extends StatefulWidget {
  const _PantallaUbicacion();
  @override
  State<_PantallaUbicacion> createState() => _PantallaUbicacionState();
}

class _PantallaUbicacionState extends State<_PantallaUbicacion> {
  final MapController _mapController = MapController();
  // Vista inicial: normal callejero. El botón alterna a satélite.
  bool _satelite = false;

  static const _urlNormal =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _urlSatelite =
      'https://server.arcgisonline.com/ArcGIS/rest/services/'
      'World_Imagery/MapServer/tile/{z}/{y}/{x}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAF9),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_pri, _priMid],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Nuestra Ubicación',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          // Botón para alternar Normal / Satélite
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: _satelite ? 'Vista normal' : 'Vista satélite',
              icon: Icon(
                _satelite ? Icons.map_rounded : Icons.satellite_alt_rounded,
                color: Colors.white,
              ),
              onPressed: () => setState(() => _satelite = !_satelite),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Mapa ──────────────────────────────────────────────────────────
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: const MapOptions(
                initialCenter: LatLng(_latLocal, _lngLocal),
                initialZoom: 16.5,
                minZoom: 5,
                maxZoom: 19,
              ),
              children: [
                // Capa de tiles
                TileLayer(
                  urlTemplate:
                      _satelite ? _urlSatelite : _urlNormal,
                  userAgentPackageName: 'com.example.estetica_canina_m',
                  subdomains: const ['a', 'b', 'c'],
                ),
                // Marcador del local
                MarkerLayer(
                  markers: [
                    Marker(
                      point: const LatLng(_latLocal, _lngLocal),
                      width: 60,
                      height: 70,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _pri,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Text('SGEC',
                                style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                          ),
                          Icon(Icons.location_on_rounded,
                              color: _pri, size: 36),
                        ],
                      ),
                    ),
                  ],
                ),
                // Atribución (requerida por OSM y Esri)
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                        _satelite
                            ? 'Esri World Imagery'
                            : 'OpenStreetMap contributors',
                        onTap: null),
                  ],
                ),
              ],
            ),
          ),

          // ── Tarjeta de información ────────────────────────────────────────
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 12,
                    offset: Offset(0, -3)),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre del local
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [_pri, _priMid]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.storefront_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Estética Canina SGEC',
                            style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87)),
                        Text('Tu lugar de confianza 🐾',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Dirección
                _infoFila(
                  Icons.location_on_rounded,
                  'Dirección',
                  'Av. de las Limas, Del. La Presa Este,\n'
                      'Tijuana, Baja California, 22254, México',
                  Colors.red.shade400,
                ),
                const SizedBox(height: 10),

                // Coordenadas
                _infoFila(
                  Icons.my_location_rounded,
                  'Coordenadas',
                  '${_latLocal.toStringAsFixed(6)}, '
                      '${_lngLocal.toStringAsFixed(6)}',
                  Colors.blue.shade500,
                ),
                const SizedBox(height: 16),

                // Botón centrar mapa
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _mapController.move(
                        const LatLng(_latLocal, _lngLocal), 17),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pri,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.center_focus_strong_rounded,
                        color: Colors.white, size: 20),
                    label: Text('Centrar en el mapa',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoFila(
      IconData ic, String label, String valor, Color iconColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ic, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500)),
              Text(valor,
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: Colors.black87)),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGET VACÍO REUTILIZABLE
// ─────────────────────────────────────────────────────────────────────────────
class _Vacio extends StatelessWidget {
  final IconData icon;
  final String msg, sub;
  const _Vacio({required this.icon, required this.msg, required this.sub});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: _priLt, shape: BoxShape.circle),
        child: Icon(icon, size: 60, color: _acct),
      ),
      const SizedBox(height: 18),
      Text(msg, style: GoogleFonts.poppins(fontSize: 17,
          fontWeight: FontWeight.bold, color: Colors.black87)),
      if (sub.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(sub, style: GoogleFonts.poppins(
            fontSize: 13, color: Colors.grey.shade500),
            textAlign: TextAlign.center),
      ],
    ]),
  );
}
