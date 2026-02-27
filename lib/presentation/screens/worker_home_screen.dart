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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_month, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Pantalla de Mi Agenda', 
            style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade600)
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Pantalla de Historial', 
            style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade600)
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
          Icon(Icons.person, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Pantalla de Perfil Trabajador', 
            style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade600)
          ),
        ],
      ),
    );
  }
}