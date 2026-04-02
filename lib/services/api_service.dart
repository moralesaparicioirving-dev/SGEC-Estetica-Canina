import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart'; // ¡Agregado para leer el ID o Token!

class ApiService {
  // ATENCIÓN AQUÍ: Esta es la dirección del servidor de tu compañera.
  static const String baseUrl = 'http://192.168.0.9:8000/api';
  
  // --- 1. Función para el Login ---
  Future<Map<String, dynamic>> iniciarSesion(String usuario, String password) async {
    try {
      final url = Uri.parse('$baseUrl/login/');
      
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "username": usuario,
          "password": password
        }),
      );

      if (respuesta.statusCode == 200) {
        return jsonDecode(respuesta.body);
      } else {
        return {'error': 'Usuario o contraseña incorrectos'};
      }
    } catch (e) {
      return {'error': 'No se pudo conectar con el servidor. Revisa tu conexión.'};
    }
  }

  // --- 2. Función para obtener las citas ---
  Future<List<dynamic>> obtenerCitas() async {
    try {
      final url = Uri.parse('$baseUrl/citas');
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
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
      final url = Uri.parse('$baseUrl/actualizar_estado_cita/$idCita/'); 
      
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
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

  // --- 4. Función para el Login de Clientes ---
  Future<Map<String, dynamic>> loginCliente(String telefono) async {
    try {
      final url = Uri.parse('$baseUrl/login/cliente/');
      
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "telefono": telefono
        }),
      );

      if (respuesta.statusCode == 200) {
        // Devuelve {"ok": true, "rol": "cliente", "cliente_id": ..., "nombre": ...}
        return jsonDecode(respuesta.body); 
      } else {
        final errorData = jsonDecode(respuesta.body);
        return {'error': errorData['error'] ?? 'Teléfono no registrado'};
      }
    } catch (e) {
      return {'error': 'No se pudo conectar con el servidor. Revisa tu conexión.'};
    }
  }

  // --- 5. Función para obtener las mascotas del cliente (CORREGIDA) ---
  Future<List<Map<String, dynamic>>> obtenerMisMascotas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // 1. LEER EL ID DE FORMA SEGURA (Arregla el error del '8')
      int? clienteId;
      try {
        clienteId = prefs.getInt('cliente_id');
      } catch (e) {
        // Si choca porque se guardó como texto (String), lo leemos y convertimos
        final stringId = prefs.getString('cliente_id');
        if (stringId != null) {
          clienteId = int.tryParse(stringId);
        }
      }

      print('🔍 DEBUG: El ID del cliente guardado es: $clienteId');

      // 2. CORREGIMOS LA RUTA (api/mascotas/)
      final url = Uri.parse('$baseUrl/mascotas/?cliente_id=$clienteId');
      
      print('🚀 DEBUG: Haciendo petición a -> $url');
      
      final respuesta = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      );

      if (respuesta.statusCode == 200) {
        // 3. LEER EL FORMATO CORRECTO DE DJANGO
        final Map<String, dynamic> bodyJson = jsonDecode(respuesta.body);
        
        // Verificamos que Django nos haya dicho "ok": true y que traiga "data"
        if (bodyJson['ok'] == true && bodyJson['data'] != null) {
          final List<dynamic> datos = bodyJson['data'];
          return List<Map<String, dynamic>>.from(datos);
        } else {
          print('❌ Django no devolvió ok=true o la data está vacía');
          return [];
        }
      } else {
        print('❌ Error del servidor: ${respuesta.statusCode}');
        print('❌ Respuesta de Django: ${respuesta.body}');
        return [];
      }
    } catch (e) {
      print('⚠️ Error de conexión: $e');
      return [];
    }
  }
}



