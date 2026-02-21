import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WorkerHomeScreen extends StatefulWidget {
  const WorkerHomeScreen({super.key});

  @override
  State<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends State<WorkerHomeScreen> {
  int _currentIndex = 0;

  // Vistas específicas para el rol de Trabajador/Groomer
  final List<Widget> _screens = [
    const _AgendaView(),
    const _ServiciosView(),
    const _PerfilTrabajadorView(),
  ];

  @override
  Widget build(BuildContext context) {
    // Usamos el color naranja que definimos para el trabajador
    final workerColor = Colors.orange.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Portal Trabajador',
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: workerColor,
        elevation: 0,
      ),
      body: _screens[_currentIndex],
      
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: workerColor,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Mi Agenda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.content_cut),
            label: 'Servicios',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.badge),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// --- VISTAS INTERNAS DEL TRABAJADOR ---

class _AgendaView extends StatelessWidget {
  const _AgendaView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_month, size: 60, color: Colors.orange.shade700),
          const SizedBox(height: 16),
          Text(
            'Citas de Hoy',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _ServiciosView extends StatelessWidget {
  const _ServiciosView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.content_cut, size: 60, color: Colors.orange.shade700),
          const SizedBox(height: 16),
          Text(
            'Historial de Servicios',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.badge, size: 60, color: Colors.orange.shade700),
          const SizedBox(height: 16),
          Text(
            'Perfil Empleado',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}