import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';

class WorkerHomeScreen extends StatefulWidget {
  const WorkerHomeScreen({super.key});

  @override
  State<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends State<WorkerHomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const _AgendaView(),
    const _HistorialView(),
    const _PerfilTrabajadorView(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: _screens[_selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Historial',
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

// -----------------------------------------------------------------------------
// PANTALLA 1: AGENDA DEL TRABAJADOR
// -----------------------------------------------------------------------------
class _AgendaView extends StatefulWidget {
  const _AgendaView();

  @override
  State<_AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<_AgendaView> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _citas = [];

  @override
  void initState() {
    super.initState();
    _cargarCitas();
  }

Future<void> _cargarCitas() async {
    setState(() => _isLoading = true);
    final api = ApiService();

    // Descargamos las citas y el catálogo
    final citasRecibidas = await api.obtenerCitas();
    final catalogo = await api.obtenerServicios(); 

    // Cruzamos los datos para inyectar la duración
    for (var cita in citasRecibidas) {
      if (cita['servicios'] != null) {
        for (var servicioCita in cita['servicios']) {
          if (servicioCita['duracion'] == null) {
            final servicioEncontrado = catalogo.firstWhere(
              (s) => s['clave'] == servicioCita['id'], 
              orElse: () => <String, dynamic>{}
            );
            servicioCita['duracion'] = servicioEncontrado['tiempoestimado'] ?? '--';
          }
        }
      }
    }

    setState(() {
      _citas = citasRecibidas; // ¡CORREGIDO! Usamos _citas en lugar de _citasDelDia
      _isLoading = false;
    });
  }

  Future<void> _cambiarEstado(int idCita, int nuevoEstadoId, String nombreEstado) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cambiando a $nombreEstado...')),
    );

    final exito = await _apiService.actualizarEstadoCita(idCita, nuevoEstadoId);

    if (exito) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Estado actualizado!'), backgroundColor: Colors.green),
        );
      }
      _cargarCitas();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al actualizar el estado'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_citas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.thumb_up, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              '¡Día libre! No hay citas pendientes.',
              style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tu Agenda',
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _citas.length,
              itemBuilder: (context, index) {
                final cita = _citas[index];
                
                // ¡AQUÍ ESTÁ LA CORRECCIÓN! Buscamos la palabra 'clave'
                final dynamic rawId = cita['clave'];
                final int idCita = rawId != null ? int.tryParse(rawId.toString()) ?? 0 : 0;
                
                final nombreMascota = cita['mascota_nombre'] ?? cita['mascota_id'].toString(); 
                final fecha = cita['fecha'] ?? 'Sin fecha';
                final hora = cita['hora'] ?? 'Sin hora';
                
                // ¡AQUÍ ESTÁ LA CORRECCIÓN! Buscamos la palabra 'estado'
                final estadoActual = cita['estado'] ?? 'Desconocido';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.pets, color: Theme.of(context).colorScheme.primary),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Mascota: $nombreMascota', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text('Fecha: $fecha - Hora: $hora', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 13)),
                              const SizedBox(height: 4),
                              Text('Estado: $estadoActual', style: GoogleFonts.poppins(color: Colors.orange.shade800, fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        
                        PopupMenuButton<int>(
                          icon: const Icon(Icons.edit_note, color: Colors.blueAccent, size: 32),
                          tooltip: 'Cambiar Estado',
                          onSelected: (int nuevoEstadoId) {
                            if (idCita == 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Error: Cita sin ID válido'), backgroundColor: Colors.orange),
                              );
                              return;
                            }
                            
                            // ¡AQUÍ ESTÁ LA MAGIA! Nombres de acuerdo a los IDs reales de tu BD
                            String nombre = '';
                            switch(nuevoEstadoId) {
                              case 1: nombre = 'Pendiente'; break;
                              case 2: nombre = 'Confirmada'; break;
                              case 3: nombre = 'En Proceso'; break;   // ID 3 real
                              case 4: nombre = 'Completada'; break;   // ID 4 real
                              case 6: nombre = 'Reprogramada'; break;
                            }
                            _cambiarEstado(idCita, nuevoEstadoId, nombre);
                          },
                          itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
                            const PopupMenuItem<int>(value: 1, child: Text('Pendiente')),
                            const PopupMenuItem<int>(value: 2, child: Text('Confirmada')),
                            const PopupMenuItem<int>(value: 3, child: Text('En Proceso')),
                            const PopupMenuItem<int>(value: 4, child: Text('Completada')),
                            const PopupMenuItem<int>(value: 6, child: Text('Reprogramada')),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PANTALLA 2: HISTORIAL
// -----------------------------------------------------------------------------
class _HistorialView extends StatefulWidget {
  const _HistorialView();

  @override
  State<_HistorialView> createState() => _HistorialViewState();
}

class _HistorialViewState extends State<_HistorialView> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _citasCompletadas = [];

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    setState(() => _isLoading = true);
    final citasRecibidas = await _apiService.obtenerCitas();
    
    setState(() {
      // Usamos la llave 'estado' aquí también
      _citasCompletadas = citasRecibidas.where((cita) => cita['estado_id'] == 3 || cita['estado'] == 'Completado').toList(); 
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_citasCompletadas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Aún no has completado servicios.',
              style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Servicios Completados',
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _citasCompletadas.length,
              itemBuilder: (context, index) {
                final cita = _citasCompletadas[index];
                final nombreMascota = cita['mascota_nombre'] ?? cita['mascota_id'].toString(); 
                final fecha = cita['fecha'] ?? 'Sin fecha';
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: Colors.green.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 1,
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: Colors.green, size: 36),
                    title: Text('Mascota: $nombreMascota', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    subtitle: Text('Completado el $fecha', style: GoogleFonts.poppins(fontSize: 13)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PANTALLA 3: PERFIL DEL TRABAJADOR
// -----------------------------------------------------------------------------
class _PerfilTrabajadorView extends StatelessWidget {
  const _PerfilTrabajadorView();

  Future<void> _cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mi Perfil',
            style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.blueAccent,
                  child: Icon(Icons.person, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text('Miembro del Equipo', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600)),
                Text('Groomer Profesional', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade600)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 24),
          
          _crearOpcionMenu(
            icono: Icons.logout,
            titulo: 'Cerrar Sesión',
            colorIcono: Colors.red.shade400,
            textoColor: Colors.red.shade400,
            alPresionar: () => _cerrarSesion(context),
          ),
        ],
      ),
    );
  }

  Widget _crearOpcionMenu({
    required IconData icono,
    required String titulo,
    required Color colorIcono,
    Color? textoColor,
    required VoidCallback alPresionar,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colorIcono.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icono, color: colorIcono, size: 22),
      ),
      title: Text(
        titulo,
        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: textoColor ?? Colors.black87),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: alPresionar,
    );
  }
}