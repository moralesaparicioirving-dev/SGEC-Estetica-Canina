import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:estetica_canina_m/services/api_service.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTES
// ─────────────────────────────────────────────────────────────────────────────
const _primary = Color(0xFF1565C0);   // Azul para el estilista
const _accent  = Color(0xFF42A5F5);

// ─────────────────────────────────────────────────────────────────────────────
// 1. CONTENEDOR PRINCIPAL  +  SERVICIO DE NOTIFICACIONES
// ─────────────────────────────────────────────────────────────────────────────
class WorkerHomeScreen extends StatefulWidget {
  const WorkerHomeScreen({super.key});

  @override
  State<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends State<WorkerHomeScreen> {
  int _selectedIndex = 0;
  Timer? _notifTimer;
  DateTime? _ultimaRevision;
  int? _empleadoId;

  final List<Widget> _screens = const [
    _AgendaView(),
    _HistorialView(),
    _PerfilTrabajadorView(),
  ];

  @override
  void initState() {
    super.initState();
    _iniciarPollingNotificaciones();
  }

  @override
  void dispose() {
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _iniciarPollingNotificaciones() async {
    final prefs = await SharedPreferences.getInstance();
    _empleadoId = prefs.getInt('empleado_id');
    if (_empleadoId == null) return;

    _ultimaRevision = DateTime.now();

    // Revisar cada 30 segundos
    _notifTimer =
        Timer.periodic(const Duration(seconds: 30), (_) async {
      await _revisarNuevasCitas();
    });
  }

  Future<void> _revisarNuevasCitas() async {
    if (_empleadoId == null) return;
    try {
      final nuevas = await ApiService().obtenerNotificacionesEstilista(
        empleadoId: _empleadoId!,
        desde: _ultimaRevision,
      );
      _ultimaRevision = DateTime.now();

      if (nuevas.isNotEmpty && mounted) {
        for (final cita in nuevas) {
          _mostrarNotificacionLocal(cita);
        }
      }
    } catch (_) {}
  }

  void _mostrarNotificacionLocal(dynamic cita) {
    final mascota = cita['mascota_nombre'] ?? 'Mascota';
    final fecha   = cita['fecha'] ?? '';
    final hora    = cita['hora'] ?? '';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        backgroundColor: _primary,
        content: Row(children: [
          const Icon(Icons.notifications_active,
              color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '🐾 Nueva cita: $mascota\n$fecha  $hora',
              style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 13),
            ),
          ),
        ]),
        action: SnackBarAction(
          label: 'Ver',
          textColor: Colors.yellow,
          onPressed: () =>
              setState(() => _selectedIndex = 0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(child: _screens[_selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedItemColor: _primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Agenda'),
          BottomNavigationBarItem(
              icon: Icon(Icons.history), label: 'Historial'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. AGENDA
// ─────────────────────────────────────────────────────────────────────────────
class _AgendaView extends StatefulWidget {
  const _AgendaView();

  @override
  State<_AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<_AgendaView> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _citas = [];

  @override
  void initState() {
    super.initState();
    _cargarCitas();
  }

  Future<void> _cargarCitas() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('empleado_id');
    if (id != null) {
      final citas = await _api.obtenerCitasEstilista(id);
      if (mounted) setState(() { _citas = citas; _isLoading = false; });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cambiarEstado(
      int idCita, int nuevoEstadoId, String nombre) async {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cambiando a $nombre...')));
    final ok =
        await _api.actualizarEstadoCita(idCita, nuevoEstadoId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '¡Estado actualizado!'
            : 'Error al actualizar el estado'),
        backgroundColor: ok ? Colors.green : Colors.red,
      ));
      if (ok) _cargarCitas();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: _primary));
    }
    if (_citas.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.thumb_up, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text('¡Día libre! No hay citas pendientes.',
              style: GoogleFonts.poppins(
                  fontSize: 18, color: Colors.grey.shade600)),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tu Agenda',
            style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 16),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _cargarCitas,
            color: _primary,
            child: ListView.builder(
              itemCount: _citas.length,
              itemBuilder: (ctx, i) {
                final cita = _citas[i];
                final rawId = cita['clave'];
                final idCita =
                    rawId != null ? int.tryParse(rawId.toString()) ?? 0 : 0;

                return _TarjetaCitaEstilista(
                  cita: cita,
                  idCita: idCita,
                  onCambiarEstado: _cambiarEstado,
                  onVerMascota: () => _abrirDetalleMascota(ctx, cita),
                  onAgregarObservacion: () =>
                      _abrirObservacion(ctx, idCita, cita),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }

  void _abrirDetalleMascota(
      BuildContext context, Map<String, dynamic> cita) {
    final mascotaId = cita['mascota_id'] as int?;
    if (mascotaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('ID de mascota no disponible.'),
          backgroundColor: Colors.orange));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => _PantallaDetalleMascota(
              mascotaId: mascotaId, api: _api)),
    );
  }

  void _abrirObservacion(
      BuildContext context, int idCita, dynamic cita) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _FormularioObservacion(
          idCita: idCita,
          observacionInicial: cita['observaciones'] ?? '',
          condPeloInicial: cita['condicion_pelo'] ?? '',
          condPielInicial: cita['condicion_piel'] ?? '',
          api: _api,
          onGuardado: _cargarCitas,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TARJETA DE CITA (estilista)
// ─────────────────────────────────────────────────────────────────────────────
class _TarjetaCitaEstilista extends StatelessWidget {
  final dynamic cita;
  final int idCita;
  final Future<void> Function(int, int, String) onCambiarEstado;
  final VoidCallback onVerMascota;
  final VoidCallback onAgregarObservacion;

  const _TarjetaCitaEstilista({
    required this.cita,
    required this.idCita,
    required this.onCambiarEstado,
    required this.onVerMascota,
    required this.onAgregarObservacion,
  });

  @override
  Widget build(BuildContext context) {
    final nombreMascota =
        cita['mascota_nombre'] ?? cita['mascota_id']?.toString() ?? 'Mascota';
    final fecha = cita['fecha'] ?? 'Sin fecha';
    final hora = cita['hora'] ?? 'Sin hora';
    final estadoActual = cita['estado'] ?? 'Desconocido';
    final serviciosNombres =
        cita['servicios_nombres'] ?? 'Servicio general';
    final observaciones = cita['observaciones'] ?? '';

    final estaEnProceso = estadoActual.toLowerCase().contains('proceso') ||
        estadoActual.toLowerCase().contains('completada');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Encabezado ──
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.pets, color: _primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombreMascota,
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text(serviciosNombres,
                          style: GoogleFonts.poppins(
                              color: Colors.black87, fontSize: 13)),
                      Text('$fecha — $hora',
                          style: GoogleFonts.poppins(
                              color: Colors.grey.shade600,
                              fontSize: 13)),
                      Text('Estado: $estadoActual',
                          style: GoogleFonts.poppins(
                              color: Colors.orange.shade800,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),

                // ── Menú cambiar estado ──
                PopupMenuButton<int>(
                  icon: const Icon(Icons.edit_note,
                      color: Colors.blueAccent, size: 28),
                  tooltip: 'Cambiar Estado',
                  onSelected: (nuevoId) {
                    if (idCita == 0) return;
                    const labels = {
                      1: 'Pendiente',
                      2: 'Confirmada',
                      3: 'En Proceso',
                      4: 'Completada',
                      6: 'Reprogramada',
                    };
                    onCambiarEstado(
                        idCita, nuevoId, labels[nuevoId] ?? '');
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 1, child: Text('Pendiente')),
                    PopupMenuItem(value: 2, child: Text('Confirmada')),
                    PopupMenuItem(value: 3, child: Text('En Proceso')),
                    PopupMenuItem(value: 4, child: Text('Completada')),
                    PopupMenuItem(value: 6, child: Text('Reprogramada')),
                  ],
                ),
              ],
            ),

            // ── Observaciones actuales ──
            if (observaciones.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.notes,
                        size: 16, color: Colors.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(observaciones,
                          style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.brown.shade700)),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            // ── Botones de acción ──
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onVerMascota,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primary,
                    side: const BorderSide(color: _primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.pets, size: 16),
                  label: Text('Ver Mascota',
                      style: GoogleFonts.poppins(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: estaEnProceso ? onAgregarObservacion : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.add_comment,
                      size: 16, color: Colors.white),
                  label: Text(
                    estaEnProceso
                        ? 'Observación'
                        : 'En proceso para obs.',
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. HISTORIAL
// ─────────────────────────────────────────────────────────────────────────────
class _HistorialView extends StatefulWidget {
  const _HistorialView({Key? key}) : super(key: key);

  @override
  State<_HistorialView> createState() => _HistorialViewState();
}

class _HistorialViewState extends State<_HistorialView> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _citas = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('empleado_id');
    if (id != null) {
      final historial = await _api.obtenerJornadaEstilista(id);
      if (mounted) {
        setState(() { _citas = historial; _isLoading = false; });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cambiarEstado(int idCita, int nuevoId) async {
    final ok = await _api.actualizarEstadoCita(idCita, nuevoId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '¡Estado corregido!'
            : 'Error al cambiar el estado.'),
        backgroundColor: ok ? Colors.green : Colors.red,
      ));
      if (ok) _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: _primary));
    }
    if (_citas.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.history, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text('No hay historial disponible.',
              style: GoogleFonts.poppins(
                  fontSize: 18, color: Colors.grey.shade600)),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Historial de Servicios',
            style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 16),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _cargar,
            child: ListView.builder(
              itemCount: _citas.length,
              itemBuilder: (ctx, i) {
                final cita = _citas[i];
                final idCita = cita['clave'];
                final nombreMascota =
                    cita['mascota_nombre'] ?? 'Mascota';
                final fecha = cita['fecha'] ?? 'Sin fecha';
                final estado = cita['estado'] ?? 'Completada';

                Color colorCard;
                IconData iconCard;
                Color colorIcon;

                if (estado == 'Cancelada') {
                  colorCard = Colors.red.shade50;
                  iconCard = Icons.cancel;
                  colorIcon = Colors.red;
                } else if (estado == 'Reprogramada') {
                  colorCard = Colors.orange.shade50;
                  iconCard = Icons.edit_calendar;
                  colorIcon = Colors.orange;
                } else if (estado == 'No asistió') {
                  colorCard = Colors.grey.shade200;
                  iconCard = Icons.person_off;
                  colorIcon = Colors.grey.shade700;
                } else {
                  colorCard = Colors.green.shade50;
                  iconCard = Icons.check_circle;
                  colorIcon = Colors.green;
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: colorCard,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  elevation: 1,
                  child: ListTile(
                    leading:
                        Icon(iconCard, color: colorIcon, size: 36),
                    title: Text('Mascota: $nombreMascota',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600)),
                    subtitle: Text('Estado: $estado\nFecha: $fecha',
                        style: GoogleFonts.poppins(fontSize: 13)),
                    isThreeLine: true,
                    trailing: PopupMenuButton<int>(
                      icon: Icon(Icons.edit,
                          color: Colors.grey.shade700),
                      tooltip: 'Corregir estado',
                      onSelected: (nuevoId) =>
                          _cambiarEstado(idCita, nuevoId),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 4,
                            child: Text('Marcar como Completada')),
                        PopupMenuItem(
                            value: 6,
                            child: Text('Marcar como Reprogramada')),
                        PopupMenuItem(
                            value: 7,
                            child: Text('Marcar como No asistió')),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. PANTALLA DETALLE MASCOTA (información completa + historial de citas)
// ─────────────────────────────────────────────────────────────────────────────
class _PantallaDetalleMascota extends StatefulWidget {
  final int mascotaId;
  final ApiService api;

  const _PantallaDetalleMascota(
      {required this.mascotaId, required this.api});

  @override
  State<_PantallaDetalleMascota> createState() =>
      _PantallaDetalleMascotaState();
}

class _PantallaDetalleMascotaState
    extends State<_PantallaDetalleMascota> {
  bool _loading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final res =
        await widget.api.obtenerHistorialMascota(widget.mascotaId);
    if (mounted) setState(() { _data = res; _loading = false; });
  }

  String _calcularEdad(String? fechaNacStr) {
    if (fechaNacStr == null || fechaNacStr.isEmpty) {
      return 'No registrada';
    }
    try {
      final fechaNac = DateTime.parse(fechaNacStr);
      final hoy = DateTime.now();
      int edad = hoy.year - fechaNac.year;
      if (hoy.month < fechaNac.month ||
          (hoy.month == fechaNac.month && hoy.day < fechaNac.day)) {
        edad--;
      }
      if (edad <= 0) {
        int meses = hoy.month -
            fechaNac.month +
            (hoy.year - fechaNac.year) * 12;
        if (hoy.day < fechaNac.day) meses--;
        return meses > 0 ? '$meses meses' : 'Recién nacido';
      }
      return '$edad años';
    } catch (_) {
      return 'Desconocida';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primary,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Ficha de Mascota',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _primary))
          : _data == null
              ? Center(
                  child: Text('No se pudo cargar la información.',
                      style: GoogleFonts.poppins(
                          color: Colors.grey.shade600)))
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final nombre =
        _data!['mascota_nombre']?.toString() ?? 'Sin nombre';
    final historial = (_data!['historial'] as List?) ?? [];

    // La información detallada de la mascota puede venir en el
    // primer item del historial o en datos propios del endpoint
    // (el endpoint /estilista/mascotas/<id>/historial/ de Django
    // sí incluye la info de la mascota en el nivel superior)
    final mascotaInfo = _data; // usamos todo el map raíz

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Tarjeta de identificación ──
        Card(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: _primary.withOpacity(0.1),
                  child:
                      const Icon(Icons.pets, size: 45, color: _primary),
                ),
                const SizedBox(height: 12),
                Text(nombre,
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _primary)),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                // Datos que el endpoint sí devuelve
                _infoFila(Icons.pets, 'ID',
                    mascotaInfo!['mascota_id']?.toString() ?? '-'),
                _infoFila(Icons.format_list_numbered, 'Total citas',
                    mascotaInfo['total']?.toString() ?? '0'),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // ── Historial de servicios ──
        Text('Historial de servicios',
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 12),

        if (historial.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text('Sin servicios previos.',
                  style: GoogleFonts.poppins(
                      color: Colors.grey.shade600)),
            ),
          )
        else
          ...historial.map<Widget>((h) {
            final servicios =
                (h['servicios'] as List?)?.join(', ') ?? '-';
            final condPelo =
                (h['condicion_pelo'] ?? '').toString().isNotEmpty
                    ? h['condicion_pelo']
                    : '-';
            final condPiel =
                (h['condicion_piel'] ?? '').toString().isNotEmpty
                    ? h['condicion_piel']
                    : '-';
            final obs = (h['observaciones'] ?? '').toString().isNotEmpty
                ? h['observaciones']
                : 'Sin observaciones.';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 1,
              child: ExpansionTile(
                leading: const Icon(Icons.history_toggle_off,
                    color: _primary),
                title: Text(
                  '${h['fecha'] ?? '-'}  ${h['hora'] ?? ''}',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(h['estado'] ?? '-',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.orange.shade700)),
                childrenPadding: const EdgeInsets.fromLTRB(
                    16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoFila(
                      Icons.cleaning_services, 'Servicios', servicios),
                  _infoFila(Icons.pets, 'Condición pelo', condPelo),
                  _infoFila(
                      Icons.water_drop, 'Condición piel', condPiel),
                  _infoFila(Icons.notes, 'Observaciones', obs),
                ],
              ),
            );
          }).toList(),
      ],
    );
  }

  Widget _infoFila(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _primary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  TextSpan(
                      text: value,
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. FORMULARIO DE OBSERVACIÓN
// ─────────────────────────────────────────────────────────────────────────────
class _FormularioObservacion extends StatefulWidget {
  final int idCita;
  final String observacionInicial;
  final String condPeloInicial;
  final String condPielInicial;
  final ApiService api;
  final VoidCallback onGuardado;

  const _FormularioObservacion({
    required this.idCita,
    required this.observacionInicial,
    required this.condPeloInicial,
    required this.condPielInicial,
    required this.api,
    required this.onGuardado,
  });

  @override
  State<_FormularioObservacion> createState() =>
      _FormularioObservacionState();
}

class _FormularioObservacionState
    extends State<_FormularioObservacion> {
  late final TextEditingController _obsCtrl;
  late final TextEditingController _peloCtrl;
  late final TextEditingController _pielCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _obsCtrl =
        TextEditingController(text: widget.observacionInicial);
    _peloCtrl =
        TextEditingController(text: widget.condPeloInicial);
    _pielCtrl =
        TextEditingController(text: widget.condPielInicial);
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    _peloCtrl.dispose();
    _pielCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _saving = true);
    final ok = await widget.api.guardarObservacionCita(
      citaId: widget.idCita,
      observaciones: _obsCtrl.text.trim(),
      condicionPelo: _peloCtrl.text.trim(),
      condicionPiel: _pielCtrl.text.trim(),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '¡Observaciones guardadas!'
            : 'Error al guardar. Verifica la conexión.'),
        backgroundColor: ok ? Colors.green : Colors.red,
      ));
      if (ok) {
        widget.onGuardado();
        Navigator.pop(context);
      } else {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.add_comment, color: _primary),
            const SizedBox(width: 8),
            Text('Observaciones de la cita',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 4),
          Text('Cita #${widget.idCita}',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 16),

          TextField(
            controller: _obsCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Observaciones generales',
              hintText:
                  'ej. El cliente solicita corte específico...',
              border: const OutlineInputBorder(),
              prefixIcon:
                  const Icon(Icons.notes, color: _primary),
              focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: _primary)),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _peloCtrl,
            decoration: InputDecoration(
              labelText: 'Condición del pelo',
              hintText: 'ej. Corto (seco), largo enredado...',
              border: const OutlineInputBorder(),
              prefixIcon:
                  const Icon(Icons.content_cut, color: _primary),
              focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: _primary)),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _pielCtrl,
            decoration: InputDecoration(
              labelText: 'Condición de la piel',
              hintText:
                  'ej. Normal, seca, irritada...',
              border: const OutlineInputBorder(),
              prefixIcon:
                  const Icon(Icons.water_drop, color: _primary),
              focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: _primary)),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: _saving ? null : _guardar,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save, color: Colors.white),
            label: Text(
              _saving ? 'Guardando...' : 'Guardar Observaciones',
              style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. PERFIL TRABAJADOR
// ─────────────────────────────────────────────────────────────────────────────
class _PerfilTrabajadorView extends StatelessWidget {
  const _PerfilTrabajadorView();

  Future<void> _cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Mi Perfil',
            style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 32),
        Center(
          child: Column(children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: _primary.withOpacity(0.15),
              child: const Icon(Icons.person, size: 50, color: _primary),
            ),
            const SizedBox(height: 16),
            Text('Miembro del Equipo',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            Text('Groomer Profesional',
                style: GoogleFonts.poppins(
                    fontSize: 14, color: Colors.grey.shade600)),
          ]),
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 24),
        _opcion(
          icono: Icons.logout,
          titulo: 'Cerrar Sesión',
          colorIcono: Colors.red.shade400,
          textoColor: Colors.red.shade400,
          alPresionar: () => _cerrarSesion(context),
        ),
      ]),
    );
  }

  Widget _opcion({
    required IconData icono,
    required String titulo,
    required Color colorIcono,
    Color? textoColor,
    required VoidCallback alPresionar,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colorIcono.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icono, color: colorIcono, size: 22),
      ),
      title: Text(titulo,
          style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: textoColor ?? Colors.black87)),
      trailing: const Icon(Icons.arrow_forward_ios,
          size: 16, color: Colors.grey),
      onTap: alPresionar,
    );
  }
}
