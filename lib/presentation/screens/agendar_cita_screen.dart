import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; // ¡Ojo! Necesitarás esto para formatear la fecha

class AgendarCitaScreen extends StatefulWidget {
  const AgendarCitaScreen({super.key});

  @override
  State<AgendarCitaScreen> createState() => _AgendarCitaScreenState();
}

class _AgendarCitaScreenState extends State<AgendarCitaScreen> {
  // Variables para guardar las selecciones del usuario
  String? _mascotaSeleccionada;
  String? _servicioSeleccionado;
  DateTime? _fechaSeleccionada;
  TimeOfDay? _horaSeleccionada;

  // Listas de prueba (Dummy Data)
  final List<String> _misMascotas = ['Max (Golden Retriever)', 'Rocky (Pug)', 'Luna (Gato)'];
  final List<String> _servicios = ['Baño y Corte', 'Corte de uñas', 'Limpieza dental', 'Consulta general'];

  // Función para abrir el calendario
  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? seleccion = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(), // No se pueden agendar citas en el pasado
      lastDate: DateTime.now().add(const Duration(days: 90)), // Hasta 3 meses a futuro
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00695C), // Color principal del calendario
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (seleccion != null && seleccion != _fechaSeleccionada) {
      setState(() {
        _fechaSeleccionada = seleccion;
      });
    }
  }

  // Función para abrir el reloj
  Future<void> _seleccionarHora(BuildContext context) async {
    final TimeOfDay? seleccion = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00695C),
            ),
          ),
          child: child!,
        );
      },
    );
    if (seleccion != null && seleccion != _horaSeleccionada) {
      setState(() {
        _horaSeleccionada = seleccion;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Nueva Cita',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF00695C),
        elevation: 0,
      ),
      // Usamos ListView para que la pantalla sea scrolleable y no marque error si el teclado aparece
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          Text(
            'Completa los datos para agendar el servicio de tu mascota.',
            style: GoogleFonts.poppins(fontSize: 15, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 30),

          // 1. Selector de Mascota
          Text('¿Quién recibirá el servicio?', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF00695C), width: 2),
              ),
            ),
            hint: Text('Selecciona una mascota', style: GoogleFonts.poppins()),
            value: _mascotaSeleccionada,
            items: _misMascotas.map((String mascota) {
              return DropdownMenuItem<String>(
                value: mascota,
                child: Text(mascota, style: GoogleFonts.poppins()),
              );
            }).toList(),
            onChanged: (String? nuevoValor) {
              setState(() {
                _mascotaSeleccionada = nuevoValor;
              });
            },
          ),
          const SizedBox(height: 24),

          // 2. Selector de Servicio
          Text('Tipo de Servicio', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF00695C), width: 2),
              ),
            ),
            hint: Text('Selecciona un servicio', style: GoogleFonts.poppins()),
            value: _servicioSeleccionado,
            items: _servicios.map((String servicio) {
              return DropdownMenuItem<String>(
                value: servicio,
                child: Text(servicio, style: GoogleFonts.poppins()),
              );
            }).toList(),
            onChanged: (String? nuevoValor) {
              setState(() {
                _servicioSeleccionado = nuevoValor;
              });
            },
          ),
          const SizedBox(height: 24),

          // 3. Selectores de Fecha y Hora
          Row(
            children: [
              // Botón de Fecha
              Expanded(
                child: InkWell(
                  onTap: () => _seleccionarFecha(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.calendar_month, color: Color(0xFF00695C)),
                        const SizedBox(height: 8),
                        Text(
                          _fechaSeleccionada == null 
                            ? 'Elegir Fecha' 
                            // Ojo: Usamos DateFormat para que la fecha se vea bonita (ej. 21/02/2026)
                            : DateFormat('dd/MM/yyyy').format(_fechaSeleccionada!),
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Botón de Hora
              Expanded(
                child: InkWell(
                  onTap: () => _seleccionarHora(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.access_time, color: Color(0xFF00695C)),
                        const SizedBox(height: 8),
                        Text(
                          _horaSeleccionada == null 
                            ? 'Elegir Hora' 
                            : _horaSeleccionada!.format(context),
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 40),

          // Botón Final de Confirmación
          ElevatedButton(
            onPressed: () {
              // Aquí iría la lógica para guardar en base de datos.
              // Por ahora solo regresaremos a la pantalla anterior.
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('¡Cita agendada con éxito!', style: GoogleFonts.poppins()),
                  backgroundColor: const Color(0xFF00695C),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
            child: Text(
              'Confirmar Cita',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}