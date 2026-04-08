import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Dirección IP del servidor Django
  static const String baseUrl = 'http://192.168.0.2:8000/api';

  // --- 1. LOGIN TRABAJADOR (Restaurado a versión original) ---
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
      return {'error': 'Error de conexión'};
    }
  }

  // --- 2. LOGIN CLIENTE (Restaurado a versión simple) ---
  Future<Map<String, dynamic>> loginCliente(String telefono) async {
    try {
      final url = Uri.parse('$baseUrl/login/cliente/');
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"telefono": telefono}),
      );

      if (respuesta.statusCode == 200) {
        return jsonDecode(respuesta.body);
      } else {
        return {'error': 'Teléfono no registrado'};
      }
    } catch (e) { 
      return {'error': 'Error en el login'}; 
    }
  }


  // --- 3. MASCOTAS (RF 1 & 2) ---
Future<List<Map<String, dynamic>>> obtenerMisMascotas() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    // Probamos con ambos nombres por si acaso
    final clienteId = prefs.getString('cliente_id') 
                   ?? prefs.getString('user_id') 
                   ?? prefs.getInt('cliente_id')?.toString();
                   
    if (clienteId == null) return [];

    // CAMBIO AQUÍ: Usamos cliente_id para que Django lo reconozca
    final url = Uri.parse('$baseUrl/mascotas/?cliente_id=$clienteId');

    // --- MODO DETECTIVE ---
      print('🕵️ URL EXACTA QUE ESTOY LLAMANDO: $url');
      print('🕵️ ID DEL CLIENTE EN PREFS: $clienteId');
      // ----------------------
    
    final respuesta = await http.get(url);
    if (respuesta.statusCode == 200) {
      final datos = jsonDecode(respuesta.body);
      final lista = (datos is Map && datos.containsKey('data')) ? datos['data'] : (datos is List ? datos : []);
      return List<Map<String, dynamic>>.from(lista);
    }
    return [];
  } catch (e) { return []; }
}

  Future<bool> agregarMascota(String nombre, String raza, String edad, String sexo, String notas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteId = prefs.getString('cliente_id') ?? prefs.getInt('cliente_id')?.toString();
      
      final url = Uri.parse('$baseUrl/mascotas/');
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "nombre": nombre,
          "raza_texto": raza,
          "edad": edad,
          "sexo": sexo,
          "notas": notas,
          "cliente": int.parse(clienteId!) // Vinculamos con el cliente
        }),
      );
      return respuesta.statusCode == 201 || respuesta.statusCode == 200;
    } catch (e) { return false; }
  }

  // --- 4. CITAS CLIENTE (RF 3 & 4) ---
  Future<List<Map<String, dynamic>>> obtenerMisCitas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteId = prefs.getString('cliente_id') ?? prefs.getInt('cliente_id')?.toString();
      
      final url = Uri.parse('$baseUrl/citas/?cliente=$clienteId');
      final respuesta = await http.get(url);
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data')) ? datos['data'] : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) { return []; }
  }

  // --- AGENDAR CITA ---
  Future<Map<String, dynamic>> agendarCita(Map<String, dynamic> body) async {
    try {
      final url = Uri.parse('$baseUrl/citas/');
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body), // Convertimos el Map a JSON
      );

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return jsonDecode(respuesta.body);
      } else {
        return {'ok': false, 'error': 'Error del servidor: HTTP ${respuesta.statusCode}'};
      }
    } catch (e) {
      return {'ok': false, 'error': 'Error de conexión: $e'};
    }
  }

  // --- 5. HISTORIAL DE PAGOS (Recuperada para client_home_screen) ---
  Future<List<Map<String, dynamic>>> obtenerHistorialPagos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clienteId = prefs.getString('cliente_id') ?? prefs.getInt('cliente_id')?.toString();
      
      final url = Uri.parse('$baseUrl/pagos/?cliente=$clienteId');
      final respuesta = await http.get(
        url, 
        headers: {'Accept': 'application/json'}
      );
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data')) ? datos['data'] : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) { return []; }
  }

  // --- 6. GESTIÓN DEL TRABAJADOR (Corregida con ID) ---
  Future<List<dynamic>> obtenerCitas() async {
    try {
      // Obtenemos el ID del trabajador que se guardó al hacer login
      final prefs = await SharedPreferences.getInstance();
      final empleadoId = prefs.getString('empleado_id') ?? prefs.getInt('id')?.toString();
      
      // Le pasamos el ID a la URL (Si tu compañera usa otro nombre en vez de 'empleado', me avisas)
      final url = Uri.parse('$baseUrl/estilista/citas/?empleado=$empleadoId');
      
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return (datos is Map && datos.containsKey('data')) ? datos['data'] : (datos is List ? datos : []);
      }
      return [];
    } catch (e) { return []; }
  }

  Future<bool> actualizarEstadoCita(int idCita, int nuevoEstadoId) async {
    try {
      final url = Uri.parse('$baseUrl/citas/$idCita/estado/');
      
      // --- PRINTS DETECTIVES ---
      print('🚀 INTENTANDO CAMBIAR ESTADO DE LA CITA: $idCita');
      print('🚀 NUEVO ESTADO SOLICITADO: $nuevoEstadoId');
      print('🚀 URL: $url');
      
      // CAMBIO 1: Ahora usamos http.post en lugar de http.patch
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json', 
          'Accept': 'application/json'
        },
        // CAMBIO 2: Cambiamos "estado" por "estado_id" para que Django lo entienda
        body: jsonEncode({"estado_id": nuevoEstadoId}), 
      );
      
      // --- PRINTS DETECTIVES ---
      print('📥 RESPUESTA DE RED (CÓDIGO): ${respuesta.statusCode}');
      print('📥 RESPUESTA DE DJANGO (CUERPO): ${respuesta.body}');

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        // CAMBIO 3: Abrimos el paquete que mandó Django para ver si realmente dijo "ok": true
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true) {
            print('✅ ¡CAMBIO DE ESTADO EXITOSO!');
            return true;
        } else {
            print('❌ DJANGO RECHAZÓ EL CAMBIO: ${datos['error']}');
            return false;
        }
      }
      return false;
    } catch (e) { 
      print('❌ ERROR EN LA APP MÓVIL: $e');
      return false; 
    }
  }

  // --- 7. CATÁLOGOS Y APOYO ---
  Future<List<Map<String, dynamic>>> obtenerServicios() async {
    try {
      final url = Uri.parse('$baseUrl/gerencia/servicios/');
      final respuesta = await http.get(url);
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data')) ? datos['data'] : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) { return []; }
  }

  Future<List<dynamic>> obtenerRazas() async {
    try {
      // 1. Cambiamos la URL a la ruta real de tu backend
      final url = Uri.parse('$baseUrl/catalogos/'); 
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        // 2. Extraemos específicamente la lista de "razas" del JSON
        if (datos['ok'] == true && datos.containsKey('razas')) {
          return datos['razas'];
        }
      }
      return [];
    } catch (e) { 
      return []; 
    }
  }

  Future<Map<String, dynamic>?> obtenerDetalleCita(int idCita) async {
    try {
      final url = Uri.parse('$baseUrl/citas/$idCita/');
      final respuesta = await http.get(url);
      return respuesta.statusCode == 200 ? jsonDecode(respuesta.body) : null;
    } catch (e) { return null; }
  }

  // --- NUEVA FUNCIÓN: CREAR MASCOTA ---
  Future<Map<String, dynamic>> crearMascota(Map<String, dynamic> body) async {
    try {
      // OJO: Verifica que esta ruta coincida con la que tu compañera configuró en el archivo urls.py de Django.
      // A veces es '/mascotas/', a veces '/cliente/mascotas/' o '/gerencia/mascotas/'.
      final url = Uri.parse('$baseUrl/mascotas/'); 
      
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return jsonDecode(respuesta.body);
      } else {
        return {'ok': false, 'error': 'Error del servidor: ${respuesta.statusCode}'};
      }
    } catch (e) {
      return {'ok': false, 'error': 'Error de conexión al guardar mascota: $e'};
    }
  }

  // --- OBTENER CITAS DEL CLIENTE ---
  Future<List<dynamic>> obtenerCitasCliente(String clienteId) async {
    try {
      // Pasamos el ID directamente en la URL como escudo de seguridad
      final url = Uri.parse('$baseUrl/citas/?cliente_id=$clienteId'); 
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true && datos.containsKey('data')) {
          // Ya no filtramos manualmente, Django hará el trabajo sucio
          return datos['data']; 
        }
      }
      return [];
    } catch (e) { 
      return []; 
    }
  }

  // --- AGENDAR NUEVA CITA DESDE LA APP ---
  Future<Map<String, dynamic>> crearCita(Map<String, dynamic> citaData) async {
    try {
      // Le decimos al backend que la cita viene de la app para que la ponga "Pendiente"
      citaData['desde_app'] = true; 
      
      final url = Uri.parse('$baseUrl/citas/');
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(citaData),
      );

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return jsonDecode(respuesta.body);
      } else {
        return {'ok': false, 'error': 'Error del servidor: ${respuesta.statusCode}'};
      }
    } catch (e) {
      return {'ok': false, 'error': 'Error de conexión al agendar cita: $e'};
    }
  }

  // --- NUEVA FUNCIÓN: OBTENER ESTILISTAS ---
  Future<List<dynamic>> obtenerEstilistas() async {
    try {
      final url = Uri.parse('$baseUrl/estilistas/'); // Asegúrate de que termine en /
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true) {
          return datos['data'];
        }
      }
      return [];
    } catch (e) {
      print("Error al obtener estilistas: $e");
      return [];
    }
  }

  // --- OBTENER CITAS PENDIENTES DEL ESTILISTA ---
  Future<List<dynamic>> obtenerCitasEstilista(int empleadoId) async {
    try {
      // Sin el parámetro "historial", Django sabe que es la Agenda
      final url = Uri.parse('$baseUrl/estilista/citas/?empleado_id=$empleadoId');
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true ? datos['data'] : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // --- OBTENER HISTORIAL / JORNADA DEL ESTILISTA ---
  Future<List<dynamic>> obtenerJornadaEstilista(int empleadoId) async {
    try {
      // Le agregamos &historial=1 al final de la URL, ¡esa es la llave mágica!
      final url = Uri.parse('$baseUrl/estilista/citas/?empleado_id=$empleadoId&historial=1');
      final respuesta = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true ? datos['data'] : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}