import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/services/api_service.dart';// Asegúrate de que el nombre del archivo coincida con el tuyo

class WorkerHomeScreen extends StatefulWidget {
  const WorkerHomeScreen({super.key});

  @override
  State<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends State<WorkerHomeScreen> {
  // Esta variable controla qué pestaña está iluminada
  int _selectedIndex = 0;

  // Lista de las 3 pantallas que construiremos
  final List<Widget> _screens = [
    const _AgendaView(),
    const _HistorialView(),
    const _PerfilTrabajadorView(),
  ];

  // Función que cambia de pestaña al hacer clic
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100, // Un fondo ligeramente gris para el trabajador
      
      // Aquí mostramos la pantalla seleccionada
      body: SafeArea(
        child: _screens[_selectedIndex],
      ),
      
      // La barra de navegación inferior exclusiva del trabajador
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: const Color(0xFF00695C), // Verde oscuro institucional
        unselectedItemColor: Colors.grey.shade400,
        backgroundColor: Colors.white,
        elevation: 10,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Mi Agenda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Historial',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------
// VISTAS DE PRUEBA (Placeholders) - Aquí trabajaremos en los siguientes pasos
// ------------------------------------------------------------------------

class _AgendaView extends StatefulWidget {
  const _AgendaView();

  @override
  State<_AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<_AgendaView> {
  List<dynamic> citasReales = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarCitasDesdeDjango();
  }

  void cargarCitasDesdeDjango() async {
    try {
      final todasLasCitas = await ApiService().obtenerCitas();
      
      // Filtramos para ocultar las que ya están completadas
      final citasPendientes = todasLasCitas.where((cita) {
        final estado = cita['estado']?.toString().toLowerCase() ?? '';
        return !estado.contains('completado') && !estado.contains('finalizado');
      }).toList();

      setState(() {
        citasReales = citasPendientes; // Usamos la lista ya filtrada
        cargando = false;
      });
    } catch (e) {
      setState(() {
        cargando = false;
      });
      print("Error al cargar citas: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            'Hola, Equipo 👋',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF00695C),
            ),
          ),
          Text(
            'Estas son tus citas asignadas para hoy:',
            style: GoogleFonts.poppins(
              fontSize: 15,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 20),
          
          // --- AQUÍ OCURRE LA MAGIA DINÁMICA ---
          Expanded(
            child: cargando 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))) // Ruedita de carga
              : citasReales.isEmpty 
                ? Center(
                    child: Text(
                      'No hay citas pendientes. ¡Tómate un descanso!',
                      style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ) // Mensaje si la lista viene vacía
                : ListView.builder(
                    itemCount: citasReales.length,
                    itemBuilder: (context, index) {
                      final cita = citasReales[index];
                      
                      // OJO: Si Django manda las variables con otro nombre (ej. "mascota__nombre"), 
                      // aquí se pondrá "Desconocido". Lo ajustaremos si hace falta.
                      final hora = cita['hora']?.toString() ?? '--:--';
                      final estado = cita['estado']?.toString() ?? 'Pendiente';
                      final servicio = cita['servicio']?.toString() ?? 'Servicio General';
                      final mascota = cita['mascota']?.toString() ?? 'Desconocida';
                      final cliente = cita['cliente']?.toString() ?? 'Desconocido';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF00695C).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.access_time, size: 16, color: Color(0xFF00695C)),
                                        const SizedBox(width: 6),
                                        Text(
                                          hora,
                                          style: GoogleFonts.poppins(
                                            color: const Color(0xFF00695C),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      estado,
                                      style: GoogleFonts.poppins(
                                        color: Colors.orange.shade800,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              Text(
                                servicio,
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.pets, size: 18, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Mascota: $mascota',
                                    style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 18, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Cliente: $cliente',
                                    style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // --- PEGA ESTO EN SU LUGAR ---
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    // 1. Mostramos indicador de que está cargando
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Guardando...')),
                                    );

                                    // 2. Extraemos el ID de la cita (Django suele mandarlo como 'clave')
                                    final idCita = cita['clave'] ?? cita['id'];

                                    if (idCita != null) {
                                      // 3. Llamamos al servidor usando ApiService
                                      final exito = await ApiService().completarServicio(idCita);

                                      // Ocultamos el mensaje de "Guardando..."
                                      ScaffoldMessenger.of(context).hideCurrentSnackBar();

                                      if (exito) {
                                        // 4. Recargamos la lista para que desaparezca la tarjeta
                                        cargarCitasDesdeDjango();
                                        
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('¡Servicio marcado como Completado!', style: GoogleFonts.poppins()),
                                            backgroundColor: const Color(0xFF00695C),
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Error al actualizar el estado'), backgroundColor: Colors.red),
                                        );
                                      }
                                    } else {
                                      print("Error: No se encontró el ID de la cita");
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00695C),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.check_circle_outline),
                                  label: Text(
                                    'Completar Servicio',
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              // ------------------------------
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

class _HistorialView extends StatefulWidget {
  const _HistorialView();

  @override
  State<_HistorialView> createState() => _HistorialViewState();
}

class _HistorialViewState extends State<_HistorialView> {
  List<dynamic> historialReal = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarHistorial();
  }

  void cargarHistorial() async {
    try {
      // Reutilizamos la misma petición a tu servidor
      final todasLasCitas = await ApiService().obtenerCitas();
      
      // Filtramos para quedarnos SOLO con las terminadas
      final citasCompletadas = todasLasCitas.where((cita) {
        final estado = cita['estado']?.toString().toLowerCase() ?? '';
        return estado.contains('completado') || estado.contains('finalizado');
      }).toList();

      setState(() {
        historialReal = citasCompletadas;
        cargando = false;
      });
    } catch (e) {
      setState(() {
        cargando = false;
      });
      print("Error al cargar historial: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            'Historial de Servicios',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF00695C),
            ),
          ),
          Text(
            'Trabajos que ya finalizaste:',
            style: GoogleFonts.poppins(
              fontSize: 15,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 20),
          
          Expanded(
            child: cargando 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00695C)))
              : historialReal.isEmpty 
                ? Center(
                    child: Text(
                      'Aún no tienes servicios completados en tu historial.',
                      style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    itemCount: historialReal.length,
                    itemBuilder: (context, index) {
                      final cita = historialReal[index];
                      
                      // Ajustamos las variables al formato de Django
                      final fecha = cita['fecha']?.toString() ?? 'Sin fecha';
                      final hora = cita['hora']?.toString() ?? '--:--';
                      final mascota = cita['mascota']?.toString() ?? 'Mascota desconocida';
                      final servicio = cita['servicio']?.toString() ?? 'Servicio General';
                      final estado = cita['estado']?.toString() ?? 'Completado';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                            child: const Icon(Icons.check_circle, color: Color(0xFF00695C)),
                          ),
                          title: Text(
                            '$mascota - $servicio',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '$fecha a las $hora',
                                style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                estado,
                                style: GoogleFonts.poppins(
                                  fontSize: 12, 
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF00695C)
                                ),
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

class _PerfilTrabajadorView extends StatelessWidget {
  const _PerfilTrabajadorView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // 1. Foto de Perfil y Datos del Empleado
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                  child: const Icon(
                    Icons.badge, // Ícono de credencial/gafete para el staff
                    size: 45,
                    color: Color(0xFF00695C),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Carlos Veterinario', // Nombre del trabajador
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  'Especialista en Estética', // Su puesto
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF00695C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'carlos.v@esteticacanina.com',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          
          // 2. Título de la sección de Menú
          Text(
            'Panel de Control',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          
          // 3. Opciones del Menú (Enfocadas al empleado)
          _crearOpcionMenu(
            icono: Icons.schedule,
            titulo: 'Mis Horarios de Trabajo',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.bar_chart,
            titulo: 'Estadísticas y Rendimiento',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.notifications_active_outlined,
            titulo: 'Notificaciones de Citas',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 24),
          
          // 4. Botón de Cerrar Sesión
          _crearOpcionMenu(
            icono: Icons.logout,
            titulo: 'Cerrar Sesión',
            colorIcono: Colors.red.shade400,
            textoColor: Colors.red.shade400,
            alPresionar: () {
              // Aquí después agregaremos la lógica para volver al Login
            },
          ),
        ],
      ),
    );
  }

  // 🔥 Nuestro "Molde" reutilizable (igual que en el cliente)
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
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: textoColor ?? Colors.black87,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: alPresionar,
    );
  }
}