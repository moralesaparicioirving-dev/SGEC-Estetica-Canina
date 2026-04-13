import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Dirección IP del servidor Django
  static const String baseUrl = 'http://192.168.0.2:8000/api';

  // ─────────────────────────────────────────────────────────────────────────
  // HELPERS INTERNOS
  // ─────────────────────────────────────────────────────────────────────────

  Future<String?> _getClienteId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('cliente_id')
        ?? prefs.getString('user_id')
        ?? prefs.getInt('cliente_id')?.toString();
  }

  Future<int?> _getEmpleadoId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('empleado_id');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 1. LOGIN
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> iniciarSesion(String usuario, String password) async {
    try {
      final url = Uri.parse('$baseUrl/login/');
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"username": usuario, "password": password}),
      );
      if (respuesta.statusCode == 200) return jsonDecode(respuesta.body);
      return {'error': 'Usuario o contraseña incorrectos'};
    } catch (e) {
      return {'error': 'Error de conexión'};
    }
  }

  Future<Map<String, dynamic>> loginCliente(String telefono) async {
    try {
      final url = Uri.parse('$baseUrl/login/cliente/');
      
      // 🕵️‍♂️ PRINT 1: Vemos exactamente qué dato estamos enviando
      print('🚀 [loginCliente] Intentando iniciar sesión...');
      print('👉 Teléfono a enviar: "$telefono"'); 

      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"telefono": telefono}),
      );

      // 🕵️‍♂️ PRINT 2: Vemos exactamente qué nos contesta Django
      print('📥 [loginCliente] CÓDIGO DE ESTADO: ${respuesta.statusCode}');
      print('📥 [loginCliente] RESPUESTA DEL SERVIDOR: ${respuesta.body}');

      if (respuesta.statusCode == 200) {
        return jsonDecode(respuesta.body);
      }
      
      return {'error': 'Teléfono no registrado'};
    } catch (e) {
      // 🕵️‍♂️ PRINT 3: Por si la app ni siquiera alcanza a conectarse al servidor
      print('🚨 [loginCliente] EXCEPCIÓN/ERROR DE RED: $e');
      return {'error': 'Error en el login'};
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 2. MASCOTAS CLIENTE
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> obtenerMisMascotas() async {
    try {
      final clienteId = await _getClienteId();
      if (clienteId == null) return [];

      final url = Uri.parse('$baseUrl/mascotas/?cliente_id=$clienteId');
      final respuesta = await http.get(url);
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data'))
            ? datos['data']
            : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> crearMascota(Map<String, dynamic> body) async {
    try {
      final url = Uri.parse('$baseUrl/mascotas/');
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: jsonEncode(body),
      );
      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return jsonDecode(respuesta.body);
      }
      return {
        'ok': false,
        'error': 'Error del servidor: ${respuesta.statusCode}'
      };
    } catch (e) {
      return {'ok': false, 'error': 'Error de conexión: $e'};
    }
  }

  Future<bool> agregarMascota(
      String nombre, String raza, String edad, String sexo, String notas) async {
    try {
      final clienteId = await _getClienteId();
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
          "cliente": int.parse(clienteId!)
        }),
      );
      return respuesta.statusCode == 201 || respuesta.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Sube la foto de perfil de una mascota al servidor.
  /// Devuelve la URL de la imagen guardada o null si hay error.
  Future<String?> subirFotoMascota(int mascotaId, File imagen) async {
    try {
      final url = Uri.parse('$baseUrl/mascotas/$mascotaId/foto/');
      final request = http.MultipartRequest('POST', url);
      request.files.add(
        await http.MultipartFile.fromPath('foto', imagen.path),
      );
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['foto_url'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 3. ÚLTIMO SERVICIO DE UNA MASCOTA  (para Tab Mascotas del cliente)
  // ─────────────────────────────────────────────────────────────────────────

  /// Obtiene la cita más reciente completada de una mascota.
  Future<Map<String, dynamic>?> obtenerUltimoServicioMascota(
      int mascotaId) async {
    try {
      final url =
          Uri.parse('$baseUrl/estilista/mascotas/$mascotaId/historial/');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final historial = datos['historial'] as List?;
        if (historial != null && historial.isNotEmpty) {
          // La lista ya viene ordenada por fecha desc desde Django
          return Map<String, dynamic>.from(historial.first);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 4. CITAS CLIENTE
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<dynamic>> obtenerCitasCliente(String clienteId) async {
    try {
      final url = Uri.parse('$baseUrl/citas/?cliente_id=$clienteId');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true && datos.containsKey('data')) {
          return datos['data'];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> obtenerMisCitas() async {
    try {
      final clienteId = await _getClienteId();
      final url = Uri.parse('$baseUrl/citas/?cliente=$clienteId');
      final respuesta = await http.get(url);
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data'))
            ? datos['data']
            : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> agendarCita(
      Map<String, dynamic> body) async {
    try {
      final url = Uri.parse('$baseUrl/citas/');
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: jsonEncode(body),
      );
      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return jsonDecode(respuesta.body);
      }
      return {
        'ok': false,
        'error': 'Error del servidor: HTTP ${respuesta.statusCode}'
      };
    } catch (e) {
      return {'ok': false, 'error': 'Error de conexión: $e'};
    }
  }

  Future<Map<String, dynamic>> crearCita(
      Map<String, dynamic> citaData) async {
    citaData['desde_app'] = true;
    return agendarCita(citaData);
  }

  Future<Map<String, dynamic>?> obtenerDetalleCita(int idCita) async {
    try {
      final url = Uri.parse('$baseUrl/citas/$idCita/');
      final respuesta = await http.get(url);
      return respuesta.statusCode == 200
          ? jsonDecode(respuesta.body)
          : null;
    } catch (e) {
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 5. HISTORIAL DE PAGOS (cliente)
  // ─────────────────────────────────────────────────────────────────────────

  /// Retorna todos los pagos del cliente autenticado.
  /// Cada ítem incluye: clave, fecha_pago, monto_total, tipo_pago,
  /// cita_id, mascota_nombre, cliente_nombre, y la lista de servicios
  /// (obtenida de api/pagos/monto-cita/<cita_id>/).
  Future<List<Map<String, dynamic>>> obtenerHistorialPagos() async {
    try {
      // 1. Obtenemos el ID y Nombre del cliente que inició sesión
      final clienteId = await _getClienteId();
      final miClienteIdStr = clienteId?.toString() ?? '';
      
      final prefs = await SharedPreferences.getInstance();
      final miNombre = prefs.getString('cliente_nombre')?.toString().trim().toLowerCase() ?? '';

      final url = Uri.parse('$baseUrl/pagos/?cliente=$miClienteIdStr');
      final respuesta = await http.get(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data'))
            ? datos['data']
            : (datos is List ? datos : []);

        final pagosEnriquecidos = <Map<String, dynamic>>[];
        
        for (final p in lista) {
          final pago = Map<String, dynamic>.from(p);

          // 🟢 FILTRO LOCAL DE PRIVACIDAD (MAGIA AQUÍ) 🟢
          // Buscamos a quién le pertenece este pago en el JSON que mandó el servidor
          final pagoClienteId = (pago['cliente_id'] ?? pago['id_cliente'] ?? pago['cliente'])?.toString();
          final pagoClienteNombre = (pago['cliente_nombre'] ?? '')?.toString().trim().toLowerCase();

          bool esMio = false;

          // Verificamos por ID (la forma más segura)
          if (pagoClienteId != null && pagoClienteId.isNotEmpty) {
            if (pagoClienteId == miClienteIdStr) esMio = true;
          } 
          // Si el servidor no manda el ID, verificamos por el Nombre exacto
          else if (pagoClienteNombre != null && pagoClienteNombre.isNotEmpty && miNombre.isNotEmpty) {
            if (pagoClienteNombre == miNombre) esMio = true;
          }
          // Si el servidor no manda ni ID ni Nombre, lo ocultamos por seguridad
          else {
            esMio = false; 
          }

          // Si el pago NO es de este cliente, lo saltamos y no lo mostramos
          if (!esMio) continue;
          // 🟢 FIN DEL FILTRO 🟢

          // 👇 De aquí en adelante es tu código original que descarga los servicios del pago
          final citaId = pago['cita_id'];
          if (citaId != null) {
            try {
              final detUrl = Uri.parse('$baseUrl/pagos/monto-cita/$citaId/');
              final detResp = await http.get(detUrl, headers: {'Accept': 'application/json'});
              if (detResp.statusCode == 200) {
                final det = jsonDecode(detResp.body);
                if (det['ok'] == true) {
                  pago['servicios_detalle'] = det['servicios'] ?? [];
                }
              }
            } catch (_) {}
          }
          pagosEnriquecidos.add(pago);
        }
        return pagosEnriquecidos;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 6. GESTIÓN ESTILISTA
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<dynamic>> obtenerCitas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final empleadoId =
          prefs.getString('empleado_id') ?? prefs.getInt('id')?.toString();
      final url =
          Uri.parse('$baseUrl/estilista/citas/?empleado=$empleadoId');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return (datos is Map && datos.containsKey('data'))
            ? datos['data']
            : (datos is List ? datos : []);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> obtenerCitasEstilista(int empleadoId) async {
    try {
      final url = Uri.parse(
          '$baseUrl/estilista/citas/?empleado_id=$empleadoId');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true ? datos['data'] : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> obtenerJornadaEstilista(int empleadoId) async {
    try {
      final url = Uri.parse(
          '$baseUrl/estilista/citas/?empleado_id=$empleadoId&historial=1');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true ? datos['data'] : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<bool> actualizarEstadoCita(
      int idCita, int nuevoEstadoId) async {
    try {
      final url = Uri.parse('$baseUrl/citas/$idCita/estado/');
      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: jsonEncode({"estado_id": nuevoEstadoId}),
      );
      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        final datos = jsonDecode(respuesta.body);
        return datos['ok'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Obtiene el historial completo de una mascota (para la vista del estilista).
  Future<Map<String, dynamic>?> obtenerHistorialMascota(
      int mascotaId) async {
    try {
      final url =
          Uri.parse('$baseUrl/estilista/mascotas/$mascotaId/historial/');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        return Map<String, dynamic>.from(jsonDecode(respuesta.body));
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Agrega observaciones y condición de pelaje/piel a una cita activa.
  /// También puede actualizarse cuando la cita está completada.
  Future<bool> guardarObservacionCita({
    required int citaId,
    required String observaciones,
    String condicionPelo = '',
    String condicionPiel = '',
  }) async {
    try {
      // OJO AQUÍ: Vamos a ver si esta URL es la correcta
      final url = Uri.parse('$baseUrl/citas/$citaId/estado/');
      
      final bodyData = {
        "observaciones": observaciones,
        "condicion_pelo": condicionPelo,
        "condicion_piel": condicionPiel,
      };

      // --- PRINTS DETECTIVES ---
      print('🚀 INTENTANDO GUARDAR OBSERVACIONES - Cita: $citaId');
      print('🚀 URL DESTINO: $url');
      print('🚀 DATOS ENVIADOS: $bodyData');

      final respuesta = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: jsonEncode(bodyData),
      );

      // --- PRINTS DETECTIVES ---
      print('📥 RESPUESTA RED (CÓDIGO): ${respuesta.statusCode}');
      print('📥 RESPUESTA DJANGO (CUERPO): ${respuesta.body}');

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true) {
          print('✅ ¡OBSERVACIONES GUARDADAS EXITOSAMENTE!');
          return true;
        } else {
          print('❌ DJANGO RECHAZÓ LOS DATOS: ${datos['error']}');
          return false;
        }
      }
      return false;
    } catch (e) {
      print('❌ ERROR EN LA APP MÓVIL (TRY/CATCH): $e');
      return false;
    }
  }

  /// Polling de notificaciones: retorna citas asignadas al estilista
  /// después de [desde]. Si [desde] es null, retorna las últimas 20.
  Future<List<dynamic>> obtenerNotificacionesEstilista({
    required int empleadoId,
    DateTime? desde,
  }) async {
    try {
      String query = '$baseUrl/estilista/notificaciones/?empleado_id=$empleadoId';
      if (desde != null) {
        query += '&desde=${desde.toIso8601String()}';
      }
      final url = Uri.parse(query);
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        return datos['citas_nuevas'] ?? datos['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 7. CATÁLOGOS Y APOYO
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> obtenerServicios() async {
    try {
      final url = Uri.parse('$baseUrl/gerencia/servicios/');
      final respuesta = await http.get(url);
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        final lista = (datos is Map && datos.containsKey('data'))
            ? datos['data']
            : (datos is List ? datos : []);
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> obtenerRazas() async {
    try {
      final url = Uri.parse('$baseUrl/catalogos/');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true && datos.containsKey('razas')) {
          return datos['razas'];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> obtenerEstilistas() async {
    try {
      final url = Uri.parse('$baseUrl/estilistas/');
      final respuesta =
          await http.get(url, headers: {'Accept': 'application/json'});
      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body);
        if (datos['ok'] == true) return datos['data'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}
