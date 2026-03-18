import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // ATENCIÓN AQUÍ: Esta es la dirección del servidor de tu compañera.
  // Si pruebas en un emulador de Android, localhost es 10.0.2.2
  // Si pruebas en tu celular físico, tendrás que poner la IP WiFi de la compu de ella (ej. 192.168.1.75:8000)
  static const String baseUrl = 'http://192.168.0.8:8000/api';
  
  // --- 1. Función para el Login (Preparada para cuando ella tenga el endpoint) ---
  Future<Map<String, dynamic>> iniciarSesion(String usuario, String password) async {
    try {
      // Construimos la URL hacia donde mandaremos el mensaje
      final url = Uri.parse('$baseUrl/login/'); // <- Esta es la ruta que ella debe crear
      
      // Empaquetamos los datos que le enviaremos
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "username": usuario,     // Usamos la variable que recibe tu función
          "password": password     // Usamos la variable que recibe tu función
        }),
      );

      // Si el servidor responde con "Ok" (Código 200)
      if (respuesta.statusCode == 200) {
        return jsonDecode(respuesta.body); // Regresamos el JSON (ej. {"rol": "trabajador"})
      } else {
        return {'error': 'Usuario o contraseña incorrectos'};
      }
    } catch (e) {
      return {'error': 'No se pudo conectar con el servidor. Revisa tu conexión.'};
    }
  }

  // --- 2. Función para obtener las citas (Preparada) ---
  Future<List<dynamic>> obtenerCitas() async {
    try {
      final url = Uri.parse('$baseUrl/citas'); // Esta ruta sí la tiene tu compañera
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
        // Extraemos la lista de citas del texto que nos mandó Django
        final datos = jsonDecode(respuesta.body);
        return datos['data'] ?? [];
      } else {
        return [];
      }
    } catch (e) {
      print('Error al obtener citas: $e');
      return [];
    }
  }

  // --- 3. Función para Completar el Servicio ---
  Future<bool> completarServicio(int idCita) async {
    try {
      // OJO: Asegúrate de que esta URL coincida exactamente con la de urls.py en Django
      final url = Uri.parse('$baseUrl/actualizar_estado_cita/$idCita/'); 
      
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        // Aquí asumimos que el estado "Completado" o "Finalizado" es el ID número 3 en tu BD. 
        // Si no funciona, lo cambiamos al ID correcto (puedes verlo en phpMyAdmin -> tabla estado_cita).
        body: jsonEncode({
          "estado_id": 3 
        }),
      );

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true;
      }
      return false;
    } catch (e) {
      print('Error al completar servicio: $e');
      return false;
    }
  }
}

  