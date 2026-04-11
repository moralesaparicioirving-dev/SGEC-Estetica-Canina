import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:estetica_canina_m/presentation/screens/agendar_cita_screen.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTES DE COLOR
// ─────────────────────────────────────────────────────────────────────────────
const _primary = Color(0xFF00695C);
const _primaryLight = Color(0xFFB2DFDB);

// ─────────────────────────────────────────────────────────────────────────────
// 1. CONTENEDOR PRINCIPAL
// ─────────────────────────────────────────────────────────────────────────────
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    _MisMascotasView(), // 0
    _CatalogoView(),    // 1
    _CitasView(),       // 2
    _PerfilView(),      // 3
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primary,
        title: Text(
          'SGEC Cliente',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _screens[_currentIndex],
      floatingActionButton: _currentIndex == 2
          ? FloatingActionButton.extended(
              onPressed: () async {
                final citaCreada = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const AgendarCitaScreen()),
                );
                if (citaCreada == true && mounted) setState(() {});
              },
              backgroundColor: _primary,
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
              label: Text('Solicitar Cita',
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: _primary,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.pets), label: 'Mascotas'),
          BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_motion), label: 'Catálogo'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Citas'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. TAB MASCOTAS — con foto de perfil y último servicio
// ─────────────────────────────────────────────────────────────────────────────
class _MisMascotasView extends StatefulWidget {
  const _MisMascotasView();

  @override
  State<_MisMascotasView> createState() => _MisMascotasViewState();
}

class _MisMascotasViewState extends State<_MisMascotasView> {
  final ApiService _api = ApiService();
  List<Map<String, dynamic>> _mascotas = [];
  bool _loading = true;

  // Mapa local: mascotaId → ruta de imagen seleccionada
  final Map<int, String> _fotosLocales = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final data = await _api.obtenerMisMascotas();
    if (mounted) setState(() {
      _mascotas = data;
      _loading = false;
    });
  }

  String _calcularEdad(String? fechaNacStr) {
    if (fechaNacStr == null || fechaNacStr.isEmpty) return 'No registrada';
    try {
      final fechaNac = DateTime.parse(fechaNacStr);
      final hoy = DateTime.now();
      int edad = hoy.year - fechaNac.year;
      if (hoy.month < fechaNac.month ||
          (hoy.month == fechaNac.month && hoy.day < fechaNac.day)) {
        edad--;
      }
      if (edad <= 0) {
        int meses =
            hoy.month - fechaNac.month + (hoy.year - fechaNac.year) * 12;
        if (hoy.day < fechaNac.day) meses--;
        return meses > 0 ? '$meses meses' : 'Recién nacido';
      }
      return '$edad años';
    } catch (_) {
      return 'Desconocida';
    }
  }

  Future<void> _seleccionarFoto(int mascotaId) async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    setState(() => _fotosLocales[mascotaId] = picked.path);

    // Subir al servidor
    final url = await _api.subirFotoMascota(mascotaId, File(picked.path));
    if (url == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('La foto se guardó localmente. '
                'Sincronizará cuando el servidor lo soporte.'),
            backgroundColor: Colors.orange),
      );
    }
  }

  void _mostrarFormularioAgregar() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const _FormularioNuevaMascota(),
      ),
    ).then((value) {
      if (value == true) _cargar();
    });
  }

  Widget _buildAvatar(int mascotaId, String nombre) {
    final fotoPath = _fotosLocales[mascotaId];
    return GestureDetector(
      onTap: () => _seleccionarFoto(mascotaId),
      child: Stack(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: _primaryLight,
            backgroundImage:
                fotoPath != null ? FileImage(File(fotoPath)) : null,
            child: fotoPath == null
                ? Icon(Icons.pets, size: 36, color: Colors.teal.shade800)
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : RefreshIndicator(
              onRefresh: _cargar,
              color: _primary,
              child: _mascotas.isEmpty
                  ? const Center(
                      child: Text('No tienes mascotas registradas.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _mascotas.length,
                      itemBuilder: (ctx, i) {
                        final m = _mascotas[i];
                        final id = m['clave'] as int? ?? 0;
                        return _TarjetaMascota(
                          mascota: m,
                          edadCalculada: _calcularEdad(m['fechaNac']),
                          avatar: _buildAvatar(id, m['nombre'] ?? ''),
                          api: _api,
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mostrarFormularioAgregar,
        backgroundColor: _primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('Agregar Mascota',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TARJETA DE MASCOTA — con último servicio expandible
// ─────────────────────────────────────────────────────────────────────────────
class _TarjetaMascota extends StatefulWidget {
  final Map<String, dynamic> mascota;
  final String edadCalculada;
  final Widget avatar;
  final ApiService api;

  const _TarjetaMascota({
    required this.mascota,
    required this.edadCalculada,
    required this.avatar,
    required this.api,
  });

  @override
  State<_TarjetaMascota> createState() => _TarjetaMascotaState();
}

class _TarjetaMascotaState extends State<_TarjetaMascota> {
  bool _expanded = false;
  Map<String, dynamic>? _ultimoServicio;
  bool _loadingServicio = false;

  Future<void> _cargarUltimoServicio() async {
    if (_ultimoServicio != null || _loadingServicio) return;
    setState(() => _loadingServicio = true);
    final id = widget.mascota['clave'] as int? ?? 0;
    final res = await widget.api.obtenerUltimoServicioMascota(id);
    if (mounted) {
      setState(() {
        _ultimoServicio = res;
        _loadingServicio = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mascota;
    final nombre = m['nombre'] ?? 'Sin nombre';
    final raza = m['raza_nombre'] ?? 'Mestizo/Desconocida';
    final sexo = (m['sexo'] ?? '').toString().isNotEmpty
        ? m['sexo']
        : 'No especificado';
    final observaciones =
        (m['observaciones'] != null && m['observaciones'].toString().isNotEmpty)
            ? m['observaciones']
            : 'Sin alergias o preferencias registradas.';

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          // ── Cabecera de la tarjeta ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                widget.avatar,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre,
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _primary)),
                      Text('Raza: $raza',
                          style: GoogleFonts.poppins(fontSize: 13)),
                      Text('Edad: ${widget.edadCalculada}',
                          style: GoogleFonts.poppins(fontSize: 13)),
                      Text('Sexo: $sexo',
                          style: GoogleFonts.poppins(fontSize: 13)),
                      const SizedBox(height: 6),
                      const Divider(),
                      Text('Alergias / Preferencias:',
                          style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700)),
                      Text(observaciones,
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Botón para ver último servicio ──
          InkWell(
            borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(15)),
            onTap: () {
              setState(() => _expanded = !_expanded);
              if (_expanded) _cargarUltimoServicio();
            },
            child: Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              decoration: BoxDecoration(
                color: _primaryLight.withOpacity(0.4),
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(15)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: _primary,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text('Último servicio',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _primary)),
                ],
              ),
            ),
          ),

          // ── Panel desplegable ──
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _loadingServicio
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                          child:
                              CircularProgressIndicator(color: _primary)))
                  : _ultimoServicio == null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text('Sin servicios previos registrados.',
                              style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade600)),
                        )
                      : _PanelUltimoServicio(data: _ultimoServicio!),
            ),
        ],
      ),
    );
  }
}

class _PanelUltimoServicio extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PanelUltimoServicio({required this.data});

  @override
  Widget build(BuildContext context) {
    final fecha = data['fecha'] ?? '-';
    final hora = data['hora'] ?? '-';
    final estado = data['estado'] ?? '-';
    final observaciones = (data['observaciones'] ?? '').toString().isNotEmpty
        ? data['observaciones']
        : 'Sin observaciones.';
    final condPelo = (data['condicion_pelo'] ?? '').toString().isNotEmpty
        ? data['condicion_pelo']
        : '-';
    final condPiel = (data['condicion_piel'] ?? '').toString().isNotEmpty
        ? data['condicion_piel']
        : '-';
    final servicios = (data['servicios'] as List?)?.join(', ') ?? '-';

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fila(Icons.calendar_today, 'Fecha', '$fecha  |  $hora'),
          _fila(Icons.flag, 'Estado', estado),
          _fila(Icons.cleaning_services_rounded, 'Servicios', servicios),
          _fila(Icons.pets, 'Condición pelo', condPelo),
          _fila(Icons.water_drop, 'Condición piel', condPiel),
          _fila(Icons.notes, 'Observaciones', observaciones),
        ],
      ),
    );
  }

  Widget _fila(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _primary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  TextSpan(
                      text: value,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.grey.shade700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. TAB CATÁLOGO
// ─────────────────────────────────────────────────────────────────────────────
class _CatalogoView extends StatefulWidget {
  const _CatalogoView({Key? key}) : super(key: key);

  @override
  State<_CatalogoView> createState() => _CatalogoViewState();
}

class _CatalogoViewState extends State<_CatalogoView> {
  final ApiService _api = ApiService();
  List<dynamic> _servicios = [];
  bool _loading = true;
  
  // 🟢 1. NUEVA VARIABLE: Guarda qué botón está presionado actualmente
  String _categoriaSeleccionada = 'Todos'; 

  final Map<String, String> _tiempos = {
    'Baño básico': '30 a 45',
    'Baño medicado': '45 a 60',
    'Corte de pelo básico': '30 a 45',
    'Corte de pelo especializado': '45 a 90',
    'Cepillado y desenredado': '20 a 40',
    'Corte de uñas': '5 a 10',
    'Limpieza de oídos': '5 a 10',
    'Limpieza dental': '10 a 20',
    'Desparasitación externa': '5 a 10',
    'Desparasitación interna': '2 a 5',
    'Tratamiento de piel': '30 a 45',
    'Spa canino': '60 a 90',
    'Perfume y accesorios': '2 a 5',
    'Baño antipulgas': '45 a 60',
    'Baño y corte completo': '90 a 120',
  };

  // 🟢 2. NUEVO DICCIONARIO: Le enseña a Flutter qué servicio va en qué categoría
  final Map<String, String> _categoriasPorServicio = {
    'Baño básico': 'Baños y Paquetes',
    'Baño medicado': 'Baños y Paquetes',
    'Baño antipulgas': 'Baños y Paquetes',
    'Baño y corte completo': 'Baños y Paquetes',
    'Corte de pelo básico': 'Peluquería y Estética',
    'Corte de pelo especializado': 'Peluquería y Estética',
    'Cepillado y desenredado': 'Peluquería y Estética',
    'Perfume y accesorios': 'Peluquería y Estética',
    'Corte de uñas': 'Higiene',
    'Limpieza de oídos': 'Higiene',
    'Limpieza dental': 'Higiene',
    'Tratamiento de piel': 'Salud y Spa',
    'Spa canino': 'Salud y Spa',
    'Desparasitación externa': 'Salud y Spa',
    'Desparasitación interna': 'Salud y Spa',
  };

  // 🟢 3. NUEVA LISTA: Los nombres de los botones que aparecerán arriba
  final List<String> _listaCategorias = [
    'Todos',
    'Baños y Paquetes',
    'Peluquería y Estética',
    'Higiene',
    'Salud y Spa'
  ];

  @override
  void initState() {
    super.initState();
    _api.obtenerServicios().then((s) {
      if (mounted) {
        setState(() { _servicios = s; _loading = false; });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Si tienes _primary definido fuera, puedes borrar esta línea. 
    // Si marca error, actívala para usar el color principal de la app.
    final Color _primary = Theme.of(context).primaryColor;

    if (_loading) {
      return Center(child: CircularProgressIndicator(color: _primary));
    }

    // 🟢 4. EL FILTRO MÁGICO: Solo deja pasar a los que coincidan con el botón
    final serviciosFiltrados = _servicios.where((s) {
      if (_categoriaSeleccionada == 'Todos') return true;
      final nombre = s['nombre'] ?? '';
      final categoriaDelServicio = _categoriasPorServicio[nombre] ?? 'Otros';
      return categoriaDelServicio == _categoriaSeleccionada;
    }).toList();

    return Column(
      children: [
        // 🟢 5. LA BARRA DE BOTONES (ChoiceChips)
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _listaCategorias.length,
            itemBuilder: (context, index) {
              final categoria = _listaCategorias[index];
              final isSelected = _categoriaSeleccionada == categoria;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(
                    categoria,
                    style: GoogleFonts.poppins(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: _primary,
                  backgroundColor: Colors.grey.shade200,
                  onSelected: (selected) {
                    setState(() {
                      // Al tocar un botón, cambiamos la categoría y Flutter recarga la lista
                      _categoriaSeleccionada = categoria;
                    });
                  },
                ),
              );
            },
          ),
        ),
        
        // 🟢 6. TU LISTA ORIGINAL (pero ahora usa serviciosFiltrados)
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16, top: 4),
            itemCount: serviciosFiltrados.length,
            itemBuilder: (ctx, i) {
              final s = serviciosFiltrados[i];
              final nombre = s['nombre'] ?? '';
              final desc = (s['descripcion'] ?? '').toString().isNotEmpty
                  ? s['descripcion']
                  : 'Sin descripción detallada.';
              final duracion = _tiempos[nombre] ?? 'Variable';
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ExpansionTile(
                  leading: Icon(Icons.pets, color: _primary),
                  title: Text(nombre,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold)),
                  subtitle: Text('\$${s['precio']} MXN',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green)),
                  childrenPadding: const EdgeInsets.only(
                      left: 16, right: 16, bottom: 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    Text('Descripción:',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(desc,
                        style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey.shade700)),
                    const SizedBox(height: 12),
                    Row(children: [
                      const Icon(Icons.timer_outlined,
                          size: 18, color: Colors.orange),
                      const SizedBox(width: 6),
                      Text('Duración estimada: $duracion min',
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Colors.orange.shade700)),
                    ]),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. TAB CITAS — con filtro por fecha y mascota en Historial
// ─────────────────────────────────────────────────────────────────────────────
class _CitasView extends StatelessWidget {
  const _CitasView();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: const PreferredSize(
          preferredSize: Size.fromHeight(50),
          child: TabBar(
            labelColor: _primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: _primary,
            tabs: [Tab(text: 'Próximas'), Tab(text: 'Historial')],
          ),
        ),
        body: const TabBarView(
          children: [
            _ListaCitas(soloPendientes: true),
            _HistorialCitasView(),  // ← Historial con filtros
          ],
        ),
      ),
    );
  }
}

// ── Próximas citas ──────────────────────────────────────────────────────────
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
  void initState() { super.initState(); _fetchCitas(); }

  Future<void> _fetchCitas() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteIdStr = prefs.getString('user_id')
          ?? prefs.getInt('id')?.toString()
          ?? prefs.getString('cliente_id')
          ?? prefs.getInt('cliente_id')?.toString();

      if (clienteIdStr == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await ApiService().obtenerCitasCliente(clienteIdStr);
      if (mounted) {
        setState(() {
          _citas = data.where((cita) {
            final est =
                (cita['estado'] ?? '').toString().toLowerCase();
            final esProxima = est.contains('pendiente') ||
                est.contains('aprobada') ||
                est.contains('confirmada');
            return widget.soloPendientes ? esProxima : !esProxima;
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
      return const Center(child: CircularProgressIndicator(color: _primary));
    }
    if (_citas.isEmpty) {
      return Center(
        child: Text('No tienes citas próximas.',
            style: GoogleFonts.poppins(
                fontSize: 16, color: Colors.grey.shade600)),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchCitas,
      color: _primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _citas.length,
        itemBuilder: (ctx, i) => _TarjetaCita(cita: _citas[i]),
      ),
    );
  }
}

// ── Historial con filtros ────────────────────────────────────────────────────
class _HistorialCitasView extends StatefulWidget {
  const _HistorialCitasView();

  @override
  State<_HistorialCitasView> createState() => _HistorialCitasViewState();
}

class _HistorialCitasViewState extends State<_HistorialCitasView> {
  List<dynamic> _citasTodas = [];
  List<dynamic> _citasFiltradas = [];
  bool _loading = true;

  // Filtros
  DateTime? _fechaFiltro;
  String? _mascotaFiltro; // nombre de mascota
  List<String> _nombresMascotas = [];

  @override
  void initState() { super.initState(); _fetchCitas(); }

  Future<void> _fetchCitas() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteIdStr = prefs.getString('user_id')
          ?? prefs.getInt('id')?.toString()
          ?? prefs.getString('cliente_id')
          ?? prefs.getInt('cliente_id')?.toString();

      if (clienteIdStr == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await ApiService().obtenerCitasCliente(clienteIdStr);
      final historial = data.where((cita) {
        final est = (cita['estado'] ?? '').toString().toLowerCase();
        return !(est.contains('pendiente') ||
            est.contains('aprobada') ||
            est.contains('confirmada'));
      }).toList();

      // Extraer nombres únicos de mascotas
      final nombres = historial
          .map((c) => (c['mascota_nombre'] ?? '').toString())
          .toSet()
          .toList()
        ..sort();

      if (mounted) {
        setState(() {
          _citasTodas = historial;
          _citasFiltradas = historial;
          _nombresMascotas = nombres;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _citasTodas = []; _citasFiltradas = []; _loading = false; });
    }
  }

  void _aplicarFiltros() {
    setState(() {
      _citasFiltradas = _citasTodas.where((cita) {
        bool coincideFecha = true;
        bool coincideMascota = true;

        if (_fechaFiltro != null) {
          final fechaStr = cita['fecha']?.toString() ?? '';
          if (fechaStr.isNotEmpty) {
            try {
              final fechaCita = DateTime.parse(fechaStr);
              coincideFecha = fechaCita.year == _fechaFiltro!.year &&
                  fechaCita.month == _fechaFiltro!.month &&
                  fechaCita.day == _fechaFiltro!.day;
            } catch (_) {
              coincideFecha = false;
            }
          }
        }

        if (_mascotaFiltro != null && _mascotaFiltro!.isNotEmpty) {
          coincideMascota = (cita['mascota_nombre'] ?? '')
              .toString()
              .toLowerCase()
              .contains(_mascotaFiltro!.toLowerCase());
        }

        return coincideFecha && coincideMascota;
      }).toList();
    });
  }

  void _limpiarFiltros() {
    setState(() {
      _fechaFiltro = null;
      _mascotaFiltro = null;
      _citasFiltradas = _citasTodas;
    });
  }

  Future<void> _seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaFiltro ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _fechaFiltro = picked);
      _aplicarFiltros();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }

    return Column(
      children: [
        // ── Barra de filtros ──
        Container(
          color: Colors.grey.shade50,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Filtro por fecha
              Expanded(
                child: InkWell(
                  onTap: _seleccionarFecha,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: _fechaFiltro != null
                              ? _primary
                              : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16,
                            color: _fechaFiltro != null
                                ? _primary
                                : Colors.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _fechaFiltro != null
                                ? DateFormat('dd/MM/yyyy')
                                    .format(_fechaFiltro!)
                                : 'Fecha',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: _fechaFiltro != null
                                  ? _primary
                                  : Colors.grey.shade600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Filtro por mascota
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: _mascotaFiltro != null
                            ? _primary
                            : Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _mascotaFiltro,
                      hint: Row(children: [
                        Icon(Icons.pets,
                            size: 16, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text('Mascota',
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey.shade600)),
                      ]),
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down,
                          color: _primary),
                      items: _nombresMascotas
                          .map((n) => DropdownMenuItem(
                              value: n,
                              child: Text(n,
                                  style: GoogleFonts.poppins(
                                      fontSize: 12))))
                          .toList(),
                      onChanged: (val) {
                        setState(() => _mascotaFiltro = val);
                        _aplicarFiltros();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Limpiar filtros
              if (_fechaFiltro != null || _mascotaFiltro != null)
                IconButton(
                  onPressed: _limpiarFiltros,
                  icon: const Icon(Icons.clear, color: Colors.red, size: 20),
                  tooltip: 'Limpiar filtros',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
        ),

        // ── Lista de citas ──
        Expanded(
          child: _citasFiltradas.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off,
                          size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        _citasTodas.isEmpty
                            ? 'Tu historial está vacío.'
                            : 'Sin resultados con los filtros seleccionados.',
                        style: GoogleFonts.poppins(
                            color: Colors.grey.shade600, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchCitas,
                  color: _primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _citasFiltradas.length,
                    itemBuilder: (ctx, i) =>
                        _TarjetaCita(cita: _citasFiltradas[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

// ── Tarjeta de cita reutilizable ─────────────────────────────────────────────
class _TarjetaCita extends StatelessWidget {
  final dynamic cita;
  const _TarjetaCita({required this.cita});

  Color _colorEstado(String estado) {
    final e = estado.toLowerCase();
    if (e.contains('pendiente')) return Colors.orange.shade700;
    if (e.contains('aprobada') || e.contains('confirmada'))
      return Colors.blue.shade600;
    if (e.contains('completada') || e.contains('finalizada'))
      return Colors.green.shade700;
    if (e.contains('cancelada') || e.contains('no asistio'))
      return Colors.red.shade600;
    return Colors.grey.shade600;
  }

  @override
  Widget build(BuildContext context) {
    final mascota = cita['mascota_nombre'] ?? 'Mascota';
    final fecha = cita['fecha'] ?? 'Sin fecha';
    final hora = cita['hora'] ?? 'Sin hora';
    final estado = cita['estado'] ?? 'Pendiente';
    final total = cita['total'] ?? '0.00';
    final servicios = (cita['servicios'] as List? ?? [])
        .map((s) => s['servicio_nombre'].toString())
        .join(', ');

    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Icon(Icons.pets, color: _primary, size: 20),
                  const SizedBox(width: 8),
                  Text(mascota,
                      style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _primary)),
                ]),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _colorEstado(estado).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _colorEstado(estado).withOpacity(0.5)),
                  ),
                  child: Text(estado,
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _colorEstado(estado))),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(children: [
              const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text('$fecha  |  ',
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: Colors.grey.shade800)),
              const Icon(Icons.access_time, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(hora,
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.face, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                  'Estilista: ${cita['empleado_nombre'] ?? 'Por asignar'}',
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: Colors.black87)),
            ]),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cleaning_services_rounded,
                    size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                      'Servicios: ${servicios.isNotEmpty ? servicios : 'Sin especificar'}',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade700)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total a pagar:',
                      style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                  Text('\$$total MXN',
                      style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _primary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. TAB PERFIL — con historial de pagos completo
// ─────────────────────────────────────────────────────────────────────────────
class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(
            child: CircleAvatar(
                radius: 40, child: Icon(Icons.person, size: 40))),
        const SizedBox(height: 20),
        ListTile(
          leading:
              const Icon(Icons.receipt_long, color: _primary),
          title: Text('Historial de Pagos',
              style:
                  GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          subtitle: Text('Revisa tus recibos y facturas',
              style: GoogleFonts.poppins(fontSize: 12)),
          trailing: const Icon(Icons.arrow_forward_ios,
              size: 16, color: Colors.grey),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const _PantallaHistorialPagos())),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: Text('Cerrar Sesión',
              style: const TextStyle(color: Colors.red)),
          onTap: () async {
            final p = await SharedPreferences.getInstance();
            await p.clear();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                    builder: (_) => const LoginScreen()),
                (r) => false,
              );
            }
          },
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PANTALLA HISTORIAL DE PAGOS (pantalla completa)
// ─────────────────────────────────────────────────────────────────────────────
class _PantallaHistorialPagos extends StatefulWidget {
  const _PantallaHistorialPagos();

  @override
  State<_PantallaHistorialPagos> createState() =>
      _PantallaHistorialPagosState();
}

class _PantallaHistorialPagosState
    extends State<_PantallaHistorialPagos> {
  final ApiService _api = ApiService();
  List<Map<String, dynamic>> _pagos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final data = await _api.obtenerHistorialPagos();
    if (mounted) setState(() { _pagos = data; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primary,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Historial de Pagos',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _cargar,
            tooltip: 'Actualizar',
          )
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _primary))
          : _pagos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long,
                          size: 70, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text('Sin pagos registrados.',
                          style: GoogleFonts.poppins(
                              color: Colors.grey.shade600,
                              fontSize: 16)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _cargar,
                  color: _primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _pagos.length,
                    itemBuilder: (ctx, i) =>
                        _TarjetaPago(pago: _pagos[i]),
                  ),
                ),
    );
  }
}

class _TarjetaPago extends StatelessWidget {
  final Map<String, dynamic> pago;
  const _TarjetaPago({required this.pago});

  @override
  Widget build(BuildContext context) {
    // Datos principales
    final recibo = pago['clave']?.toString() ?? '-';
    final fechaRaw = pago['fecha_pago']?.toString() ?? '';
    String fechaFormateada = fechaRaw;
    try {
      final dt = DateTime.parse(fechaRaw);
      fechaFormateada =
          DateFormat('dd/MM/yyyy  HH:mm').format(dt);
    } catch (_) {}

    final monto = pago['monto_total']?.toString() ?? '0.00';
    final tipoPago = pago['tipo_pago']?.toString() ?? '-';
    final mascota = pago['mascota_nombre']?.toString() ?? '-';

    // Servicios detallados
    final servicios =
        (pago['servicios_detalle'] as List?) ?? [];

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Encabezado ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _primaryLight.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt,
                        color: _primary, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recibo #$recibo',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _primary)),
                      Text(fechaFormateada,
                          style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey.shade600)),
                    ],
                  ),
                ]),
                // Monto total
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('\$$monto',
                        style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700)),
                    Text('MXN',
                        style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade500)),
                  ],
                ),
              ],
            ),
            const Divider(height: 20),

            // ── Mascota y método ──
            Row(children: [
              const Icon(Icons.pets, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Mascota: $mascota',
                    style: GoogleFonts.poppins(fontSize: 13)),
              ),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _iconoMetodoPago(tipoPago),
              const SizedBox(width: 6),
              Text('Método de pago: $tipoPago',
                  style: GoogleFonts.poppins(fontSize: 13)),
            ]),

            // ── Servicios asociados ──
            if (servicios.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Servicios:',
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
              const SizedBox(height: 6),
              ...servicios.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(children: [
                            const Icon(Icons.cleaning_services,
                                size: 14, color: _primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                  s['nombre']?.toString() ?? '',
                                  style: GoogleFonts.poppins(
                                      fontSize: 12)),
                            ),
                          ]),
                        ),
                        Text(
                            '\$${s['precio_aplicado']?.toString() ?? '0.00'}',
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.green.shade700)),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _iconoMetodoPago(String metodo) {
    final m = metodo.toLowerCase();
    if (m.contains('efectivo')) {
      return const Icon(Icons.money, size: 16, color: Colors.green);
    } else if (m.contains('débito') || m.contains('debito')) {
      return const Icon(Icons.credit_card, size: 16, color: Colors.blue);
    } else if (m.contains('crédito') || m.contains('credito')) {
      return Icon(Icons.credit_score, size: 16, color: Colors.purple.shade400);
    } else if (m.contains('transferencia')) {
      return const Icon(Icons.swap_horiz, size: 16, color: Colors.teal);
    }
    return const Icon(Icons.payment, size: 16, color: Colors.grey);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. FORMULARIO NUEVA MASCOTA
// ─────────────────────────────────────────────────────────────────────────────
class _FormularioNuevaMascota extends StatefulWidget {
  const _FormularioNuevaMascota();

  @override
  State<_FormularioNuevaMascota> createState() =>
      _FormularioNuevaMascotaState();
}

class _FormularioNuevaMascotaState
    extends State<_FormularioNuevaMascota> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  String? _fechaNac;
  String? _sexo;
  int? _razaId;
  List<dynamic> _razas = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    ApiService().obtenerRazas().then(
        (r) => setState(() => _razas = r));
  }

  Future<void> _seleccionarFecha() async {
    final seleccion = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _primary),
        ),
        child: child!,
      ),
    );
    if (seleccion != null) {
      setState(() => _fechaNac =
          '${seleccion.year}-${seleccion.month.toString().padLeft(2, '0')}-${seleccion.day.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_razaId == null || _fechaNac == null || _sexo == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Completa todos los campos obligatorios.'),
          backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteIdStr = prefs.getString('cliente_id')
          ?? prefs.getString('user_id')
          ?? prefs.getInt('cliente_id')?.toString();
      if (clienteIdStr == null) {
        throw Exception('Error de sesión. Vuelve a iniciar sesión.');
      }

      final body = {
        'nombre': _nombreCtrl.text.trim(),
        'fechaNac': _fechaNac,
        'sexo': _sexo,
        'observaciones': _obsCtrl.text.trim(),
        'cliente_id': int.parse(clienteIdStr),
        'raza_id': _razaId,
        'estado_id': 1,
      };

      final resp = await ApiService().crearMascota(body);
      if (resp['ok'] == true) {
        if (mounted) Navigator.pop(context, true);
      } else {
        throw Exception(resp['error'] ?? 'Error desconocido');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nueva Mascota',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  v!.isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                  labelText: 'Raza *',
                  border: OutlineInputBorder()),
              value: _razaId,
              hint: Text(_razas.isEmpty
                  ? 'Cargando razas...'
                  : 'Selecciona una raza'),
              items: _razas.isEmpty
                  ? null
                  : _razas
                      .map<DropdownMenuItem<int>>((r) =>
                          DropdownMenuItem<int>(
                              value: r['clave'],
                              child: Text(r['nombre'])))
                      .toList(),
              onChanged: (val) =>
                  setState(() => _razaId = val),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _seleccionarFecha,
              child: InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Fecha de Nacimiento *',
                    border: OutlineInputBorder()),
                child: Text(
                  _fechaNac ?? 'Toca para seleccionar fecha',
                  style: TextStyle(
                      color: _fechaNac == null
                          ? Colors.grey.shade600
                          : Colors.black),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                  labelText: 'Sexo *',
                  border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'Macho', child: Text('Macho')),
                DropdownMenuItem(
                    value: 'Hembra', child: Text('Hembra')),
              ],
              onChanged: (val) => setState(() => _sexo = val),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _obsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Alergias o preferencias (Opcional)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _guardar,
              style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14)),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text('Guardar Mascota',
                      style: GoogleFonts.poppins(
                          fontSize: 16, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
