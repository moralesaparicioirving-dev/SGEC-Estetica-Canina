import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/agendar_cita_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';

// =====================================================================
// 1. PANTALLA PRINCIPAL (CONTENEDOR)
// =====================================================================
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _MisMascotasView(),  // Índice 0
    const _CatalogoView(),     // Índice 1 (RF 5: Nueva pestaña)
    const _CitasView(),        // Índice 2 (RF 4: Ahora con pestañas internas)
    const _PerfilView(),       // Índice 3
  ];

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF00695C);

    return Scaffold(
      appBar: AppBar(
        title: Text('SGEC Cliente', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: primaryColor,
        elevation: 0,
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.pets), label: 'Mascotas'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_motion), label: 'Catálogo'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Citas'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

// =====================================================================
// 2. VISTAS DEL NAVEGADOR (TABS)
// =====================================================================

// --- TAB 1: MASCOTAS (RF 1 & 2) ---
class _MisMascotasView extends StatefulWidget {
  const _MisMascotasView();
  @override
  State<_MisMascotasView> createState() => _MisMascotasViewState();
}

class _MisMascotasViewState extends State<_MisMascotasView> {
  // Conservamos la instancia de tu servicio para reutilizarla
  final ApiService _apiService = ApiService();
  List<dynamic> _mascotas = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Reemplazamos _fetch() por tu nueva función segura
    _cargarMisMascotasSeguras();
  }

  // --- NUEVA FUNCIÓN SEGURA INTEGRADA ---
  Future<void> _cargarMisMascotasSeguras() async {
    try {
      // Usamos la instancia _apiService que ya declaraste arriba
      final data = await _apiService.obtenerMisMascotas();
      
      if (mounted) {
        setState(() {
          _mascotas = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mascotas = [];
          _loading = false;
        });
      }
    }
  }
  // ------------------------------------

  String _calcularEdad(String? fechaNacStr) {
    if (fechaNacStr == null || fechaNacStr.isEmpty) return 'No registrada';
    try {
      DateTime fechaNac = DateTime.parse(fechaNacStr);
      DateTime hoy = DateTime.now();
      int edad = hoy.year - fechaNac.year;
      
      if (hoy.month < fechaNac.month || (hoy.month == fechaNac.month && hoy.day < fechaNac.day)) {
        edad--;
      }
      
      if (edad <= 0) {
        int meses = hoy.month - fechaNac.month + (hoy.year - fechaNac.year) * 12;
        if (hoy.day < fechaNac.day) meses--;
        return meses > 0 ? '$meses meses' : 'Recién nacido';
      }
      return '$edad años';
    } catch (e) {
      return 'Desconocida';
    }
  }

  void _mostrarFormularioAgregar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: const _FormularioNuevaMascota(),
      ),
    ).then((value) {
      // Si el formulario indica que se guardó (value == true), recargamos la lista
      if (value == true) {
        // IMPORTANTE: También actualizamos la llamada aquí
        _cargarMisMascotasSeguras(); 
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _mascotas.isEmpty
              ? const Center(child: Text("No tienes mascotas registradas."))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _mascotas.length,
                  itemBuilder: (context, i) {
                    final m = _mascotas[i];
                    final nombre = m['nombre'] ?? 'Sin nombre';
                    final raza = m['raza_nombre'] ?? 'Mestizo/Desconocida';
                    final edadCalculada = _calcularEdad(m['fechaNac']);
                    final observaciones = (m['observaciones'] != null && m['observaciones'].toString().trim().isNotEmpty) 
                        ? m['observaciones'] 
                        : 'Ninguna alergia o preferencia registrada.';
                    final sexo = m['sexo'] != null && m['sexo'].toString().isNotEmpty 
                        ? m['sexo'] 
                        : 'No especificado';

                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 35,
                              backgroundColor: Colors.teal.shade100,
                              child: Icon(Icons.pets, size: 35, color: Colors.teal.shade800),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(nombre, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF00695C))),
                                  const SizedBox(height: 4),
                                  Text("Raza: $raza", style: GoogleFonts.poppins(fontSize: 13)),
                                  Text("Edad: $edadCalculada", style: GoogleFonts.poppins(fontSize: 13)),
                                  Text("Sexo: $sexo", style: GoogleFonts.poppins(fontSize: 13)),
                                  const SizedBox(height: 8),
                                  const Divider(),
                                  Text("Alergias/Preferencias:", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                                  Text(observaciones, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormularioAgregar(context),
        backgroundColor: const Color(0xFF00695C),
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text("Agregar Mascota", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// --- TAB 2: CATÁLOGO DE SERVICIOS (RF 5) ---
class _CatalogoView extends StatefulWidget {
  const _CatalogoView();
  @override
  State<_CatalogoView> createState() => _CatalogoViewState();
}

class _CatalogoViewState extends State<_CatalogoView> {
  final ApiService _apiService = ApiService();
  List<dynamic> _servicios = [];
  bool _loading = true;

  final Map<String, String> _tiemposEstimados = {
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

  @override
  void initState() { 
    super.initState(); 
    _fetch(); 
  }

  _fetch() async {
    final s = await _apiService.obtenerServicios();
    setState(() { 
      _servicios = s; 
      _loading = false; 
    });
  }

  @override
  Widget build(BuildContext context) {
    return _loading 
      ? const Center(child: CircularProgressIndicator())
      : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _servicios.length,
          itemBuilder: (context, i) {
            final s = _servicios[i];
            final nombreServicio = s['nombre'] ?? '';
            final descripcion = (s['descripcion'] != null && s['descripcion'].toString().isNotEmpty) 
                ? s['descripcion'] 
                : 'Sin descripción detallada.';
            
            final duracion = _tiemposEstimados[nombreServicio] ?? 'Tiempo variable';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ExpansionTile(
                leading: const Icon(Icons.pets, color: Color(0xFF00695C)),
                title: Text(nombreServicio, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                subtitle: Text("\$${s['precio']} MXN", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  Text("Descripción:", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(descripcion, style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 18, color: Colors.orange),
                      const SizedBox(width: 6),
                      Text(
                        "Duración estimada: $duracion min", 
                        style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.orange.shade700)
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
  }
}

// --- TAB 3: CITAS (RF 4) ---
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
            labelColor: Color(0xFF00695C),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFF00695C),
            tabs: [Tab(text: "Próximas"), Tab(text: "Historial")],
          ),
        ),
        body: const TabBarView(
          children: [
            _ListaCitas(soloPendientes: true),
            _ListaCitas(soloPendientes: false),
          ],
        ),
      ),
    );
  }
}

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
  void initState() {
    super.initState();
    _fetchCitas();
  }

  Future<void> _fetchCitas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // 1. Buscamos el ID usando todos los nombres posibles que se suelen usar al hacer login
      final clienteIdStr = prefs.getString('user_id') 
          ?? prefs.getInt('id')?.toString() 
          ?? prefs.getString('cliente_id') 
          ?? prefs.getInt('cliente_id')?.toString();

      // 2. Si no encuentra el ID, apagamos el cargador en lugar de dejarlo girando
      if (clienteIdStr == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final data = await ApiService().obtenerCitasCliente(clienteIdStr);
      
      if (mounted) {
        setState(() {
          _citas = data.where((cita) {
            final estadoStr = (cita['estado'] ?? '').toString().toLowerCase();
            final esProxima = estadoStr.contains('pendiente') || estadoStr.contains('aprobada') || estadoStr.contains('confirmada');
            return widget.soloPendientes ? esProxima : !esProxima;
          }).toList();
          
          _loading = false; // 3. Se apaga el cargador si todo sale bien
        });
      }
    } catch (e) {
      // 4. Si la base de datos de tu compañera manda algo raro, atrapamos el error y apagamos el cargador
      if (mounted) {
        setState(() {
          _citas = [];
          _loading = false; 
        });
      }
    }
  }
  Color _colorPorEstado(String estado) {
    final est = estado.toLowerCase();
    if (est.contains('pendiente')) return Colors.orange.shade700;
    if (est.contains('aprobada') || est.contains('confirmada')) return Colors.blue.shade600;
    if (est.contains('completada') || est.contains('finalizada')) return Colors.green.shade700;
    if (est.contains('cancelada') || est.contains('no asistio')) return Colors.red.shade600;
    return Colors.grey.shade600;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_citas.isEmpty) {
      return Center(
        child: Text(
          widget.soloPendientes ? "No tienes citas próximas." : "Tu historial está vacío.",
          style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600)
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _citas.length,
      itemBuilder: (context, i) {
        final cita = _citas[i];
        final mascota = cita['mascota_nombre'] ?? 'Mascota';
        final fecha = cita['fecha'] ?? 'Sin fecha';
        final hora = cita['hora'] ?? 'Sin hora';
        final estado = cita['estado'] ?? 'Pendiente';
        final total = cita['total'] ?? '0.00';
        
        final List<dynamic> serviciosRaw = cita['servicios'] ?? [];
        final String serviciosNombres = serviciosRaw.isNotEmpty
            ? serviciosRaw.map((s) => s['servicio_nombre'].toString()).join(', ')
            : 'Sin servicios especificados';

        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.pets, color: Color(0xFF00695C), size: 20),
                        const SizedBox(width: 8),
                        Text(mascota, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF00695C))),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _colorPorEstado(estado).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _colorPorEstado(estado).withOpacity(0.5)),
                      ),
                      child: Text(estado, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: _colorPorEstado(estado))),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text("$fecha  |  ", style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade800)),
                    const Icon(Icons.access_time, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(hora, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.cleaning_services_rounded, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text("Servicios: $serviciosNombres", style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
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
                      Text("Total a pagar:", style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500)),
                      Text("\$$total MXN", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF00695C))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- TAB 4: PERFIL Y PAGOS (RF 6) ---
class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40))),
        const SizedBox(height: 20),
        ListTile(
          leading: const Icon(Icons.history),
          title: const Text("Historial de Pagos"),
          subtitle: const Text("Revisa tus recibos y facturas"),
          onTap: () => _verPagos(context),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text("Cerrar Sesión", style: TextStyle(color: Colors.red)),
          onTap: () async {
            final p = await SharedPreferences.getInstance(); 
            p.clear();
            Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_)=>const LoginScreen()), (r)=>false);
          },
        ),
      ],
    );
  }

  // --- NUEVA FUNCIÓN: Obtiene el ID del usuario antes de pedir los pagos ---
  Future<List<dynamic>> _obtenerMisPagos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteIdStr = prefs.getString('user_id'); 
      
      if (clienteIdStr == null) {
        throw Exception("No hay sesión activa");
      }

      // IMPORTANTE: Pasamos el ID al ApiService
      return await ApiService().obtenerHistorialPagos(clienteIdStr);
    } catch (e) {
      return []; // Si hay error o no hay pagos, retornamos una lista vacía
    }
  }

  void _verPagos(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FutureBuilder<List<dynamic>>(
        // Usamos nuestra nueva función en lugar de llamar a la API directamente
        future: _obtenerMisPagos(),
        builder: (context, snapshot) {
          // 1. Mientras carga
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00695C)));
          }
          
          // 2. Si no hay datos, hubo error o la lista está vacía
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  "No tienes historial de pagos aún.",
                  style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600),
                ),
              ),
            );
          }

          // 3. Si hay datos, mostramos la lista (con un poco de diseño extra)
          final pagos = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: ListView.builder(
              itemCount: pagos.length,
              itemBuilder: (context, i) {
                final clave = pagos[i]['clave'] ?? 'S/N';
                final monto = pagos[i]['monto_total'] ?? '0.00';
                // Validamos que la fecha venga correctamente para evitar errores de substring
                final fechaRuta = pagos[i]['fecha_pago']?.toString() ?? 'Fecha desconocida';
                final fechaCorta = fechaRuta.length >= 10 ? fechaRuta.substring(0, 10) : fechaRuta;

                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE0F2F1), // Verde claro
                    child: Icon(Icons.receipt_long, color: Color(0xFF00695C)),
                  ),
                  title: Text("Ticket #$clave", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  subtitle: Text("Monto: \$$monto MXN", style: GoogleFonts.poppins(color: Colors.green.shade700, fontWeight: FontWeight.w500)),
                  trailing: Text(fechaCorta, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                );
              },
            ),
          );
        }
      ),
    );
  }
}

  void _verPagos(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => FutureBuilder(
        future: ApiService().obtenerHistorialPagos(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final pagos = snapshot.data as List;
          return ListView.builder(
            itemCount: pagos.length,
            itemBuilder: (context, i) => ListTile(
              title: Text("Pago #${pagos[i]['clave']}"),
              subtitle: Text("Monto: \$${pagos[i]['monto_total']}"),
              trailing: Text(pagos[i]['fecha_pago'].toString().substring(0,10)),
            ),
          );
        }
      ),
    );
  }


// =====================================================================
// 3. COMPONENTES REUTILIZABLES / SECUNDARIOS
// =====================================================================

// Componente hijo de _CitasView
class _ListaCitasFiltrada extends StatefulWidget {
  final bool soloPendientes;
  const _ListaCitasFiltrada({required this.soloPendientes});
  @override
  State<_ListaCitasFiltrada> createState() => _ListaCitasFiltradaState();
}

class _ListaCitasFiltradaState extends State<_ListaCitasFiltrada> {
  final ApiService _apiService = ApiService();
  List<dynamic> _citas = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _cargar(); }
  
  _cargar() async {
    final c = await _apiService.obtenerMisCitas();
    setState(() {
      _citas = c.where((item) {
        final esFinalizada = item['estado'].toString().toLowerCase().contains('completad') || item['estado_id'] == 4;
        return widget.soloPendientes ? !esFinalizada : esFinalizada;
      }).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _citas.length,
      itemBuilder: (context, i) {
        final c = _citas[i];
        return Card(
          child: ListTile(
            title: Text(c['mascota_nombre'] ?? 'Cita'),
            subtitle: Text("${c['fecha']} - ${c['hora']}"),
            trailing: Chip(label: Text(c['estado'], style: const TextStyle(fontSize: 10))),
          ),
        );
      },
    );
  }
}

// Componente hijo (BottomSheet) de _MisMascotasView
class _FormularioNuevaMascota extends StatefulWidget {
  const _FormularioNuevaMascota();

  @override
  State<_FormularioNuevaMascota> createState() => _FormularioNuevaMascotaState();
}

class _FormularioNuevaMascotaState extends State<_FormularioNuevaMascota> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _observacionesCtrl = TextEditingController();
  
  String? _fechaNac;
  String? _sexoSeleccionado;
  int? _razaSeleccionadaId;
  
  List<dynamic> _razas = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cargarRazas();
  }

  Future<void> _cargarRazas() async {
    final razas = await ApiService().obtenerRazas();
    setState(() {
      _razas = razas;
    });
  }

  Future<void> _seleccionarFecha() async {
    final DateTime? seleccion = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (seleccion != null) {
      setState(() {
        _fechaNac = "${seleccion.year}-${seleccion.month.toString().padLeft(2, '0')}-${seleccion.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _guardarMascota() async {
    if (!_formKey.currentState!.validate()) return;
    if (_razaSeleccionadaId == null || _fechaNac == null || _sexoSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, completa todos los campos obligatorios (Raza, Fecha y Sexo).'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteIdStr = prefs.getString('user_id'); 
      if (clienteIdStr == null) throw Exception("Error de sesión");
      
      final clienteId = int.parse(clienteIdStr);

      final body = {
        "nombre": _nombreCtrl.text.trim(),
        "fechaNac": _fechaNac,
        "sexo": _sexoSeleccionado, // ¡Esto ya lo estamos enviando perfecto!
        "observaciones": _observacionesCtrl.text.trim(),
        "cliente_id": clienteId,
        "raza_id": _razaSeleccionadaId,
        "estado_id": 1 
      };

      final api = ApiService();
      final respuesta = await api.crearMascota(body); 

      if (respuesta['ok'] == true) {
        if (mounted) Navigator.pop(context, true); 
      } else {
        throw Exception(respuesta['error'] ?? 'Error desconocido');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Nueva Mascota", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre de la mascota *', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 12),

            // 2. Raza (Con indicador de carga inteligente)
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(labelText: 'Raza *', border: OutlineInputBorder()),
              value: _razaSeleccionadaId,
              // Muestra un texto si la lista sigue vacía
              hint: Text(_razas.isEmpty ? 'Cargando razas...' : 'Selecciona una raza'),
              // Si la lista está vacía, ponemos items en null para que Flutter lo bloquee de forma natural
              items: _razas.isEmpty 
                  ? null 
                  : _razas.map<DropdownMenuItem<int>>((r) {
                      return DropdownMenuItem<int>(
                        value: r['clave'],
                        child: Text(r['nombre']),
                      );
                    }).toList(),
              onChanged: (val) => setState(() => _razaSeleccionadaId = val),
            ),

            InkWell(
              onTap: _seleccionarFecha,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Fecha de Nacimiento *', border: OutlineInputBorder()),
                child: Text(_fechaNac ?? 'Toca para seleccionar fecha', style: TextStyle(color: _fechaNac == null ? Colors.grey.shade600 : Colors.black)),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Sexo *', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Macho', child: Text('Macho')),
                DropdownMenuItem(value: 'Hembra', child: Text('Hembra')),
              ],
              onChanged: (val) => setState(() => _sexoSeleccionado = val),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _observacionesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alergias o preferencias (Opcional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isLoading ? null : _guardarMascota,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00695C), padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _isLoading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Guardar Mascota', style: GoogleFonts.poppins(fontSize: 16, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}