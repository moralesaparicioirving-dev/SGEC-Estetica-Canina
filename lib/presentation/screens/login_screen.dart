import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:estetica_canina_m/presentation/screens/client_home_screen.dart';
import 'package:estetica_canina_m/presentation/screens/worker_home_screen.dart';
import 'package:estetica_canina_m/services/api_service.dart';

// Opcional: Si vas a manejar el estado con Riverpod desde aquí, 
// puedes cambiar StatefulWidget por ConsumerStatefulWidget en el futuro.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Variable para controlar qué tipo de usuario se está logueando.
  // true = Cliente, false = Trabajador/Groomer
  bool isClientLogin = true;

  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _estaCargando = false; // Para mostrar una ruedita de carga luego

  @override
  void dispose() {
    _usuarioController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos el color principal que definiste en tu main.dart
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
                    // Aquí puedes poner el logo de la estética canina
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
                        onTap: () => setState(() => isClientLogin = true),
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
                        onTap: () => setState(() => isClientLogin = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isClientLogin ? Colors.orange.shade700 : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Center(
                            child: Text(
                              'Soy Trabajador',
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

            // 3. Formulario de Inicio de Sesión
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  _buildTextField(
                    controller: _usuarioController,
                    hintText: 'Correo electrónico',
                    icon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _passwordController,
                    hintText: 'Contraseña',
                    icon: Icons.lock_outline,
                    isPassword: true,
                  ),
                  const SizedBox(height: 15),
                  
                  // Botón de "Olvidé mi contraseña"
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: Text(
                        '¿Olvidaste tu contraseña?',
                        style: TextStyle(color: isClientLogin ? primaryColor : Colors.orange.shade700),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),

                  // 4. Botón de Ingreso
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
                        // 1. Validar que no estén vacíos
                        if (_usuarioController.text.isEmpty || _passwordController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Por favor llena ambos campos')),
                          );
                          return;
                        }

                        // 2. Mostrar ruedita de carga (opcional, pero buena práctica)
                        // Aquí podrías cambiar _estaCargando a true con un setState si es un StatefulWidget

                        // 3. Llamar al servidor de tu compañera
                        final api = ApiService();
                        final respuesta = await api.iniciarSesion(
                          _usuarioController.text, 
                          _passwordController.text
                        );

                        // 4. Analizar la respuesta del servidor
                        if (respuesta.containsKey('error')) {
                          // Si la contraseña está mal o no hay conexión, mostramos el error
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(respuesta['error']),
                              backgroundColor: Colors.red,
                            ),
                          );
                        } else {
                          // ¡ÉXITO! El servidor nos dejó pasar
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('¡Conexión Exitosa!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          
                          // Aquí es donde leeríamos si es "cliente" o "trabajador" para 
                          // mandarlo a su pantalla correspondiente. Por ahora, si es éxito, 
                          // lo mandamos al WorkerHomeScreen como prueba:
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (context) => const WorkerHomeScreen()),
                          );
                        }
                      },
                      // 👆 FIN DEL NUEVO onPressed 👆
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

  // Widget personalizado para los campos de texto
  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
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