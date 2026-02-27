import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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

class _AgendaView extends StatelessWidget {
  const _AgendaView();

  @override
  Widget build(BuildContext context) {
    // Datos de prueba para la agenda del trabajador de HOY
    final List<Map<String, dynamic>> agendaHoy = [
      {
        'hora': '09:00 AM',
        'mascota': 'Max (Golden Retriever)',
        'cliente': 'Jesús C.',
        'servicio': 'Baño y Corte de Pelo',
        'estado': 'Pendiente',
      },
      {
        'hora': '11:30 AM',
        'mascota': 'Luna (Gato)',
        'cliente': 'María L.',
        'servicio': 'Corte de uñas',
        'estado': 'Pendiente',
      },
      {
        'hora': '02:00 PM',
        'mascota': 'Rocky (Pug)',
        'cliente': 'Carlos V.',
        'servicio': 'Limpieza dental',
        'estado': 'Pendiente',
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado de la pantalla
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
          
          // Lista de citas
          Expanded(
            child: ListView.builder(
              itemCount: agendaHoy.length,
              itemBuilder: (context, index) {
                final cita = agendaHoy[index];
                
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
                        // Fila superior: Hora y Estado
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
                                    cita['hora'],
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
                                cita['estado'],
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
                        
                        // Información de la mascota y el servicio
                        Text(
                          cita['servicio'],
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
                              'Mascota: ${cita['mascota']}',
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
                              'Cliente: ${cita['cliente']}',
                              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Botón de acción para el trabajador
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // Aquí irá la lógica para cambiar el estado en la base de datos
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Servicio marcado como completado.', style: GoogleFonts.poppins()),
                                  backgroundColor: const Color(0xFF00695C),
                                ),
                              );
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

class _HistorialView extends StatelessWidget {
  const _HistorialView();

  @override
  Widget build(BuildContext context) {
    // Datos de prueba: Servicios completados recientemente
    final List<Map<String, dynamic>> historial = [
      {
        'fecha': '26 Feb 2026',
        'hora': '04:00 PM',
        'mascota': 'Boby (Beagle)',
        'servicio': 'Baño Antipulgas',
        'estado': 'Completado',
      },
      {
        'fecha': '25 Feb 2026',
        'hora': '10:30 AM',
        'mascota': 'Mia (Husky)',
        'servicio': 'Deslanado y Baño',
        'estado': 'Completado',
      },
      {
        'fecha': '24 Feb 2026',
        'hora': '01:15 PM',
        'mascota': 'Thor (Bulldog)',
        'servicio': 'Corte de uñas',
        'estado': 'Completado',
      },
      {
        'fecha': '23 Feb 2026',
        'hora': '11:00 AM',
        'mascota': 'Pelusa (Gato)',
        'servicio': 'Baño y Corte',
        'estado': 'Completado',
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          // Encabezado
          Text(
            'Historial de Servicios',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF00695C),
            ),
          ),
          Text(
            'Tus trabajos recientes finalizados con éxito:',
            style: GoogleFonts.poppins(
              fontSize: 15,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 20),
          
          // Lista compacta de historial
          Expanded(
            child: ListView.builder(
              itemCount: historial.length,
              itemBuilder: (context, index) {
                final item = historial[index];
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 1, // Elevación bajita para que se vea sutil
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    // Ícono circular a la izquierda
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle, color: Colors.green),
                    ),
                    // Título principal (El servicio)
                    title: Text(
                      item['servicio'],
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    // Subtítulo con la info extra
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '🐾 ${item['mascota']}',
                          style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '📅 ${item['fecha']} • ${item['hora']}',
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500),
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