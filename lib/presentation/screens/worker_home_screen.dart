import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:estetica_canina_m/services/api_service.dart';
import 'package:estetica_canina_m/presentation/screens/login_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PALETA
// ─────────────────────────────────────────────────────────────────────────────
const _pri    = Color(0xFF1A237E);
const _priMid = Color(0xFF283593);
const _priLt  = Color(0xFFE8EAF6);
const _acct   = Color(0xFF7986CB);

// ─────────────────────────────────────────────────────────────────────────────
// CATÁLOGO ESTADOS  (IDs según tabla estado_cita de la BD)
// ─────────────────────────────────────────────────────────────────────────────
const List<Map<String, dynamic>> _estados = [
  {'id': 1, 'nombre': 'Pendiente',    'icon': Icons.hourglass_empty_rounded,   'color': Color(0xFFFFA726)},
  {'id': 2, 'nombre': 'Confirmada',   'icon': Icons.verified_rounded,          'color': Color(0xFF42A5F5)},
  {'id': 3, 'nombre': 'En proceso',   'icon': Icons.play_circle_filled_rounded,'color': Color(0xFF26C6DA)},
  {'id': 4, 'nombre': 'Completada',   'icon': Icons.task_alt_rounded,          'color': Color(0xFF66BB6A)},
  {'id': 5, 'nombre': 'Cancelada',    'icon': Icons.cancel_rounded,            'color': Color(0xFFEF5350)},
  {'id': 6, 'nombre': 'Reprogramada', 'icon': Icons.event_repeat_rounded,      'color': Color(0xFFAB47BC)},
  {'id': 7, 'nombre': 'No asistió',   'icon': Icons.person_off_rounded,        'color': Color(0xFF78909C)},
];

Color _colorDeEstado(String estado) {
  final e = estado.toLowerCase();
  if (e.contains('pendiente'))    return const Color(0xFFFFA726);
  if (e.contains('confirmada'))   return const Color(0xFF42A5F5);
  if (e.contains('proceso'))      return const Color(0xFF26C6DA);
  if (e.contains('completada'))   return const Color(0xFF66BB6A);
  if (e.contains('cancelada'))    return const Color(0xFFEF5350);
  if (e.contains('reprogramada')) return const Color(0xFFAB47BC);
  if (e.contains('asisti'))       return const Color(0xFF78909C);
  return Colors.grey;
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER: CONVERTIR SERVICIOS
// ─────────────────────────────────────────────────────────────────────────────
String _servicios(dynamic raw) {
  if (raw == null) return 'Sin especificar';
  const cat = {
    1:'Baño básico', 2:'Baño medicado', 3:'Corte básico',
    4:'Corte especializado', 5:'Cepillado', 6:'Corte de uñas',
    7:'Limpieza oídos', 8:'Limpieza dental', 9:'Desparasitación ext.',
    10:'Desparasitación int.', 11:'Tratamiento piel', 12:'Spa canino',
    13:'Perfume/accesorios', 14:'Baño antipulgas', 15:'Baño y corte completo',
  };
  final nombres = <String>[];
  void add(dynamic item) {
    if (item is Map) {
      if (item['nombre'] != null) { nombres.add(item['nombre'].toString()); return; }
      final sid = int.tryParse(item['servicio_id']?.toString() ?? '');
      if (sid != null) nombres.add(cat[sid] ?? '#$sid');
    } else if (item is int) {
      nombres.add(cat[item] ?? '#$item');
    } else if (item is String) {
      final id = int.tryParse(item.trim());
      if (id != null) nombres.add(cat[id] ?? '#$id');
      else if (item.trim().isNotEmpty) nombres.add(item.trim());
    }
  }
  if (raw is List) { for (final i in raw) add(i); }
  else add(raw);
  return nombres.toSet().isEmpty ? 'Sin especificar' : nombres.toSet().join(', ');
}

// Corrección: nombres en lugar de names
String traducirServicios(dynamic raw) {
  if (raw == null) return 'Sin especificar';
  const cat = {
    1:'Baño básico', 2:'Baño medicado', 3:'Corte básico',
    4:'Corte especializado', 5:'Cepillado', 6:'Corte de uñas',
    7:'Limpieza oídos', 8:'Limpieza dental', 9:'Desparasitación ext.',
    10:'Desparasitación int.', 11:'Tratamiento piel', 12:'Spa canino',
    13:'Perfume/accesorios', 14:'Baño antipulgas', 15:'Baño y corte completo',
  };
  final nombres = <String>[];
  void add(dynamic item) {
    if (item is Map) {
      if (item['nombre'] != null) { nombres.add(item['nombre'].toString()); return; }
      final sid = int.tryParse(item['servicio_id']?.toString() ?? '');
      if (sid != null) nombres.add(cat[sid] ?? '#$sid');
    } else if (item is int) {
      nombres.add(cat[item] ?? '#$item');
    } else if (item is String) {
      final id = int.tryParse(item.trim());
      if (id != null) nombres.add(cat[id] ?? '#$id');
      else if (item.trim().isNotEmpty) nombres.add(item.trim());
    }
  }
  if (raw is List) { for (final i in raw) add(i); }
  else add(raw);
  return nombres.toSet().isEmpty ? 'Sin especificar' : nombres.toSet().join(', ');
}

String _val(dynamic v) {
  if (v == null || v.toString().trim().isEmpty || v.toString() == 'null') return '—';
  return v.toString();
}

// ─────────────────────────────────────────────────────────────────────────────
// DIÁLOGO SELECCIÓN DE ESTADO (los 7 estados)
// ─────────────────────────────────────────────────────────────────────────────
Future<void> _dialogoEstado(
    BuildContext ctx, int idCita, String estadoActual,
    Future<void> Function(int idCita, int nuevoId) onCambiar) async {
  await showDialog(
    context: ctx,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: _priLt, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.edit_calendar_rounded, color: _pri, size: 22),
        ),
        const SizedBox(width: 10),
        Text('Cambiar estado', style: GoogleFonts.poppins(
            fontSize: 17, fontWeight: FontWeight.bold)),
      ]),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _estados.map((e) {
            final activo = e['nombre'].toString().toLowerCase() ==
                estadoActual.toLowerCase();
            final c = e['color'] as Color;
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              decoration: BoxDecoration(
                color: activo ? c.withOpacity(0.10) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: activo ? c : Colors.grey.shade200, width: 1.2),
              ),
              child: ListTile(
                dense: true,
                leading: Icon(e['icon'] as IconData, color: c, size: 22),
                title: Text(e['nombre'] as String,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: activo ? FontWeight.bold : FontWeight.normal,
                        color: activo ? c : Colors.black87)),
                trailing: activo
                    ? Icon(Icons.check_rounded, color: c, size: 18) : null,
                onTap: () {
                  Navigator.pop(_);
                  if (!activo) onCambiar(idCita, e['id'] as int);
                },
              ),
            );
          }).toList(),
        ),
      ),
      actions: [TextButton(
        onPressed: () => Navigator.pop(_),
        child: Text('Cancelar',
            style: GoogleFonts.poppins(color: Colors.grey.shade600)),
      )],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. CONTENEDOR PRINCIPAL
// ─────────────────────────────────────────────────────────────────────────────
class WorkerHomeScreen extends StatefulWidget {
  const WorkerHomeScreen({super.key});
  @override
  State<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends State<WorkerHomeScreen> {
  int       _idx     = 0;
  Timer?    _timer;
  DateTime? _ultima;
  int?      _empId;
  String    _nombre  = 'Estilista';

  @override
  void initState() { super.initState(); _iniciar(); }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _iniciar() async {
    final prefs = await SharedPreferences.getInstance();
    _empId  = prefs.getInt('empleado_id');
    _nombre = prefs.getString('empleado_nombre') ?? 'Estilista';
    if (_empId == null || !mounted) return;
    // Forzar rebuild para que _AgendaView reciba el empId correcto desde el inicio
    setState(() {});
    _ultima = DateTime.now();
    _timer  = Timer.periodic(const Duration(seconds: 30), (_) => _poll());
  }

  Future<void> _poll() async {
    if (_empId == null || !mounted) return;
    try {
      final n = await ApiService().obtenerNotificacionesEstilista(
          empleadoId: _empId!, desde: _ultima);
      _ultima = DateTime.now();
      if (n.isNotEmpty && mounted) { for (final c in n) _notif(c); }
    } catch (_) {}
  }

  void _notif(dynamic c) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    duration: const Duration(seconds: 5),
    backgroundColor: _pri,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    content: Row(children: [
      const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 22),
      const SizedBox(width: 10),
      Expanded(child: Text(
          'Nueva cita: ${c['mascota_nombre'] ?? 'Mascota'}\n'
          '${c['fecha'] ?? ''}  ${c['hora'] ?? ''}',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13))),
    ]),
    action: SnackBarAction(label: 'Ver', textColor: Colors.yellow,
        onPressed: () => setState(() => _idx = 0)),
  ));

  @override
  Widget build(BuildContext context) {
    final screens = [
      _AgendaView(empId: _empId),
      _HistorialView(empId: _empId),
      _PerfilView(nombre: _nombre),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2FF),
      body: SafeArea(child: screens[_idx]),
      bottomNavigationBar: _navBar(),
    );
  }

  Widget _navBar() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08),
          blurRadius: 12, offset: const Offset(0, -3))],
    ),
    child: BottomNavigationBar(
      currentIndex: _idx,
      onTap: (i) => setState(() => _idx = i),
      selectedItemColor: _pri,
      unselectedItemColor: Colors.grey.shade400,
      backgroundColor: Colors.transparent,
      elevation: 0,
      selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11),
      unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today_rounded), label: 'Agenda'),
        BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: 'Historial'),
        BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Perfil'),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. AGENDA
// ─────────────────────────────────────────────────────────────────────────────
class _AgendaView extends StatefulWidget {
  final int? empId;
  const _AgendaView({required this.empId});
  @override
  State<_AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<_AgendaView> {
  final _api    = ApiService();
  bool _loading = true;
  List<dynamic> _citas = [];

  @override
  void initState() { super.initState(); _cargar(); }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    if (widget.empId != null) {
      final data = await _api.obtenerCitasEstilista(widget.empId!);
      // Filtrar solo las citas agendadas para HOY
      final hoy = DateTime.now();
      final hoyCadena =
          '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
      final citasDeHoy = data.where((c) {
        final fechaCita = (c['fecha'] ?? '').toString();
        return fechaCita == hoyCadena;
      }).toList();
      if (mounted) setState(() { _citas = citasDeHoy; _loading = false; });
    } else {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cambiarEstado(int idCita, int nuevoId) async {
    final ok = await _api.actualizarEstadoCita(idCita, nuevoId);
    if (mounted) {
      _snack(ok ? '¡Estado actualizado!' : 'Error al actualizar',
          ok ? Colors.green : Colors.red);
      if (ok) _cargar();
    }
  }

  void _snack(String m, Color c) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(m, style: GoogleFonts.poppins()),
      backgroundColor: c,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _pri));
    return Column(children: [
      _Encabezado(
        titulo: 'Mi Agenda',
        sub: _citas.isEmpty
            ? 'Sin citas para hoy'
            : '${_citas.length} cita${_citas.length != 1 ? 's' : ''} para hoy',
        trailing: IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _cargar),
      ),
      Expanded(
        child: _citas.isEmpty
            ? _Vacio(
                icon: Icons.event_available_rounded,
                msg: '¡Agenda despejada!',
                sub: 'No tienes citas pendientes por ahora 🐶')
            : RefreshIndicator(
                onRefresh: _cargar, color: _pri,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                  itemCount: _citas.length,
                  itemBuilder: (_, i) {
                    final c = _citas[i];
                    final rawId  = c['clave'];
                    final idCita = rawId != null
                        ? int.tryParse(rawId.toString()) ?? 0 : 0;
                    final estado = (c['estado'] ?? 'Pendiente') as String;

                    return _TarjetaAgenda(
                      cita: c,
                      idCita: idCita,
                      onEstado: () => _dialogoEstado(
                          context, idCita, estado, _cambiarEstado),
                      onMascota: () {
                        final mid = c['mascota_id'] as int?;
                        if (mid == null) {
                          _snack('ID de mascota no disponible.', Colors.orange);
                          return;
                        }
                        Navigator.push(context, MaterialPageRoute(
                            builder: (_) => _DetalleMascota(
                                mascotaId: mid, citaActiva: c, api: _api)));
                      },
                      onObservacion: () {
                        final el = estado.toLowerCase();
                        if (!el.contains('proceso') && !el.contains('completada')) {
                          _snack('Cambia a "En proceso" primero.', Colors.orange);
                          return;
                        }
                        _abrirObs(context, idCita, c);
                      },
                    );
                  },
                ),
              ),
      ),
    ]);
  }

  void _abrirObs(BuildContext ctx, int idCita, dynamic c) =>
      showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (bc) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(bc).viewInsets.bottom),
          child: _FormObs(
            idCita: idCita,
            obsInicial:  c['observaciones'] ?? '',
            peloInicial: c['condicion_pelo'] ?? '',
            pielInicial: c['condicion_piel'] ?? '',
            api: _api, onGuardado: _cargar,
          ),
        ),
      );
}

// ── Tarjeta Agenda ───────────────────────────────────────────────────────────
class _TarjetaAgenda extends StatelessWidget {
  final dynamic cita;
  final int idCita;
  final VoidCallback onEstado, onMascota, onObservacion;
  const _TarjetaAgenda({
    required this.cita, required this.idCita,
    required this.onEstado, required this.onMascota, required this.onObservacion,
  });

  @override
  Widget build(BuildContext context) {
    final nombre   = cita['mascota_nombre'] ?? 'Sin nombre';
    final hora     = cita['hora'] ?? '--:--';
    final fecha    = cita['fecha'] ?? '-';
    final estado   = (cita['estado'] ?? 'Pendiente') as String;
    final servicio = traducirServicios(cita['servicios'] ?? cita['servicios_nombres']);
    final obs      = (cita['observaciones'] ?? '').toString();
    final color    = _colorDeEstado(estado);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.15),
              blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: [
        // ── Franja header ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.09),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.18), shape: BoxShape.circle),
              child: Icon(Icons.pets_rounded, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.bold,
                    color: Colors.black87)),
                Text(servicio, style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.grey.shade600)),
              ],
            )),
            // Badge estado (tappable)
            GestureDetector(
              onTap: onEstado,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(estado, style: GoogleFonts.poppins(
                      fontSize: 11, fontWeight: FontWeight.w600,
                      color: Colors.white)),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_drop_down, color: Colors.white, size: 16),
                ]),
              ),
            ),
          ]),
        ),

        // ── Cuerpo ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.schedule_rounded, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text('$fecha  ·  $hora', style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey.shade700)),
            ]),
            if (obs.isNotEmpty) ...[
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
                    const Icon(Icons.sticky_note_2_rounded,
                        size: 16, color: Colors.amber),
                    const SizedBox(width: 6),
                    Expanded(child: Text(obs,
                        style: GoogleFonts.poppins(fontSize: 12,
                            color: Colors.brown.shade700))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _outBtn(Icons.pets_rounded, 'Ver mascota', color, onMascota)),
              const SizedBox(width: 8),
              Expanded(child: _fillBtn(Icons.add_comment_rounded, 'Observación', color, onObservacion)),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _outBtn(IconData ic, String l, Color c, VoidCallback fn) =>
      OutlinedButton.icon(
        onPressed: fn,
        icon: Icon(ic, size: 15, color: c),
        label: Text(l, style: GoogleFonts.poppins(
            fontSize: 11, color: c, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: c),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
      );

  Widget _fillBtn(IconData ic, String l, Color c, VoidCallback fn) =>
      ElevatedButton.icon(
        onPressed: fn,
        icon: Icon(ic, size: 15, color: Colors.white),
        label: Text(l, style: GoogleFonts.poppins(
            fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: c, elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. HISTORIAL
// ─────────────────────────────────────────────────────────────────────────────
class _HistorialView extends StatefulWidget {
  final int? empId;
  const _HistorialView({required this.empId});
  @override
  State<_HistorialView> createState() => _HistorialViewState();
}

class _HistorialViewState extends State<_HistorialView> {
  final _api    = ApiService();
  bool _loading = true;
  List<dynamic> _citas = [];

  @override
  void initState() { super.initState(); _cargar(); }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    if (widget.empId != null) {
      final data = await _api.obtenerJornadaEstilista(widget.empId!);
      if (mounted) setState(() { _citas = data; _loading = false; });
    } else {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cambiarEstado(int idCita, int nuevoId) async {
    final ok = await _api.actualizarEstadoCita(idCita, nuevoId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Estado actualizado' : 'Error al actualizar',
            style: GoogleFonts.poppins()),
        backgroundColor: ok ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      if (ok) _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _pri));
    return Column(children: [
      _Encabezado(
        titulo: 'Historial',
        sub: '${_citas.length} servicio${_citas.length != 1 ? 's' : ''} atendido${_citas.length != 1 ? 's' : ''}',
        trailing: IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _cargar),
      ),
      Expanded(
        child: _citas.isEmpty
            ? _Vacio(icon: Icons.history_rounded, msg: 'Sin historial aún',
                sub: 'Tus servicios completados aparecerán aquí')
            : RefreshIndicator(
                onRefresh: _cargar, color: _pri,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                  itemCount: _citas.length,
                  itemBuilder: (_, i) {
                    final c = _citas[i];
                    final idCita = c['clave'];
                    final estado = (c['estado'] ?? 'Completada') as String;
                    final color  = _colorDeEstado(estado);
                    return _TarjetaHistorial(
                      cita: c, color: color,
                      onEstado: () => _dialogoEstado(
                          context, idCita, estado, _cambiarEstado),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}

class _TarjetaHistorial extends StatelessWidget {
  final dynamic cita;
  final Color color;
  final VoidCallback onEstado;
  const _TarjetaHistorial({required this.cita, required this.color, required this.onEstado});

  @override
  Widget build(BuildContext context) {
    final nombre   = cita['mascota_nombre'] ?? 'Mascota';
    final fecha    = cita['fecha'] ?? '-';
    final estado   = (cita['estado'] ?? '-') as String;
    final servicios = traducirServicios(cita['servicios'] ?? cita['servicios_nombres']);
    final pelo     = _val(cita['condicion_pelo']);
    final piel     = _val(cita['condicion_piel']);
    final obs      = _val(cita['observaciones']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: color.withOpacity(0.15),
          child: Icon(Icons.pets_rounded, color: color, size: 20),
        ),
        title: Text(nombre, style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Row(children: [
          Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey.shade500),
          const SizedBox(width: 4),
          Text(fecha, style: GoogleFonts.poppins(
              fontSize: 12, color: Colors.grey.shade600)),
        ]),
        trailing: GestureDetector(
          onTap: onEstado,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(estado, style: GoogleFonts.poppins(
                  fontSize: 10, fontWeight: FontWeight.w600, color: color)),
              const SizedBox(width: 2),
              Icon(Icons.edit_rounded, size: 11, color: color),
            ]),
          ),
        ),
        children: [
          const Divider(height: 8),
          _fila(Icons.cleaning_services_rounded, 'Servicios', servicios),
          _fila(Icons.content_cut_rounded, 'Condición pelo', pelo),
          _fila(Icons.water_drop_rounded, 'Condición piel', piel),
          _fila(Icons.sticky_note_2_rounded, 'Observaciones', obs),
        ],
      ),
    );
  }

  Widget _fila(IconData ic, String label, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(ic, size: 15, color: _acct),
      const SizedBox(width: 8),
      Expanded(child: RichText(text: TextSpan(children: [
        TextSpan(text: '$label: ', style: GoogleFonts.poppins(
            fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
        TextSpan(text: v, style: GoogleFonts.poppins(
            fontSize: 12, color: Colors.grey.shade700)),
      ]))),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. DETALLE MASCOTA
// ─────────────────────────────────────────────────────────────────────────────
class _DetalleMascota extends StatefulWidget {
  final int mascotaId;
  final Map<String, dynamic> citaActiva;
  final ApiService api;
  const _DetalleMascota(
      {required this.mascotaId, required this.citaActiva, required this.api});
  @override
  State<_DetalleMascota> createState() => _DetalleMascotaState();
}

class _DetalleMascotaState extends State<_DetalleMascota> {
  bool _loading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() { super.initState(); _cargar(); }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final res = await widget.api.obtenerHistorialMascota(widget.mascotaId);
    if (mounted) setState(() { _data = res; _loading = false; });
  }

  String _edad(String? f) {
    if (f == null || f.isEmpty || f == 'null') return 'No registrada';
    try {
      final n = DateTime.parse(f);
      final h = DateTime.now();
      int e = h.year - n.year;
      if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
      if (e <= 0) {
        int m = h.month - n.month + (h.year - n.year) * 12;
        if (h.day < n.day) m--;
        return m > 0 ? '$m meses' : 'Recién nacido';
      }
      return '$e años';
    } catch (_) { return 'Desconocida'; }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF0F2FF),
    appBar: AppBar(
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft,
              end: Alignment.bottomRight, colors: [_pri, _priMid]),
        ),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      title: Text('Ficha Clínica', style: GoogleFonts.poppins(
          color: Colors.white, fontWeight: FontWeight.bold)),
      centerTitle: true,
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: _pri))
        : _data == null
            ? Center(child: Text('No se pudo cargar.',
                style: GoogleFonts.poppins(color: Colors.grey)))
            : _body(),
  );

  Widget _body() {
    final nombre    = _data!['mascota_nombre']?.toString() ?? 'Sin nombre';
    final historial = (_data!['historial'] as List?) ?? [];
    final ci = widget.citaActiva;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Card gradiente ──
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_pri, _priMid]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: _pri.withOpacity(0.3),
                blurRadius: 16, offset: const Offset(0, 6))],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            CircleAvatar(
              radius: 46,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: const Icon(Icons.pets_rounded, size: 46, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(nombre, style: GoogleFonts.poppins(fontSize: 22,
                fontWeight: FontWeight.bold, color: Colors.white)),
            Text('${_data!['total'] ?? 0} visita(s)',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 14),
        _card('Datos de la mascota', [
          _par(Icons.category_rounded, 'Raza',
              _data!['raza']?.toString() ?? ci['raza']?.toString() ?? '-'),
          _par(Icons.cake_rounded, 'Edad', _edad(_data!['fechaNac']?.toString())),
          _par(Icons.male_rounded, 'Sexo', _data!['sexo']?.toString() ?? '-'),
          _par(Icons.monitor_weight_rounded, 'Peso',
              _data!['peso'] != null ? '${_data!['peso']} kg' : 'No registrado'),
        ]),
        const SizedBox(height: 10),
        _card('Cita actual', [
          _par(Icons.cleaning_services_rounded, 'Servicio',
              traducirServicios(ci['servicios'] ?? ci['servicios_nombres'])),
          _par(Icons.schedule_rounded, 'Hora', ci['hora'] ?? '-'),
          _par(Icons.person_rounded, 'Estilista',
              (ci['empleado_nombre'] != null && ci['empleado_nombre'].toString().trim().isNotEmpty)
                  ? ci['empleado_nombre'].toString()
                  : 'Por asignar'),
          if ((ci['observaciones'] ?? '').toString().trim().isNotEmpty)
            _par(Icons.sticky_note_2_rounded, 'Observaciones',
                ci['observaciones'].toString()),
        ]),
        const SizedBox(height: 14),
        Text('Historial De Citas', style: GoogleFonts.poppins(
            fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 8),
        if (historial.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text('Mascota de primer ingreso.',
                style: GoogleFonts.poppins(color: Colors.grey.shade600))),
          )
        else
          ...historial.map((h) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(14)),
            child: ExpansionTile(
              leading: const Icon(Icons.history_toggle_off_rounded, color: _acct),
              title: Text('${h['fecha'] ?? '-'}  ${h['hora'] ?? ''}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
              subtitle: Text(h['estado'] ?? '-',
                  style: GoogleFonts.poppins(fontSize: 11,
                      color: _colorDeEstado(h['estado'] ?? ''))),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _par(Icons.cleaning_services_rounded, 'Servicios',
                    traducirServicios(h['servicios'])),
                _par(Icons.content_cut_rounded, 'Pelo', _val(h['condicion_pelo'])),
                _par(Icons.water_drop_rounded, 'Piel', _val(h['condicion_piel'])),
                _par(Icons.sticky_note_2_rounded, 'Obs.', _val(h['observaciones'])),
              ],
            ),
          )),
      ],
    );
  }

  Widget _card(String titulo, List<Widget> hijos) => Container(
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titulo, style: GoogleFonts.poppins(fontSize: 13,
          fontWeight: FontWeight.bold, color: _pri)),
      const Divider(height: 14),
      ...hijos,
    ]),
  );

  Widget _par(IconData ic, String label, String val) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(ic, size: 16, color: _pri),
      const SizedBox(width: 8),
      Expanded(child: RichText(text: TextSpan(children: [
        TextSpan(text: '$label: ', style: GoogleFonts.poppins(
            fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
        TextSpan(text: val, style: GoogleFonts.poppins(
            fontSize: 13, color: Colors.grey.shade700)),
      ]))),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. FORMULARIO OBSERVACIÓN
// ─────────────────────────────────────────────────────────────────────────────
class _FormObs extends StatefulWidget {
  final int idCita;
  final String obsInicial, peloInicial, pielInicial;
  final ApiService api;
  final VoidCallback onGuardado;
  const _FormObs({
    required this.idCita, required this.obsInicial,
    required this.peloInicial, required this.pielInicial,
    required this.api, required this.onGuardado,
  });
  @override
  State<_FormObs> createState() => _FormObsState();
}

class _FormObsState extends State<_FormObs> {
  late final TextEditingController _obs, _pelo, _piel;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _obs  = TextEditingController(text: widget.obsInicial);
    _pelo = TextEditingController(text: widget.peloInicial);
    _piel = TextEditingController(text: widget.pielInicial);
  }

  @override
  void dispose() { _obs.dispose(); _pelo.dispose(); _piel.dispose(); super.dispose(); }

  Future<void> _guardar() async {
    setState(() => _saving = true);
    final ok = await widget.api.guardarObservacionCita(
      citaId: widget.idCita,
      observaciones: _obs.text.trim(),
      condicionPelo: _pelo.text.trim(),
      condicionPiel: _piel.text.trim(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '¡Observaciones guardadas!' : 'Error al guardar.',
            style: GoogleFonts.poppins()),
        backgroundColor: ok ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      if (ok) { widget.onGuardado(); Navigator.pop(context); }
      else setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: Container(width: 40, height: 4,
          decoration: BoxDecoration(color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2)))),
      const SizedBox(height: 16),
      Row(children: [
        Container(padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: _priLt, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.add_comment_rounded, color: _pri, size: 22)),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Observaciones', style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.bold)),
          Text('Cita #${widget.idCita}', style: GoogleFonts.poppins(
              fontSize: 11, color: Colors.grey.shade600)),
        ]),
      ]),
      const SizedBox(height: 16),
      _tf(_obs, 'Observaciones generales',
          'ej. El cliente solicita corte específico...', Icons.notes_rounded, lines: 3),
      const SizedBox(height: 12),
      _tf(_pelo, 'Condición del pelo',
          'ej. Corto seco, largo enredado...', Icons.content_cut_rounded),
      const SizedBox(height: 12),
      _tf(_piel, 'Condición de la piel',
          'ej. Normal, seca, irritada...', Icons.water_drop_rounded),
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: _saving ? null : _guardar,
        style: ElevatedButton.styleFrom(
          backgroundColor: _pri, elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: _saving
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.save_rounded, color: Colors.white),
        label: Text(_saving ? 'Guardando...' : 'Guardar Observaciones',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 15,
                fontWeight: FontWeight.w600)),
      ),
    ]),
  );

  Widget _tf(TextEditingController ctrl, String label, String hint,
      IconData ic, {int lines = 1}) => TextField(
    controller: ctrl, maxLines: lines,
    style: GoogleFonts.poppins(fontSize: 14),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
      hintText: hint,
      hintStyle: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade400),
      prefixIcon: Icon(ic, color: _pri, size: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _pri, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      fillColor: Colors.grey.shade50, filled: true,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. PERFIL
// ─────────────────────────────────────────────────────────────────────────────
class _PerfilView extends StatelessWidget {
  final String nombre;
  const _PerfilView({required this.nombre});

  Future<void> _salir(BuildContext ctx) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (ctx.mounted) Navigator.pushAndRemoveUntil(ctx,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (r) => false);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    _Encabezado(titulo: 'Mi Perfil', sub: 'Groomer Profesional'),
    Expanded(child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(child: Column(children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_pri, _priMid]),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: _pri.withOpacity(0.3),
                  blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: const Icon(Icons.person_rounded, size: 56, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Text(nombre, style: GoogleFonts.poppins(fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.black87)),
          Text('Groomer Profesional', style: GoogleFonts.poppins(
              fontSize: 13, color: Colors.grey.shade600)),
        ])),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.logout_rounded, color: Colors.red.shade400, size: 22),
          ),
          title: Text('Cerrar Sesión', style: GoogleFonts.poppins(
              fontSize: 15, fontWeight: FontWeight.w500, color: Colors.red.shade400)),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          onTap: () => _salir(context),
        ),
      ],
    )),
  ]);
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGETS COMUNES
// ─────────────────────────────────────────────────────────────────────────────
class _Encabezado extends StatelessWidget {
  final String titulo, sub;
  final Widget? trailing;
  const _Encabezado({required this.titulo, required this.sub, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft,
          end: Alignment.bottomRight, colors: [_pri, _priMid]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      boxShadow: [BoxShadow(color: Color(0x441A237E), blurRadius: 14,
          offset: Offset(0, 6))],
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: GoogleFonts.poppins(fontSize: 22,
            fontWeight: FontWeight.bold, color: Colors.white)),
        Text(sub, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70)),
      ])),
      if (trailing != null) trailing!,
    ]),
  );
}

class _Vacio extends StatelessWidget {
  final IconData icon;
  final String msg, sub;
  const _Vacio({required this.icon, required this.msg, required this.sub});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: _priLt, shape: BoxShape.circle),
        child: Icon(icon, size: 64, color: _acct),
      ),
      const SizedBox(height: 20),
      Text(msg, style: GoogleFonts.poppins(fontSize: 18,
          fontWeight: FontWeight.bold, color: Colors.black87)),
      const SizedBox(height: 6),
      Text(sub, style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
          textAlign: TextAlign.center),
    ]),
  );
}
