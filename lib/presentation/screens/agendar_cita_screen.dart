import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:estetica_canina_m/services/api_service.dart';

class AgendarCitaScreen extends StatefulWidget {
  const AgendarCitaScreen({super.key});

  @override
  State<AgendarCitaScreen> createState() => _AgendarCitaScreenState();
}

class _AgendarCitaScreenState extends State<AgendarCitaScreen> {
  int? _mascotaId;
  int? _servicioId;
  int? _estilistaId; // Puede ser null porque es opcional
  List<Map<String, dynamic>> _estilistas = [];
  DateTime? _fecha;
  TimeOfDay? _hora;
  final _notasController = TextEditingController();

  List<Map<String, dynamic>> _misMascotas = [];
  List<Map<String, dynamic>> _servicios = [];
  bool _loading = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  _cargarDatos() async {
    final api = ApiService();
    final mascotas = await api.obtenerMisMascotas();
    final servicios = await api.obtenerServicios();
    final estilistas = await api.obtenerEstilistas(); 
    
    setState(() {
      _misMascotas = mascotas;
      _servicios = servicios;
      // Hacemos el cast aquí para que Dart esté feliz:
      _estilistas = List<Map<String, dynamic>>.from(estilistas); 
      _loading = false;
    });
  }

  void _mostrarTicket(String folio) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            Text('¡Cita Confirmada!', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Tu número de folio es:', style: GoogleFonts.poppins(color: Colors.grey)),
            Text('#$folio', style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.bold, color: const Color(0xFF00695C))),
            const SizedBox(height: 16),
            const Divider(),
            Text('Pronto recibirás una notificación de confirmación.', 
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00695C)),
                onPressed: () {
                  Navigator.pop(context); // Cierra el ticket
                  Navigator.pop(context); // Vuelve al inicio
                },
                child: const Text('Entendido', style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _confirmar() async {
    if (_mascotaId == null || _servicioId == null || _fecha == null || _hora == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor completa todos los campos')));
      return;
    }

    setState(() => _guardando = true);
    
    final fechaStr = DateFormat('yyyy-MM-dd').format(_fecha!);
    final horaStr = "${_hora!.hour.toString().padLeft(2, '0')}:${_hora!.minute.toString().padLeft(2, '0')}";

    // 1. ARMAMOS LOS DATOS EXACTAMENTE COMO DJANGO LOS ESPERA
    final Map<String, dynamic> datosCita = {
      "fecha": fechaStr,
      "hora": horaStr,
      "mascota_id": _mascotaId,
      "empleado_id": _estilistaId,
      "observaciones": _notasController.text,
      "desde_app": true, 
      "servicios": [
        {
          "servicio_id": _servicioId 
        }
      ]
    };

    // 2. ENVIAMOS EL DICCIONARIO AL API SERVICE
    final resultado = await ApiService().agendarCita(datosCita);
    
    if (mounted) setState(() => _guardando = false);

    // 3. LEEMOS LA RESPUESTA CORRECTAMENTE ("ok" y "clave")
    if (resultado['ok'] == true) {
      final folio = resultado['clave']?.toString() ?? "000";
      _mostrarTicket(folio);
    } else {
      final errorMsg = resultado['error'] ?? 'Error al agendar cita en el servidor.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red)
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Agendar Cita', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: const Color(0xFF00695C),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader("1. Selecciona a tu mascota"),
                DropdownButtonFormField<int>(
                  value: _mascotaId,
                  decoration: _inputStyle(Icons.pets),
                  items: _misMascotas.map((m) => DropdownMenuItem(value: m['clave'] as int, child: Text(m['nombre']))).toList(),
                  onChanged: (v) => setState(() => _mascotaId = v),
                ),
                const SizedBox(height: 20),
                
                _buildHeader("2. ¿Qué servicio necesita?"),
                DropdownButtonFormField<int>(
                  value: _servicioId,
                  decoration: _inputStyle(Icons.cleaning_services),
                  items: _servicios.map((s) => DropdownMenuItem(value: s['clave'] as int, child: Text("${s['nombre']} (\$${s['precio']})"))).toList(),
                  onChanged: (v) => setState(() => _servicioId = v),
                ),
                const SizedBox(height: 20),
                
                // --- CORRECCIÓN: BOTONES DE FECHA Y HORA JUNTOS ---
                _buildHeader("3. Fecha y Hora"),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text(_fecha == null ? 'Fecha' : DateFormat('dd/MM/yyyy').format(_fecha!)),
                        onPressed: () async {
                          final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)));
                          if (d != null) setState(() => _fecha = d);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.access_time),
                        label: Text(_hora == null ? 'Hora' : _hora!.format(context)),
                        onPressed: () async {
                          final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                          if (t != null) setState(() => _hora = t);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // --- CORRECCIÓN: DROPDOWN DE ESTILISTA SEPARADO ---
                _buildHeader("4. Estilista (No obligatorio)"),
                DropdownButtonFormField<int>(
                  value: _estilistaId,
                  decoration: _inputStyle(Icons.person_outline).copyWith(
                    hintText: "Cualquier estilista disponible",
                  ),
                  items: _estilistas.isEmpty 
                    ? null 
                    : [
                        const DropdownMenuItem<int>(
                          value: null,
                          child: Text("Sin preferencia (Automático)"),
                        ),
                        ..._estilistas.map((e) => DropdownMenuItem<int>(
                          value: e['clave'],
                          child: Text(e['nombre']),
                        )),
                      ],
                  onChanged: (val) => setState(() => _estilistaId = val),
                ),
                const SizedBox(height: 20),
                
                _buildHeader("5. Notas especiales (Opcional)"),
                TextField(
                  controller: _notasController,
                  maxLines: 3,
                  decoration: _inputStyle(Icons.note_add).copyWith(hintText: "Ej: Mi perro es nervioso con el secador..."),
                ),
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00695C), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    onPressed: _guardando ? null : _confirmar,
                    child: _guardando 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text('CONFIRMAR CITA', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                )
              ],
            ),
          ),
    );
  }

  Widget _buildHeader(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.black87)),
  );

  InputDecoration _inputStyle(IconData icon) => InputDecoration(
    prefixIcon: Icon(icon, color: const Color(0xFF00695C)),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
    filled: true,
    fillColor: Colors.grey.shade50,
  );
}