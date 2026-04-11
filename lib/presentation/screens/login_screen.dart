import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/client_home_screen.dart';
import 'package:estetica_canina_m/presentation/screens/worker_home_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Variable para controlar qué tipo de usuario se está logueando.
  // true = Cliente, false = Trabajador/Groomer
  bool isClientLogin = true;

  // Controladores de texto
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController(); // <- NUEVO

  bool _estaCargando = false; 

  @override
  void dispose() {
    _usuarioController.dispose();
    _passwordController.dispose();
    _telefonoController.dispose(); // No olvides limpiar este también
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Cabecera Curva con Custom Background
            Container(
              height: 300,
              decoration: BoxDecoration(
                color: isClientLogin ? primaryColor : Colors.orange.shade700,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(50),
                  bottomRight: Radius.circular(50),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    Icon(
                      isClientLogin ? Icons.pets : Icons.content_cut,
                      size: 80,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'SGEC Móvil',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      isClientLogin ? '¡Bienvenido de nuevo!' : 'Portal de Trabajadores',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 30),

            // 2. Selector de Rol (Toggle)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          isClientLogin = true;
                          // Limpiamos los campos al cambiar de modo
                          _usuarioController.clear();
                          _passwordController.clear();
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isClientLogin ? primaryColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Center(
                            child: Text(
                              'Soy Cliente',
                              style: TextStyle(
                                color: isClientLogin ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          isClientLogin = false;
                          _telefonoController.clear(); // Limpiamos el teléfono
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isClientLogin ? Colors.orange.shade700 : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Center(
                            child: Text(
                              'Soy Estilista',
                              style: TextStyle(
                                color: !isClientLogin ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // 3. Formulario de Inicio de Sesión Dinámico
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  // --- SI ES CLIENTE ---
                  if (isClientLogin) ...[
                    _buildTextField(
                      controller: _telefonoController,
                      hintText: 'Número de teléfono (Ej. 6641234567)',
                      icon: Icons.phone_android,
                      inputType: TextInputType.phone, // Teclado numérico
                    ),
                  ] 
                  // --- SI ES TRABAJADOR ---
                  else ...[
                    _buildTextField(
                      controller: _usuarioController,
                      hintText: 'Nombre de usuario',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      controller: _passwordController,
                      hintText: 'Contraseña',
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),
                  ],
                  
                  const SizedBox(height: 20),

                  // 4. Botón de Ingreso Inteligente
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isClientLogin ? primaryColor : Colors.orange.shade700,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 5,
                      ),
                      onPressed: () async {
                        // 1. Validaciones básicas según el modo
                        if (isClientLogin) {
                          if (_telefonoController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Por favor ingresa tu número de teléfono')),
                            );
                            return;
                          }
                        } else {
                          if (_usuarioController.text.isEmpty || _passwordController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Por favor llena ambos campos')),
                            );
                            return;
                          }
                        }

                        // Indicador visual de carga
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Conectando...'), duration: Duration(seconds: 1)),
                        );

                        // 2. Llamada a la API
                        final api = ApiService();
                        Map<String, dynamic> respuesta;

                        if (isClientLogin) {
                          respuesta = await api.loginCliente(_telefonoController.text.trim());
                        } else {
                          respuesta = await api.iniciarSesion(_usuarioController.text.trim(), _passwordController.text.trim());
                        }

                        // 3. Manejo de la respuesta
                        if (respuesta.containsKey('error')) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(respuesta['error']),
                              backgroundColor: Colors.red,
                            ),
                          );
                        } else {
                          // ¡CREDENCIALES CORRECTAS! Ahora validamos el acceso
                          final prefs = await SharedPreferences.getInstance();
                          final rol = respuesta['rol']?.toString().toLowerCase() ?? '';

                          // --- NUEVO ESCUDO ESTRICTO PARA ESTILISTAS ---
                          // Buscamos el ID del puesto (1 = Nivel 1, 3 = Nivel 2) en la respuesta de Django
                          final dynamic rawPuesto = respuesta['puesto_id'] ?? respuesta['puesto'] ?? 0;
                          final int idPuesto = rawPuesto is int ? rawPuesto : int.tryParse(rawPuesto?.toString() ?? '0') ?? 0;

                          // Condición de acceso: Tiene que ser puesto 1 o 3, o su rol ser estrictamente 'estilista'
                          bool esEstilista = (idPuesto == 1 || idPuesto == 3) || (rol == 'estilista');

                          if (esEstilista && !isClientLogin) {
                            // --- ACCESO PERMITIDO PARA ESTILISTAS ---
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('¡Bienvenido Estilista!'),
                                backgroundColor: Colors.green,
                                duration: Duration(seconds: 1),
                              ),
                            );

                            await prefs.setString('user_type', 'worker');
                            
                            // Atrapamos el ID del trabajador
                            final dynamic rawId = respuesta['empleado_id'] ?? respuesta['clave'] ?? respuesta['id'] ?? respuesta['empleado'];
                            final int idEmpleado = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '0') ?? 0;
                            
                            await prefs.setInt('empleado_id', idEmpleado); 
                            await prefs.setString('empleado_nombre', respuesta['nombre'] ?? 'Estilista');

                            if (context.mounted) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => const WorkerHomeScreen()),
                              );
                            }
                            
                          } else if (rol == 'cliente' || isClientLogin) {
                            // --- ACCESO PERMITIDO PARA CLIENTES ---
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('¡Bienvenido!'),
                                backgroundColor: Colors.green,
                                duration: Duration(seconds: 1),
                              ),
                            );

                            if (respuesta.containsKey('clave')) {
                              await prefs.setString('cliente_id', respuesta['clave'].toString());
                            } else if (respuesta.containsKey('cliente_id')) {
                              await prefs.setString('cliente_id', respuesta['cliente_id'].toString());
                            }

                            if (context.mounted) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => const ClientHomeScreen()),
                              );
                            }
                          } else {
                            // --- ACCESO DENEGADO (Gerentes, Recepcionistas, etc.) ---
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Acceso denegado: La app móvil es exclusiva para Estilistas.'),
                                backgroundColor: Colors.red,
                                duration: Duration(seconds: 3),
                              ),
                            );
                          }
                        }
                      },
                      child: Text(
                        'Iniciar Sesión',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget personalizado modificado para aceptar TextInputType (teclado numérico)
  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
    TextInputType inputType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: inputType, // <- Permite cambiar al teclado numérico
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.grey),
          hintText: hintText,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),
    );
  }
}