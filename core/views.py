from django.shortcuts import render, redirect, get_object_or_404
from django.contrib import messages
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
import json
from django.utils import timezone
from django.db.models import Sum, Count, Q
from .models import (
    Empleado, Cliente, EstadoCliente, TelefonoCliente,
    Mascota, Raza, EstadoMascota, Tamano,
    Cita, EstadoCita, DetalleCita,
    Servicio, Pago, TipoPago, Area, Puesto,
    TelefonoEmpleado
)

# ── ÁREA IDs ──────────────────────────────────────────────────────────────────
AREA_GERENTE = 1  # área 'Gerente' en BD


def login_view(request):
    if request.method == "POST":
        username = request.POST.get("username")
        password = request.POST.get("password")
        try:
            empleado = Empleado.objects.select_related('puesto__area').get(
                usuario=username, claveacceso=password
            )
            request.session['empleado_id'] = empleado.clave
            request.session['empleado_nombre'] = f"{empleado.nombre.strip()} {empleado.primerapel.strip()}"
            request.session['empleado_area'] = empleado.puesto.area.clave
            request.session['empleado_puesto'] = empleado.puesto.nombre
            # Routing by role
            if empleado.puesto.area.clave == AREA_GERENTE:
                return redirect('gerencia')
            else:
                return redirect('administrativo')
        except Empleado.DoesNotExist:
            messages.error(request, "Usuario o contraseña incorrectos")
    return render(request, "core/index.html")


def logout_view(request):
    request.session.flush()
    return redirect('login')


def _require_session(request):
    return 'empleado_id' in request.session


def _require_gerente(request):
    return request.session.get('empleado_area') == AREA_GERENTE


def administrativo(request):
    if not _require_session(request):
        return redirect('login')
    nombre = request.session.get('empleado_nombre', '')
    iniciales = ''.join(p[0].upper() for p in nombre.split()[:2]) if nombre else 'U'
    return render(request, "core/administrativo.html", {
        'empleado': {'nombre': nombre, 'iniciales': iniciales}
    })


def gerencia(request):
    if not _require_session(request):
        return redirect('login')
    if not _require_gerente(request):
        return redirect('administrativo')
    nombre = request.session.get('empleado_nombre', '')
    puesto = request.session.get('empleado_puesto', 'Gerente')
    iniciales = ''.join(p[0].upper() for p in nombre.split()[:2]) if nombre else 'G'
    return render(request, "core/gerencia.html", {
        'gerente': {'nombre': nombre, 'iniciales': iniciales, 'puesto': puesto}
    })


# ── API CLIENTES ──────────────────────────────────────────────────────────────

@csrf_exempt
def api_clientes(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        qs = Cliente.objects.select_related('estado').all()
        if q:
            from django.db.models import Q
            qs = qs.filter(Q(nombre__icontains=q)|Q(primerapel__icontains=q)|Q(correo__icontains=q))
        data = []
        for c in qs:
            tel = TelefonoCliente.objects.filter(cliente=c).first()
            mascotas_count = Mascota.objects.filter(cliente=c).count()
            data.append({
                "clave": c.clave,
                "nombre": c.nombre,
                "primerApel": c.primerapel,
                "segApel": c.segapel or '',
                "correo": c.correo or '',
                "telefono": tel.telefono if tel else '',
                "estado": c.estado.nombre,
                "estado_id": c.estado.clave,
                "mascotas": mascotas_count,
            })
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            estado_obj = EstadoCliente.objects.get(clave=body.get("estado_id", 1))
            cliente = Cliente.objects.create(
                nombre=body["nombre"],
                primerapel=body["primerApel"],
                segapel=body.get("segApel", ""),
                correo=body.get("correo") or None,
                estado=estado_obj
            )
            tel = body.get("telefono", "").strip()
            if tel:
                TelefonoCliente.objects.create(telefono=tel, cliente=cliente)
            return JsonResponse({"ok": True, "clave": cliente.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})

    return JsonResponse({"ok": False, "error": "Método no permitido"})


@csrf_exempt
def api_cliente_detalle(request, pk):
    cliente = get_object_or_404(Cliente, clave=pk)
    if request.method == "GET":
        tel = TelefonoCliente.objects.filter(cliente=cliente).first()
        mascotas = Mascota.objects.filter(cliente=cliente).select_related('raza')
        return JsonResponse({"ok": True, "data": {
            "clave": cliente.clave,
            "nombre": cliente.nombre,
            "primerApel": cliente.primerapel,
            "segApel": cliente.segapel or '',
            "correo": cliente.correo or '',
            "telefono": tel.telefono if tel else '',
            "estado": cliente.estado.nombre,
            "estado_id": cliente.estado.clave,
            "mascotas": [{"nombre": m.nombre, "raza": m.raza.nombre} for m in mascotas],
        }})
    elif request.method == "PUT":
        try:
            body = json.loads(request.body)
            cliente.nombre = body["nombre"]
            cliente.primerapel = body["primerApel"]
            cliente.segapel = body.get("segApel", "")
            cliente.correo = body.get("correo") or None
            cliente.estado = EstadoCliente.objects.get(clave=body.get("estado_id", 1))
            cliente.save()
            tel_val = body.get("telefono", "").strip()
            if tel_val:
                tel_obj = TelefonoCliente.objects.filter(cliente=cliente).first()
                if tel_obj:
                    tel_obj.telefono = tel_val
                    tel_obj.save()
                else:
                    TelefonoCliente.objects.create(telefono=tel_val, cliente=cliente)
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    elif request.method == "DELETE":
        try:
            estado_inactivo = EstadoCliente.objects.get(nombre__icontains='Inactivo')
            cliente.estado = estado_inactivo
            cliente.save()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


# ── API MASCOTAS ──────────────────────────────────────────────────────────────

@csrf_exempt
def api_mascotas(request):
    if request.method == "GET":
        from django.db.models import Q
        q = request.GET.get('q', '').strip()
        qs = Mascota.objects.select_related('cliente', 'raza', 'estado_mascota').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q)|Q(cliente__nombre__icontains=q))
        data = []
        for m in qs:
            data.append({
                "clave": m.clave,
                "nombre": m.nombre,
                "fechaNac": str(m.fechanac) if m.fechanac else '',
                "peso": str(m.peso) if m.peso else '',
                "observaciones": m.observaciones or '',
                "estado": m.estado_mascota.nombre,
                "estado_id": m.estado_mascota.clave,
                "cliente_id": m.cliente.clave,
                "cliente_nombre": f"{m.cliente.nombre} {m.cliente.primerapel}",
                "raza_id": m.raza.clave,
                "raza_nombre": m.raza.nombre,
            })
        return JsonResponse({"ok": True, "data": data})
    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            mascota = Mascota.objects.create(
                nombre=body["nombre"],
                fechanac=body.get("fechaNac") or None,
                peso=body.get("peso") or None,
                observaciones=body.get("observaciones", ""),
                cliente=get_object_or_404(Cliente, clave=body["cliente_id"]),
                raza=get_object_or_404(Raza, clave=body["raza_id"]),
                estado_mascota=EstadoMascota.objects.get(clave=body.get("estado_id", 1)),
            )
            return JsonResponse({"ok": True, "clave": mascota.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


@csrf_exempt
def api_mascota_detalle(request, pk):
    mascota = get_object_or_404(Mascota, clave=pk)
    if request.method == "PUT":
        try:
            body = json.loads(request.body)
            mascota.nombre = body["nombre"]
            mascota.fechanac = body.get("fechaNac") or None
            mascota.peso = body.get("peso") or None
            mascota.observaciones = body.get("observaciones", "")
            mascota.cliente = get_object_or_404(Cliente, clave=body["cliente_id"])
            mascota.raza = get_object_or_404(Raza, clave=body["raza_id"])
            mascota.estado_mascota = EstadoMascota.objects.get(clave=body.get("estado_id", 1))
            mascota.save()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    elif request.method == "DELETE":
        try:
            mascota.estado_mascota = EstadoMascota.objects.get(nombre__icontains='Inactivo')
            mascota.save()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


# ── API CITAS ─────────────────────────────────────────────────────────────────

@csrf_exempt
def api_citas(request):
    if request.method == "GET":
        from django.db.models import Q
        q = request.GET.get('q', '').strip()
        qs = Cita.objects.select_related('mascota__cliente', 'estado_cita').all().order_by('-fecha', '-hora')
        if q:
            qs = qs.filter(Q(mascota__nombre__icontains=q)|Q(mascota__cliente__nombre__icontains=q))
        data = []
        for c in qs:
            data.append({
                "clave": c.clave,
                "fecha": str(c.fecha),
                "hora": str(c.hora)[:5],
                "observaciones": c.observaciones or '',
                "condicion_pelo": c.condicion_pelo or '',
                "condicion_piel": c.condicion_piel or '',
                "estado": c.estado_cita.nombre,
                "estado_id": c.estado_cita.clave,
                "mascota_id": c.mascota.clave,
                "mascota_nombre": c.mascota.nombre,
                "cliente_nombre": f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
            })
        return JsonResponse({"ok": True, "data": data})
    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            cita = Cita.objects.create(
                fecha=body["fecha"],
                hora=body["hora"],
                observaciones=body.get("observaciones", ""),
                condicion_pelo=body.get("condicion_pelo", ""),
                condicion_piel=body.get("condicion_piel", ""),
                mascota=get_object_or_404(Mascota, clave=body["mascota_id"]),
                estado_cita=get_object_or_404(EstadoCita, clave=body["estado_id"]),
            )
            return JsonResponse({"ok": True, "clave": cita.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


@csrf_exempt
def api_cita_detalle(request, pk):
    cita = get_object_or_404(Cita, clave=pk)
    if request.method == "PUT":
        try:
            body = json.loads(request.body)
            cita.fecha = body["fecha"]
            cita.hora = body["hora"]
            cita.observaciones = body.get("observaciones", "")
            cita.condicion_pelo = body.get("condicion_pelo", "")
            cita.condicion_piel = body.get("condicion_piel", "")
            cita.mascota = get_object_or_404(Mascota, clave=body["mascota_id"])
            cita.estado_cita = get_object_or_404(EstadoCita, clave=body["estado_id"])
            cita.save()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    elif request.method == "DELETE":
        try:
            cita.delete()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


# ── API PAGOS ─────────────────────────────────────────────────────────────────

@csrf_exempt
def api_pagos(request):
    if request.method == "GET":
        from django.db.models import Q
        q = request.GET.get('q', '').strip()
        qs = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago').all().order_by('-fecha_pago')
        if q:
            qs = qs.filter(Q(cita__mascota__cliente__nombre__icontains=q)|Q(cita__mascota__nombre__icontains=q))
        data = []
        for p in qs:
            data.append({
                "clave": p.clave,
                "fecha_pago": p.fecha_pago.strftime('%Y-%m-%d %H:%M'),
                "monto_total": str(p.monto_total),
                "tipo_pago": p.tipo_pago.nombre,
                "tipo_pago_id": p.tipo_pago.clave,
                "cita_id": p.cita.clave,
                "mascota_nombre": p.cita.mascota.nombre,
                "cliente_nombre": f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}",
            })
        return JsonResponse({"ok": True, "data": data})
    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            cita = get_object_or_404(Cita, clave=body["cita_id"])
            if Pago.objects.filter(cita=cita).exists():
                return JsonResponse({"ok": False, "error": "Esta cita ya tiene un pago registrado"})
            pago = Pago.objects.create(
                fecha_pago=timezone.now(),
                monto_total=body["monto_total"],
                tipo_pago=get_object_or_404(TipoPago, clave=body["tipo_pago_id"]),
                cita=cita,
            )
            return JsonResponse({"ok": True, "clave": pago.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


# ── API SERVICIOS ─────────────────────────────────────────────────────────────

def api_servicios(request):
    data = [{"clave": s.clave, "nombre": s.nombre, "precio": str(s.precio), "descripcion": s.descripcion or ''} for s in Servicio.objects.all()]
    return JsonResponse({"ok": True, "data": data})


# ── API CATÁLOGOS ─────────────────────────────────────────────────────────────

def api_catalogos(request):
    razas = [{"clave": r.clave, "nombre": r.nombre, "tamano": r.tamano.nombre} for r in Raza.objects.select_related('tamano').all()]
    clientes_activos = [
        {"clave": c.clave, "nombre": f"{c.nombre} {c.primerapel} {c.segapel or ''}".strip()}
        for c in Cliente.objects.filter(estado__nombre__icontains='Activo')
    ]
    mascotas_activas = [
        {"clave": m.clave, "nombre": m.nombre, "cliente": f"{m.cliente.nombre} {m.cliente.primerapel}"}
        for m in Mascota.objects.select_related('cliente').filter(estado_mascota__nombre__icontains='Activo')
    ]
    estados_cliente = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCliente.objects.all()]
    estados_mascota = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoMascota.objects.all()]
    estados_cita = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCita.objects.all()]
    tipos_pago = [{"clave": t.clave, "nombre": t.nombre} for t in TipoPago.objects.all()]
    pagadas = set(Pago.objects.values_list('cita_id', flat=True))
    citas_sin_pago = [
        {"clave": c.clave, "label": f"#{c.clave} – {c.mascota.nombre} ({c.mascota.cliente.nombre}) – {c.fecha}"}
        for c in Cita.objects.select_related('mascota__cliente').all()
        if c.clave not in pagadas
    ]
    return JsonResponse({
        "ok": True,
        "razas": razas,
        "clientes_activos": clientes_activos,
        "mascotas_activas": mascotas_activas,
        "estados_cliente": estados_cliente,
        "estados_mascota": estados_mascota,
        "estados_cita": estados_cita,
        "tipos_pago": tipos_pago,
        "citas_sin_pago": citas_sin_pago,
    })

# ----------------------------------------------------------------------------------------------------
@csrf_exempt
def api_login(request):
    if request.method == 'POST':
        try:
            data = json.loads(request.body)
            username = data.get('username')
            password = data.get('password')
            empleado = Empleado.objects.get(usuario=username, claveacceso=password)

            return JsonResponse({
                'ok': True,
                'rol': 'trabajador',
                'nombre': empleado.nombre.strip()
            }, status=200)
        except Empleado.DoesNotExist:
            return JsonResponse({'error': 'Usuario incorrecto'}, status=401)
    return JsonResponse({'error': 'Error'}, status=400)

# ══════════════════════════════════════════════════════════════════════════════
# ── API GERENCIA ──────────────────────────────────────────────────────────────
# ══════════════════════════════════════════════════════════════════════════════

def api_gerencia_dashboard(request):
    """KPIs para el dashboard de gerencia."""
    total_clientes = Cliente.objects.count()
    clientes_activos = Cliente.objects.filter(estado__nombre__icontains='Activo').count()
    total_mascotas = Mascota.objects.count()
    total_citas = Cita.objects.count()
    citas_realizadas = Cita.objects.filter(estado_cita__nombre__icontains='Realizada').count()
    citas_pendientes = Cita.objects.filter(estado_cita__nombre__icontains='Programada').count()
    total_empleados = Empleado.objects.count()
    ingresos = Pago.objects.aggregate(total=Sum('monto_total'))['total'] or 0
    servicios_top = (
        DetalleCita.objects.values('servicio__nombre')
        .annotate(total=Count('servicio'))
        .order_by('-total')[:5]
    )
    citas_por_estado = list(
        Cita.objects.values('estado_cita__nombre').annotate(total=Count('clave'))
    )
    return JsonResponse({
        'ok': True,
        'kpis': {
            'total_clientes': total_clientes,
            'clientes_activos': clientes_activos,
            'total_mascotas': total_mascotas,
            'total_citas': total_citas,
            'citas_realizadas': citas_realizadas,
            'citas_pendientes': citas_pendientes,
            'total_empleados': total_empleados,
            'ingresos_totales': str(ingresos),
        },
        'servicios_top': list(servicios_top),
        'citas_por_estado': citas_por_estado,
    })


# ── EMPLEADOS CRUD (Gerencia) ─────────────────────────────────────────────────

@csrf_exempt
def api_ger_empleados(request):
    if request.method == 'GET':
        q = request.GET.get('q', '').strip()
        qs = Empleado.objects.select_related('puesto__area').all()
        if q:
            qs = qs.filter(
                Q(nombre__icontains=q) | Q(primerapel__icontains=q) | Q(usuario__icontains=q)
            )
        data = []
        for e in qs:
            tel = TelefonoEmpleado.objects.filter(empleado=e).first()
            data.append({
                'clave': e.clave,
                'nombre': e.nombre.strip(),
                'primerApel': e.primerapel.strip(),
                'segApel': (e.segapel or '').strip(),
                'usuario': e.usuario,
                'fechaContra': str(e.fechacontra),
                'puesto_id': e.puesto.clave,
                'puesto_nombre': e.puesto.nombre,
                'area_nombre': e.puesto.area.nombre,
                'telefono': tel.telefono if tel else '',
            })
        return JsonResponse({'ok': True, 'data': data})

    elif request.method == 'POST':
        try:
            body = json.loads(request.body)
            puesto = get_object_or_404(Puesto, clave=body['puesto_id'])
            empleado = Empleado.objects.create(
                nombre=body['nombre'],
                primerapel=body['primerApel'],
                segapel=body.get('segApel', ''),
                fechacontra=body['fechaContra'],
                usuario=body['usuario'],
                claveacceso=body['claveAcceso'],
                puesto=puesto,
            )
            tel = body.get('telefono', '').strip()
            if tel:
                TelefonoEmpleado.objects.create(telefono=tel, empleado=empleado)
            return JsonResponse({'ok': True, 'clave': empleado.clave})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    return JsonResponse({'ok': False})


@csrf_exempt
def api_ger_empleado_detalle(request, pk):
    empleado = get_object_or_404(Empleado, clave=pk)
    if request.method == 'GET':
        tel = TelefonoEmpleado.objects.filter(empleado=empleado).first()
        return JsonResponse({'ok': True, 'data': {
            'clave': empleado.clave,
            'nombre': empleado.nombre.strip(),
            'primerApel': empleado.primerapel.strip(),
            'segApel': (empleado.segapel or '').strip(),
            'usuario': empleado.usuario,
            'fechaContra': str(empleado.fechacontra),
            'puesto_id': empleado.puesto.clave,
            'puesto_nombre': empleado.puesto.nombre,
            'telefono': tel.telefono if tel else '',
        }})
    elif request.method == 'PUT':
        try:
            body = json.loads(request.body)
            empleado.nombre = body['nombre']
            empleado.primerapel = body['primerApel']
            empleado.segapel = body.get('segApel', '')
            empleado.fechacontra = body['fechaContra']
            empleado.usuario = body['usuario']
            if body.get('claveAcceso'):
                empleado.claveacceso = body['claveAcceso']
            empleado.puesto = get_object_or_404(Puesto, clave=body['puesto_id'])
            empleado.save()
            tel_val = body.get('telefono', '').strip()
            if tel_val:
                tel_obj = TelefonoEmpleado.objects.filter(empleado=empleado).first()
                if tel_obj:
                    tel_obj.telefono = tel_val; tel_obj.save()
                else:
                    TelefonoEmpleado.objects.create(telefono=tel_val, empleado=empleado)
            return JsonResponse({'ok': True})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    elif request.method == 'DELETE':
        try:
            empleado.delete()
            return JsonResponse({'ok': True})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    return JsonResponse({'ok': False})


# ── CATÁLOGOS GERENCIA ────────────────────────────────────────────────────────

def api_ger_catalogos(request):
    puestos = list(
        Puesto.objects.select_related('area').values(
            'clave', 'nombre', 'descripcion', 'area__clave', 'area__nombre'
        )
    )
    areas = list(Area.objects.values('clave', 'nombre', 'descripcion'))
    tipos_pago = list(TipoPago.objects.values('clave', 'nombre'))
    estados_cita = list(EstadoCita.objects.values('clave', 'nombre'))
    return JsonResponse({'ok': True, 'puestos': puestos, 'areas': areas,
                         'tipos_pago': tipos_pago, 'estados_cita': estados_cita})


# ── REPORTES GERENCIA ─────────────────────────────────────────────────────────

def api_ger_reporte_ingresos(request):
    pagos = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago').all().order_by('-fecha_pago')
    data = []
    for p in pagos:
        data.append({
            'clave': p.clave,
            'fecha': p.fecha_pago.strftime('%Y-%m-%d %H:%M'),
            'monto': str(p.monto_total),
            'tipo_pago': p.tipo_pago.nombre,
            'cliente': f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}",
            'mascota': p.cita.mascota.nombre,
            'cita_id': p.cita.clave,
        })
    total = Pago.objects.aggregate(t=Sum('monto_total'))['t'] or 0
    return JsonResponse({'ok': True, 'data': data, 'total': str(total)})


def api_ger_reporte_citas(request):
    qs = Cita.objects.select_related('mascota__cliente', 'estado_cita').all().order_by('-fecha', '-hora')
    data = []
    for c in qs:
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
        servicios = ', '.join(d.servicio.nombre for d in detalles)
        empleado_nombre = detalles.first().empleado.nombre if detalles.exists() else '—'
        data.append({
            'clave': c.clave,
            'fecha': str(c.fecha),
            'hora': str(c.hora)[:5],
            'estado': c.estado_cita.nombre,
            'mascota': c.mascota.nombre,
            'cliente': f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
            'servicios': servicios,
            'empleado': empleado_nombre,
        })
    return JsonResponse({'ok': True, 'data': data})


def api_ger_reporte_empleados(request):
    empleados = Empleado.objects.select_related('puesto__area').all()
    data = []
    for e in empleados:
        citas_count = DetalleCita.objects.filter(empleado=e).count()
        data.append({
            'clave': e.clave,
            'nombre': f"{e.nombre.strip()} {e.primerapel.strip()}",
            'puesto': e.puesto.nombre,
            'area': e.puesto.area.nombre,
            'fechaContra': str(e.fechacontra),
            'citas_atendidas': citas_count,
        })
    return JsonResponse({'ok': True, 'data': data})


# ── API LOGIN MÓVIL (mejorado con rol) ────────────────────────────────────────

@csrf_exempt
def api_login(request):
    if request.method == 'POST':
        try:
            data = json.loads(request.body)
            username = data.get('username')
            password = data.get('password')
            empleado = Empleado.objects.select_related('puesto__area').get(
                usuario=username, claveacceso=password
            )
            area_nombre = empleado.puesto.area.nombre.lower()
            if 'gerente' in area_nombre:
                rol = 'gerente'
            elif 'recepcion' in area_nombre:
                rol = 'recepcionista'
            else:
                rol = 'estilista'
            return JsonResponse({
                'ok': True,
                'rol': rol,
                'area': empleado.puesto.area.nombre,
                'puesto': empleado.puesto.nombre,
                'nombre': f"{empleado.nombre.strip()} {empleado.primerapel.strip()}",
                'empleado_id': empleado.clave,
            }, status=200)
        except Empleado.DoesNotExist:
            return JsonResponse({'ok': False, 'error': 'Usuario o contraseña incorrectos'}, status=401)
    return JsonResponse({'ok': False, 'error': 'Método no permitido'}, status=400)
