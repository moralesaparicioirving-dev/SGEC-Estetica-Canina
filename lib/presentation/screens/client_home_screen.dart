import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/agendar_cita_screen.dart';
// ¡IMPORTANTE! Ajusta esta ruta si tu archivo api_service.dart está en otra carpeta
import 'package:estetica_canina_m/services/api_service.dart'; 

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _MisMascotasView(),
    const _CitasView(),
    const _PerfilView(),
  ];

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'SGEC Cliente',
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
      ),
      body: _screens[_currentIndex],
      
      floatingActionButton: _currentIndex == 0 
          ? FloatingActionButton.extended(
              onPressed: () {
                _mostrarFormularioMascota(context);
              },
              backgroundColor: primaryColor,
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(
                'Agregar Mascota', 
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)
              ),
            )
          : _currentIndex == 1 
              ? FloatingActionButton.extended(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AgendarCitaScreen()),
                    );
                  },
                  backgroundColor: const Color(0xFF00695C),
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: Text(
                    'Agendar Cita',
                    style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                )
              : null, 

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.pets),
            label: 'Mascotas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Citas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// --- VISTA DE MASCOTAS (AHORA SÍ CONECTADA) ---

class _MisMascotasView extends StatefulWidget {
  const _MisMascotasView();

  @override
  State<_MisMascotasView> createState() => _MisMascotasViewState();
}

class _MisMascotasViewState extends State<_MisMascotasView> {
  List<Map<String, dynamic>> mascotas = [];
  bool estaCargando = false; 

  @override
  void initState() {
    super.initState();
    // Llamamos a la función automáticamente al abrir esta pantalla
    cargarMascotas();
  }

  // Función activa y conectada a tu ApiService
  Future<void> cargarMascotas() async {
    setState(() => estaCargando = true);
    
    try {
      final api = ApiService();
      final resultado = await api.obtenerMisMascotas();
      
      setState(() {
        mascotas = resultado; 
      });
    } catch (e) {
      print('Ocurrió un error al cargar: $e');
    } finally {
      setState(() => estaCargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (estaCargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (mascotas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pets, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Aún no tienes mascotas registradas',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'Usa el botón "+" para agregar a tu peludo',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: mascotas.length,
      itemBuilder: (context, index) {
        final mascota = mascotas[index];
        final nombre = mascota['nombre'] ?? 'Desconocido';
        final raza = mascota['raza'] ?? 'Raza no especificada';
        final edad = mascota['edad'] ?? '-';
        final proximaCita = mascota['proxima_cita'] ?? 'Sin cita programada';
        
        return Card(
          elevation: 4,
          shadowColor: Colors.black12,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.only(bottom: 20),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00695C).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Center(
                    child: Text(
                      nombre.isNotEmpty ? nombre[0].toUpperCase() : '🐾',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00695C),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF00695C),
                        ),
                      ),
                      Text(
                        '$raza • $edad',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: proximaCita.toString().contains('Sin') 
                              ? Colors.red.shade50 
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          proximaCita,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: proximaCita.toString().contains('Sin') 
                                ? Colors.red.shade700 
                                : Colors.green.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- VISTA DE CITAS ---

class _CitasView extends StatefulWidget {
  const _CitasView();

  @override
  State<_CitasView> createState() => _CitasViewState();
}

class _CitasViewState extends State<_CitasView> {
  List<Map<String, dynamic>> citas = [];
  bool estaCargando = false;

  @override
  Widget build(BuildContext context) {
    if (estaCargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (citas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'No tienes citas próximas',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent, 
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: citas.length,
        itemBuilder: (context, index) {
          final cita = citas[index];
          
          Color estadoColor;
          IconData estadoIcono;
          switch (cita['estado']) {
            case 'Confirmada': estadoColor = Colors.blue.shade600; estadoIcono = Icons.check_circle; break;
            case 'Completada': estadoColor = Colors.green.shade600; estadoIcono = Icons.task_alt; break;
            case 'Pendiente': default: estadoColor = Colors.orange.shade600; estadoIcono = Icons.access_time_filled;
          }

          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: estadoColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          children: [
                            Icon(estadoIcono, size: 16, color: estadoColor),
                            const SizedBox(width: 6),
                            Text(cita['estado'] ?? 'Desconocido', style: GoogleFonts.poppins(color: estadoColor, fontWeight: FontWeight.w600, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(cita['fecha'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.w500, fontSize: 13)),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 25, backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                        child: Text((cita['mascota'] ?? '?')[0], style: GoogleFonts.poppins(color: const Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 20)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cita['servicio'] ?? 'Servicio', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                            const SizedBox(height: 4),
                            Text('🐾 Mascota: ${cita['mascota'] ?? 'N/A'}', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
                            Text('👨‍🔧 Atiende: ${cita['trabajador'] ?? 'Pendiente'}', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.schedule, size: 18, color: Color(0xFF00695C)),
                        const SizedBox(width: 8),
                        Text('Hora: ${cita['hora'] ?? 'N/A'}', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: const Color(0xFF00695C))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// --- VISTA DE PERFIL ---

class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                  child: const Icon(Icons.person, size: 50, color: Color(0xFF00695C)),
                ),
                const SizedBox(height: 16),
                Text(
                  'Cargando...',
                  style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                Text(
                  '--',
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Text(
            'Ajustes de la Cuenta',
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          _crearOpcionMenu(
            icono: Icons.pets, titulo: 'Mis Mascotas', colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.history, titulo: 'Historial de Servicios', colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.notifications_none, titulo: 'Notificaciones', colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.help_outline, titulo: 'Ayuda y Soporte', colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          const SizedBox(height: 24),
          const Divider(), 
          const SizedBox(height: 24),
          _crearOpcionMenu(
            icono: Icons.logout, titulo: 'Cerrar Sesión', colorIcono: Colors.red.shade400, textoColor: Colors.red.shade400,
            alPresionar: () {},
          ),
        ],
      ),
    );
  }

  Widget _crearOpcionMenu({required IconData icono, required String titulo, required Color colorIcono, Color? textoColor, required VoidCallback alPresionar}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4), 
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: colorIcono.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icono, color: colorIcono, size: 22),
      ),
      title: Text(titulo, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: textoColor ?? Colors.black87)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: alPresionar,
    );
  }
}

// --- FORMULARIO BOTTOM SHEET ---

void _mostrarFormularioMascota(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true, 
    backgroundColor: Colors.transparent,
    builder: (context) => const _FormularioNuevaMascota(),
  );
}

class _FormularioNuevaMascota extends StatefulWidget {
  const _FormularioNuevaMascota();

  @override
  State<_FormularioNuevaMascota> createState() => _FormularioNuevaMascotaState();
}

class _FormularioNuevaMascotaState extends State<_FormularioNuevaMascota> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _edadController = TextEditingController();
  
  String? _razaSeleccionada;
  String? _sexoSeleccionado;

  final List<String> _razas = ['Mestizo', 'Pug', 'Golden Retriever', 'Bulldog', 'Chihuahua', 'Otro'];

  @override
  void dispose() {
    _nombreController.dispose();
    _edadController.dispose();
    super.dispose();
  }

  void _guardarMascota() {
    if (_formKey.currentState!.validate()) {
      print('Guardando mascota: ${_nombreController.text}, $_razaSeleccionada, ${_edadController.text}, $_sexoSeleccionado');
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🐾 Mascota agregada exitosamente'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(bottom: bottomInset),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min, 
          children: [
            Text('Nueva Mascota', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF00695C))),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nombreController,
              decoration: InputDecoration(labelText: 'Nombre de la mascota', prefixIcon: const Icon(Icons.pets), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              validator: (value) => value!.isEmpty ? 'Por favor ingresa un nombre' : null,
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(labelText: 'Raza', prefixIcon: const Icon(Icons.category), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              value: _razaSeleccionada,
              items: _razas.map((raza) => DropdownMenuItem(value: raza, child: Text(raza))).toList(),
              onChanged: (value) => setState(() => _razaSeleccionada = value),
              validator: (value) => value == null ? 'Por favor selecciona una raza' : null,
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _edadController,
              decoration: InputDecoration(labelText: 'Edad aproximada (Ej. 2 años)', prefixIcon: const Icon(Icons.cake), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              validator: (value) => value!.isEmpty ? 'Por favor ingresa la edad' : null,
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(labelText: 'Sexo', prefixIcon: const Icon(Icons.transgender), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              value: _sexoSeleccionado,
              items: const [DropdownMenuItem(value: 'Macho', child: Text('Macho')), DropdownMenuItem(value: 'Hembra', child: Text('Hembra'))],
              onChanged: (value) => setState(() => _sexoSeleccionado = value),
              validator: (value) => value == null ? 'Por favor selecciona el sexo' : null,
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00695C), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: _guardarMascota,
                child: Text('Guardar Mascota', style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}