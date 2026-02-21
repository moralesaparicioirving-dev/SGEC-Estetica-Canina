import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.calendar_today, size: 60, color: Color(0xFF00695C)),
          const SizedBox(height: 16),
          Text(
            'Gestión de Citas',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.person_outline, size: 60, color: Color(0xFF00695C)),
          const SizedBox(height: 16),
          Text(
            'Mi Perfil',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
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