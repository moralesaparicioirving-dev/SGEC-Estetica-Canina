import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/agendar_cita_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  // Índice actual para saber qué pestaña está seleccionada
  int _currentIndex = 0;

  // Lista de las pantallas/vistas que mostraremos según la pestaña seleccionada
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
      // Mostramos la vista correspondiente al índice seleccionado
      body: _screens[_currentIndex],
      
      // 👇 NUEVO CÓDIGO: Botón Flotante condicionado 👇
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
          : null, // Si no es la pestaña 0, no mostramos el botón
      // 👆 FIN DEL NUEVO CÓDIGO 👆

      // Aquí construimos el menú de navegación inferior
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          // Actualizamos el estado para redibujar la pantalla con la nueva vista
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

// --- VISTAS INTERNAS (Más adelante las moveremos a sus propios archivos) ---

class _MisMascotasView extends StatelessWidget {
  const _MisMascotasView();

  @override
  Widget build(BuildContext context) {
    // Datos de prueba (Dummy Data) para visualizar nuestra UI
    final List<Map<String, dynamic>> mascotas = [
      {
        'nombre': 'Max',
        'raza': 'Golden Retriever',
        'edad': '2 años',
        // Usamos imágenes de prueba de Unsplash
        'imagen': 'https://images.unsplash.com/photo-1552053831-71594a27632d?auto=format&fit=crop&w=300&q=80',
        'proxima_cita': '15 Oct - Baño y Corte'
      },
      {
        'nombre': 'Luna',
        'raza': 'Pug',
        'edad': '4 años',
        'imagen': 'https://images.unsplash.com/photo-1517849845537-4d257902454a?auto=format&fit=crop&w=300&q=80',
        'proxima_cita': 'Sin cita programada'
      },
      {
        'nombre': 'Rocky',
        'raza': 'Bulldog Francés',
        'edad': '1 año',
        'imagen': 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee?auto=format&fit=crop&w=300&q=80',
        'proxima_cita': '20 Oct - Corte de uñas'
      },
    ];

    // ListView.builder es la forma más optimizada de renderizar listas en Flutter
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: mascotas.length,
      itemBuilder: (context, index) {
        final mascota = mascotas[index];
        
        return Card(
          elevation: 4,
          shadowColor: Colors.black12,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.only(bottom: 20),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // 1. Foto de la mascota con bordes redondeados
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.network(
                    mascota['imagen'],
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    // Si falla el internet o la imagen, mostramos un ícono por defecto
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 90,
                      height: 90,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.pets, color: Colors.grey, size: 40),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // 2. Información de la mascota
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mascota['nombre'],
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF00695C), // Tu color principal
                        ),
                      ),
                      Text(
                        '${mascota['raza']} • ${mascota['edad']}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // 3. Etiqueta (Chip) del estado de su cita
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          // Cambiamos el color dependiendo de si tiene cita o no
                          color: mascota['proxima_cita'].toString().contains('Sin') 
                              ? Colors.red.shade50 
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          mascota['proxima_cita'],
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: mascota['proxima_cita'].toString().contains('Sin') 
                                ? Colors.red.shade700 
                                : Colors.green.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 4. Flecha indicadora de navegación
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CitasView extends StatelessWidget {
  const _CitasView();

  @override
  Widget build(BuildContext context) {
    // Datos de prueba (Dummy Data)
    final List<Map<String, dynamic>> citas = [
      {'mascota': 'Max', 'servicio': 'Baño y Corte', 'fecha': '15 Oct 2024', 'hora': '10:00 AM', 'estado': 'Confirmada', 'trabajador': 'Carlos V.'},
      {'mascota': 'Rocky', 'servicio': 'Corte de uñas', 'fecha': '20 Oct 2024', 'hora': '04:30 PM', 'estado': 'Pendiente', 'trabajador': 'Por asignar'},
      {'mascota': 'Luna', 'servicio': 'Baño antipulgas', 'fecha': '02 Sep 2024', 'hora': '11:00 AM', 'estado': 'Completada', 'trabajador': 'Ana G.'},
    ];

    return Scaffold(
      // Mantenemos el fondo transparente para que respete el diseño general
      backgroundColor: Colors.transparent, 
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: citas.length,
        itemBuilder: (context, index) {
          final cita = citas[index];
          // ... (Aquí va todo el código de los colores y la Card que ya tenías, no lo borres, déjalo igualito)
          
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
                            Text(cita['estado'], style: GoogleFonts.poppins(color: estadoColor, fontWeight: FontWeight.w600, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(cita['fecha'], style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.w500, fontSize: 13)),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 25, backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                        child: Text(cita['mascota'][0], style: GoogleFonts.poppins(color: const Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 20)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cita['servicio'], style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                            const SizedBox(height: 4),
                            Text('🐾 Mascota: ${cita['mascota']}', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
                            Text('👨‍🔧 Atiende: ${cita['trabajador']}', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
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
                        Text('Hora: ${cita['hora']}', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: const Color(0xFF00695C))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      
      // ¡Aquí está el botón flotante que nos llevará a la nueva pantalla!
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Esta es la ruta para navegar a la nueva pantalla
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
      ),
    );
  }
}

class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // 1. Foto de Perfil y Datos del Cliente
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                  child: const Icon(
                    Icons.person,
                    size: 50,
                    color: Color(0xFF00695C),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Jesús Cliente', // Aquí irá el nombre real desde la BD
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  'jesus@correo.com',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          
          // 2. Título de la sección de Menú
          Text(
            'Ajustes de la Cuenta',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          
          // 3. Opciones del Menú usando nuestro "Molde" (Widget Auxiliar)
          _crearOpcionMenu(
            icono: Icons.pets,
            titulo: 'Mis Mascotas',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {
              // Navegar a la pantalla de mascotas
            },
          ),
          _crearOpcionMenu(
            icono: Icons.history,
            titulo: 'Historial de Servicios',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.notifications_none,
            titulo: 'Notificaciones',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          _crearOpcionMenu(
            icono: Icons.help_outline,
            titulo: 'Ayuda y Soporte',
            colorIcono: const Color(0xFF00695C),
            alPresionar: () {},
          ),
          
          const SizedBox(height: 24),
          const Divider(), // Una línea separadora sutil
          const SizedBox(height: 24),
          
          // 4. Botón de Cerrar Sesión (Destacado en rojo)
          _crearOpcionMenu(
            icono: Icons.logout,
            titulo: 'Cerrar Sesión',
            colorIcono: Colors.red.shade400,
            textoColor: Colors.red.shade400,
            alPresionar: () {
              // Lógica para regresar a la pantalla de Login
            },
          ),
        ],
      ),
    );
  }

  // 🔥 TÉCNICA PRO: Nuestro "Molde" para no repetir código
  Widget _crearOpcionMenu({
    required IconData icono,
    required String titulo,
    required Color colorIcono,
    Color? textoColor,
    required VoidCallback alPresionar,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4), // Un poco de espacio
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

// Función para mostrar el modal de abajo hacia arriba
void _mostrarFormularioMascota(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true, // Permite que el modal suba si el teclado se abre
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
  // Clave global para validar el formulario (Requerimiento RF-M02)
  final _formKey = GlobalKey<FormState>();

  // Controladores de los campos
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _edadController = TextEditingController();
  
  // Variables para los selectores (dropdowns)
  String? _razaSeleccionada;
  String? _sexoSeleccionado;

  // Lista predefinida de razas de ejemplo (RF-M02)
  final List<String> _razas = ['Mestizo', 'Pug', 'Golden Retriever', 'Bulldog', 'Chihuahua', 'Otro'];

  @override
  void dispose() {
    _nombreController.dispose();
    _edadController.dispose();
    super.dispose();
  }

  void _guardarMascota() {
    // Validamos que todos los campos obligatorios estén llenos (RF-M02)
    if (_formKey.currentState!.validate()) {
      // Si todo es válido, aquí conectaremos con tu base de datos después
      print('Guardando mascota: ${_nombreController.text}, $_razaSeleccionada, ${_edadController.text}, $_sexoSeleccionado');
      
      // Cerramos el formulario modal
      Navigator.pop(context);
      
      // Mostramos un mensaje de éxito
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🐾 Mascota agregada exitosamente'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos el espacio del teclado para empujar el formulario hacia arriba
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
          mainAxisSize: MainAxisSize.min, // Ocupa solo el espacio necesario
          children: [
            Text(
              'Nueva Mascota',
              style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF00695C)),
            ),
            const SizedBox(height: 20),
            
            // 1. Nombre de la mascota
            TextFormField(
              controller: _nombreController,
              decoration: InputDecoration(
                labelText: 'Nombre de la mascota',
                prefixIcon: const Icon(Icons.pets),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              validator: (value) => value!.isEmpty ? 'Por favor ingresa un nombre' : null,
            ),
            const SizedBox(height: 15),

            // 2. Raza (Selección desde lista - RF-M02)
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Raza',
                prefixIcon: const Icon(Icons.category),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              value: _razaSeleccionada,
              items: _razas.map((raza) => DropdownMenuItem(value: raza, child: Text(raza))).toList(),
              onChanged: (value) => setState(() => _razaSeleccionada = value),
              validator: (value) => value == null ? 'Por favor selecciona una raza' : null,
            ),
            const SizedBox(height: 15),

            // 3. Edad aproximada
            TextFormField(
              controller: _edadController,
              decoration: InputDecoration(
                labelText: 'Edad aproximada (Ej. 2 años)',
                prefixIcon: const Icon(Icons.cake),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              validator: (value) => value!.isEmpty ? 'Por favor ingresa la edad' : null,
            ),
            const SizedBox(height: 15),

            // 4. Sexo (Macho/Hembra - RF-M02)
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Sexo',
                prefixIcon: const Icon(Icons.transgender),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              value: _sexoSeleccionado,
              items: const [
                DropdownMenuItem(value: 'Macho', child: Text('Macho')),
                DropdownMenuItem(value: 'Hembra', child: Text('Hembra')),
              ],
              onChanged: (value) => setState(() => _sexoSeleccionado = value),
              validator: (value) => value == null ? 'Por favor selecciona el sexo' : null,
            ),
            const SizedBox(height: 25),

            // Botón Guardar
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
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