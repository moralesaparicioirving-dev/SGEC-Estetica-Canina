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
  bool _isLoading = true; // Mantenemos _isLoading por compatibilidad
  List<dynamic> _citas = [];

  @override
  void initState() {
    super.initState();
    _cargarCitas();
  }

  // --- NUEVO MÉTODO AJUSTADO ---
  Future<void> _cargarCitas() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt('empleado_id');
      
      if (id != null) {
        final citas = await _apiService.obtenerCitasEstilista(id);
        if (mounted) {
          setState(() {
            _citas = citas;
            _isLoading = false;
          });
        }
      } else {
        // Si no hay ID, detenemos el cargador
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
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
      _cargarCitas(); // Recargamos usando la nueva función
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
                
                final dynamic rawId = cita['clave'];
                final int idCita = rawId != null ? int.tryParse(rawId.toString()) ?? 0 : 0;
                
                final nombreMascota = cita['mascota_nombre'] ?? cita['mascota_id']?.toString() ?? 'Mascota'; 
                final fecha = cita['fecha'] ?? 'Sin fecha';
                final hora = cita['hora'] ?? 'Sin hora';
                final estadoActual = cita['estado'] ?? 'Desconocido';

                // Si tu API también devuelve los nombres de los servicios como mencionaste
                final serviciosNombres = cita['servicios_nombres'] ?? 'Servicio general';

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
                              Text('Servicios: $serviciosNombres', style: GoogleFonts.poppins(color: Colors.black87, fontSize: 13)),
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
                            
                            String nombre = '';
                            switch(nuevoEstadoId) {
                              case 1: nombre = 'Pendiente'; break;
                              case 2: nombre = 'Confirmada'; break;
                              case 3: nombre = 'En Proceso'; break;
                              case 4: nombre = 'Completada'; break;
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
  const _HistorialView({Key? key}) : super(key: key);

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
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt('empleado_id');
      
      if (id != null) {
        // Asumiendo que tu función obtenerJornadaEstilista también trae el historial si le pasas el parámetro correcto, 
        // o si tienes una función específica para el historial úsala aquí.
        final historial = await _apiService.obtenerJornadaEstilista(id); 
        if (mounted) {
          setState(() {
            _citasCompletadas = historial;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- NUEVA FUNCIÓN PARA CAMBIAR EL ESTADO ---
  Future<void> _cambiarEstadoCita(int idCita, int nuevoEstadoId) async {
    // Mostramos un indicador de carga rápido en pantalla
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Actualizando estado...'), duration: Duration(seconds: 1)),
    );

    bool exito = await _apiService.actualizarEstadoCita(idCita, nuevoEstadoId);
    
    if (exito) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Estado corregido exitosamente!'), backgroundColor: Colors.green),
        );
        _cargarHistorial(); // Recargamos la lista automáticamente
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al cambiar el estado.'), backgroundColor: Colors.red),
        );
      }
    }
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
              'No hay historial disponible.',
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
            'Historial de Servicios',
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          Expanded(
            // Agregamos RefreshIndicator para que puedan arrastrar hacia abajo para recargar
            child: RefreshIndicator(
              onRefresh: _cargarHistorial,
              child: ListView.builder(
                itemCount: _citasCompletadas.length,
                itemBuilder: (context, index) {
                  final cita = _citasCompletadas[index];
                  final idCita = cita['clave']; // Asegúrate de que tu backend manda 'clave'
                  final nombreMascota = cita['mascota_nombre'] ?? 'Mascota'; 
                  final fecha = cita['fecha'] ?? 'Sin fecha';
                  final estadoActual = cita['estado'] ?? 'Completada';

                  // Lógica visual dependiendo del estado
                  Color colorCard;
                  IconData iconCard;
                  Color colorIcon;

                  if (estadoActual == 'Cancelada') {
                    colorCard = Colors.red.shade50;
                    iconCard = Icons.cancel;
                    colorIcon = Colors.red;
                  } else if (estadoActual == 'Reprogramada') {
                    colorCard = Colors.orange.shade50;
                    iconCard = Icons.edit_calendar;
                    colorIcon = Colors.orange;
                  } else if (estadoActual == 'No asistió') {
                    colorCard = Colors.grey.shade200;
                    iconCard = Icons.person_off;
                    colorIcon = Colors.grey.shade700;
                  } else {
                    colorCard = Colors.green.shade50;
                    iconCard = Icons.check_circle;
                    colorIcon = Colors.green;
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: colorCard,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 1,
                    child: ListTile(
                      leading: Icon(iconCard, color: colorIcon, size: 36),
                      title: Text(
                        'Mascota: $nombreMascota', 
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600)
                      ),
                      subtitle: Text(
                        'Estado: $estadoActual\nFecha: $fecha', 
                        style: GoogleFonts.poppins(fontSize: 13)
                      ),
                      isThreeLine: true,
                      // --- MAGIA AQUÍ: El menú de opciones para corregir ---
                      trailing: PopupMenuButton<int>(
                        icon: Icon(Icons.edit, color: Colors.grey.shade700),
                        tooltip: 'Corregir estado',
                        onSelected: (int nuevoEstadoId) {
                          _cambiarEstadoCita(idCita, nuevoEstadoId);
                        },
                        itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
                          const PopupMenuItem<int>(
                            value: 4, // ID de Completada
                            child: Text('Marcar como Completada'),
                          ),
                          const PopupMenuItem<int>(
                            value: 6, // ID de Reprogramada
                            child: Text('Marcar como Reprogramada'),
                          ),
                          const PopupMenuItem<int>(
                            value: 7, // ID de No asistió
                            child: Text('Marcar como No asistió'),
                          ),
                          // Si deseas permitir que marquen como Cancelada desde aquí, descomenta esto:
                          // const PopupMenuItem<int>(
                          //   value: 5,
                          //   child: Text('Marcar como Cancelada'),
                          // ),
                        ],
                      ),
                    ),
                  );
                },
              ),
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