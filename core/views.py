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

def _es_gerente(empleado):
    return 'gerente' in empleado.puesto.area.nombre.lower()


def login_view(request):
    if request.method == "POST":
        username = request.POST.get("username", "").strip()
        password = request.POST.get("password", "").strip()
        todos = Empleado.objects.select_related('puesto__area').all()
        encontrado = None
        for emp in todos:
            if emp.usuario.strip().lower() == username.lower():
                if emp.claveacceso.strip() == password:
                    encontrado = emp
                    break
        if encontrado:
            request.session['empleado_id'] = encontrado.clave
            request.session['empleado_nombre'] = f"{encontrado.nombre.strip()} {encontrado.primerapel.strip()}"
            request.session['empleado_area_nombre'] = encontrado.puesto.area.nombre
            request.session['empleado_area'] = encontrado.puesto.area.clave
            request.session['empleado_puesto'] = encontrado.puesto.nombre
            if 'gerente' in encontrado.puesto.area.nombre.lower():
                return redirect('gerencia')
            else:
                return redirect('administrativo')
        else:
            messages.error(request, "Usuario o contraseña incorrectos")
    return render(request, "core/index.html")


def logout_view(request):
    request.session.flush()
    return redirect('login')


def _require_session(request):
    return 'empleado_id' in request.session


def _require_gerente(request):
    area_nombre = request.session.get('empleado_area_nombre', '')
    return 'gerente' in area_nombre.lower()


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
# FIX #2: Soporte completo para multiples telefonos por cliente

@csrf_exempt
def api_clientes(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        qs = Cliente.objects.select_related('estado').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q)|Q(primerapel__icontains=q)|Q(correo__icontains=q))
        data = []
        for c in qs:
            telefonos = list(TelefonoCliente.objects.filter(cliente=c).values('clave', 'telefono'))
            mascotas_count = Mascota.objects.filter(cliente=c).count()
            data.append({
                "clave": c.clave,
                "nombre": c.nombre,
                "primerApel": c.primerapel,
                "segApel": c.segapel or '',
                "correo": c.correo or '',
                "telefono": telefonos[0]['telefono'] if telefonos else '',
                "telefonos": telefonos,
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
            telefonos = body.get("telefonos", [])
            tel_simple = body.get("telefono", "").strip()
            if not telefonos and tel_simple:
                telefonos = [{"telefono": tel_simple}]
            for tel in telefonos:
                tel_val = tel.strip() if isinstance(tel, str) else tel.get("telefono", "").strip()
                if tel_val:
                    TelefonoCliente.objects.create(telefono=tel_val, cliente=cliente)
            return JsonResponse({"ok": True, "clave": cliente.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False, "error": "Metodo no permitido"})


@csrf_exempt
def api_cliente_detalle(request, pk):
    cliente = get_object_or_404(Cliente, clave=pk)
    if request.method == "GET":
        telefonos = list(TelefonoCliente.objects.filter(cliente=cliente).values('clave', 'telefono'))
        mascotas = Mascota.objects.filter(cliente=cliente).select_related('raza')
        return JsonResponse({"ok": True, "data": {
            "clave": cliente.clave,
            "nombre": cliente.nombre,
            "primerApel": cliente.primerapel,
            "segApel": cliente.segapel or '',
            "correo": cliente.correo or '',
            "telefono": telefonos[0]['telefono'] if telefonos else '',
            "telefonos": telefonos,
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
            telefonos_nuevos = body.get("telefonos", [])
            tel_simple = body.get("telefono", "").strip()
            if not telefonos_nuevos and tel_simple:
                telefonos_nuevos = [{"telefono": tel_simple}]
            TelefonoCliente.objects.filter(cliente=cliente).delete()
            for tel in telefonos_nuevos:
                tel_val = tel.strip() if isinstance(tel, str) else tel.get("telefono", "").strip()
                if tel_val:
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
        q = request.GET.get('q', '').strip()
        qs = Mascota.objects.select_related('cliente', 'raza__tamano', 'estado_mascota').all()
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
                "tamano_id": m.raza.tamano.clave,
                "tamano_nombre": m.raza.tamano.nombre,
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
# FIX #3: Citas con detalle_cita (servicios + empleado), validacion de disponibilidad,
#          calculo automatico de precio segun tamano del canino.

def _calcular_precio(precio_base, tamano_clave):
    precio = float(precio_base)
    if tamano_clave == 2:
        return round(precio * 2, 2)
    elif tamano_clave == 3:
        return round(precio * 3, 2)
    return round(precio, 2)


@csrf_exempt
def api_citas(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        qs = Cita.objects.select_related('mascota__cliente', 'mascota__raza__tamano', 'estado_cita').all().order_by('-fecha', '-hora')
        if q:
            qs = qs.filter(Q(mascota__nombre__icontains=q)|Q(mascota__cliente__nombre__icontains=q))
        data = []
        for c in qs:
            detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
            servicios_list = [
                {
                    "servicio_id": d.servicio.clave,
                    "servicio_nombre": d.servicio.nombre,
                    "empleado_id": d.empleado.clave,
                    "empleado_nombre": f"{d.empleado.nombre.strip()} {d.empleado.primerapel.strip()}",
                    "precio_aplicado": str(d.precioaplicado),
                }
                for d in detalles
            ]
            total_cita = sum(float(d.precioaplicado) for d in detalles)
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
                "tamano_id": c.mascota.raza.tamano.clave,
                "tamano_nombre": c.mascota.raza.tamano.nombre,
                "cliente_nombre": f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
                "servicios": servicios_list,
                "total": str(round(total_cita, 2)),
            })
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            fecha = body["fecha"]
            hora = body["hora"]
            mascota = get_object_or_404(Mascota, clave=body["mascota_id"])
            tamano_clave = mascota.raza.tamano.clave

            from datetime import datetime, timedelta
            hora_dt = datetime.strptime(hora, "%H:%M")
            hora_min = (hora_dt - timedelta(minutes=30)).strftime("%H:%M:%S")
            hora_max = (hora_dt + timedelta(minutes=30)).strftime("%H:%M:%S")

            conflicto = Cita.objects.filter(
                fecha=fecha, hora__gte=hora_min, hora__lte=hora_max,
            ).exclude(estado_cita__nombre__in=['Cancelada', 'No asistio'])
            if conflicto.exists():
                return JsonResponse({"ok": False, "error": "Ya existe una cita en esa fecha y hora (o muy cerca). Elige otro horario."})

            servicios_data = body.get("servicios", [])
            for s in servicios_data:
                emp_id = s["empleado_id"]
                emp_ocupado = DetalleCita.objects.filter(
                    empleado_id=emp_id, cita__fecha=fecha,
                    cita__hora__gte=hora_min, cita__hora__lte=hora_max,
                ).exclude(cita__estado_cita__nombre__in=['Cancelada', 'No asistio'])
                if emp_ocupado.exists():
                    emp_obj = Empleado.objects.get(clave=emp_id)
                    return JsonResponse({"ok": False, "error": f"El estilista {emp_obj.nombre.strip()} {emp_obj.primerapel.strip()} ya tiene una cita en ese horario."})

            cita = Cita.objects.create(
                fecha=fecha, hora=hora,
                observaciones=body.get("observaciones", ""),
                condicion_pelo=body.get("condicion_pelo", ""),
                condicion_piel=body.get("condicion_piel", ""),
                mascota=mascota,
                estado_cita=get_object_or_404(EstadoCita, clave=body["estado_id"]),
            )
            total = 0
            for s in servicios_data:
                servicio = get_object_or_404(Servicio, clave=s["servicio_id"])
                empleado = get_object_or_404(Empleado, clave=s["empleado_id"])
                precio = _calcular_precio(servicio.precio, tamano_clave)
                DetalleCita.objects.create(servicio=servicio, cita=cita, empleado=empleado, precioaplicado=precio)
                total += precio
            return JsonResponse({"ok": True, "clave": cita.clave, "total": total})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False})


@csrf_exempt
def api_cita_detalle(request, pk):
    cita = get_object_or_404(Cita, clave=pk)
    if request.method == "PUT":
        try:
            body = json.loads(request.body)
            fecha = body["fecha"]
            hora = body["hora"]
            mascota = get_object_or_404(Mascota, clave=body["mascota_id"])
            tamano_clave = mascota.raza.tamano.clave

            from datetime import datetime, timedelta
            hora_dt = datetime.strptime(hora, "%H:%M")
            hora_min = (hora_dt - timedelta(minutes=30)).strftime("%H:%M:%S")
            hora_max = (hora_dt + timedelta(minutes=30)).strftime("%H:%M:%S")

            conflicto = Cita.objects.filter(
                fecha=fecha, hora__gte=hora_min, hora__lte=hora_max,
            ).exclude(estado_cita__nombre__in=['Cancelada', 'No asistio']).exclude(clave=pk)
            if conflicto.exists():
                return JsonResponse({"ok": False, "error": "Ya existe una cita en esa fecha y hora. Elige otro horario."})

            servicios_data = body.get("servicios", [])
            for s in servicios_data:
                emp_id = s["empleado_id"]
                emp_ocupado = DetalleCita.objects.filter(
                    empleado_id=emp_id, cita__fecha=fecha,
                    cita__hora__gte=hora_min, cita__hora__lte=hora_max,
                ).exclude(cita__estado_cita__nombre__in=['Cancelada', 'No asistio']).exclude(cita__clave=pk)
                if emp_ocupado.exists():
                    emp_obj = Empleado.objects.get(clave=emp_id)
                    return JsonResponse({"ok": False, "error": f"El estilista {emp_obj.nombre.strip()} ya tiene una cita en ese horario."})

            cita.fecha = fecha
            cita.hora = hora
            cita.observaciones = body.get("observaciones", "")
            cita.condicion_pelo = body.get("condicion_pelo", "")
            cita.condicion_piel = body.get("condicion_piel", "")
            cita.mascota = mascota
            cita.estado_cita = get_object_or_404(EstadoCita, clave=body["estado_id"])
            cita.save()

            DetalleCita.objects.filter(cita=cita).delete()
            for s in servicios_data:
                servicio = get_object_or_404(Servicio, clave=s["servicio_id"])
                empleado = get_object_or_404(Empleado, clave=s["empleado_id"])
                precio = _calcular_precio(servicio.precio, tamano_clave)
                DetalleCita.objects.create(servicio=servicio, cita=cita, empleado=empleado, precioaplicado=precio)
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


# ── API DISPONIBILIDAD ────────────────────────────────────────────────────────

def api_disponibilidad(request):
    fecha = request.GET.get('fecha', '')
    if not fecha:
        return JsonResponse({"ok": False, "error": "Parametro fecha requerido"})
    citas_dia = Cita.objects.filter(fecha=fecha).exclude(
        estado_cita__nombre__in=['Cancelada', 'No asistio']
    ).select_related('mascota__cliente', 'estado_cita')
    horarios_ocupados = []
    empleados_ocupados = {}
    for c in citas_dia:
        detalles = DetalleCita.objects.filter(cita=c).select_related('empleado', 'servicio')
        empleados_cita = [f"{d.empleado.nombre.strip()} {d.empleado.primerapel.strip()}" for d in detalles]
        horarios_ocupados.append({
            "cita_id": c.clave,
            "hora": str(c.hora)[:5],
            "mascota": c.mascota.nombre,
            "cliente": f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
            "estado": c.estado_cita.nombre,
            "empleados": empleados_cita,
        })
        for d in detalles:
            eid = d.empleado.clave
            if eid not in empleados_ocupados:
                empleados_ocupados[eid] = {
                    "empleado_id": eid,
                    "nombre": f"{d.empleado.nombre.strip()} {d.empleado.primerapel.strip()}",
                    "horas_ocupadas": []
                }
            empleados_ocupados[eid]["horas_ocupadas"].append(str(c.hora)[:5])
    return JsonResponse({
        "ok": True,
        "fecha": fecha,
        "horarios_ocupados": horarios_ocupados,
        "empleados_ocupados": list(empleados_ocupados.values()),
    })


# ── API PAGO MONTO DESDE CITA ─────────────────────────────────────────────────

def api_pago_monto_cita(request, cita_id):
    cita = get_object_or_404(Cita, clave=cita_id)
    detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
    if not detalles.exists():
        return JsonResponse({"ok": False, "error": "Esta cita no tiene servicios registrados", "monto": "0.00", "servicios": []})
    servicios = [
        {
            "nombre": d.servicio.nombre,
            "precio_base": str(d.servicio.precio),
            "precio_aplicado": str(d.precioaplicado),
            "empleado": f"{d.empleado.nombre.strip()} {d.empleado.primerapel.strip()}",
        }
        for d in detalles
    ]
    total = sum(float(d.precioaplicado) for d in detalles)
    return JsonResponse({
        "ok": True,
        "monto": str(round(total, 2)),
        "tamano": cita.mascota.raza.tamano.nombre,
        "servicios": servicios,
    })


# ── API PAGOS ─────────────────────────────────────────────────────────────────
# FIX #1: Monto calculado automaticamente de detalle_cita

@csrf_exempt
def api_pagos(request):
    if request.method == "GET":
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
            monto = body.get("monto_total")
            if not monto:
                detalles = DetalleCita.objects.filter(cita=cita)
                monto = sum(float(d.precioaplicado) for d in detalles)
                if monto == 0:
                    return JsonResponse({"ok": False, "error": "La cita no tiene servicios registrados."})
            pago = Pago.objects.create(
                fecha_pago=timezone.now(),
                monto_total=monto,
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


# ── API ESTILISTAS ────────────────────────────────────────────────────────────

def api_estilistas(request):
    estilistas = Empleado.objects.select_related('puesto__area').filter(puesto__area__nombre__icontains='estilista')
    data = [{"clave": e.clave, "nombre": f"{e.nombre.strip()} {e.primerapel.strip()}", "puesto": e.puesto.nombre} for e in estilistas]
    return JsonResponse({"ok": True, "data": data})


# ── API CATALOGOS ─────────────────────────────────────────────────────────────

def api_catalogos(request):
    razas = [{"clave": r.clave, "nombre": r.nombre, "tamano": r.tamano.nombre, "tamano_id": r.tamano.clave} for r in Raza.objects.select_related('tamano').all()]
    clientes_activos = [{"clave": c.clave, "nombre": f"{c.nombre} {c.primerapel} {c.segapel or ''}".strip()} for c in Cliente.objects.filter(estado__nombre__icontains='Activo')]
    mascotas_activas = [
        {"clave": m.clave, "nombre": m.nombre, "cliente": f"{m.cliente.nombre} {m.cliente.primerapel}", "tamano_id": m.raza.tamano.clave, "tamano_nombre": m.raza.tamano.nombre}
        for m in Mascota.objects.select_related('cliente', 'raza__tamano').filter(estado_mascota__nombre__icontains='Activo')
    ]
    estados_cliente = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCliente.objects.all()]
    estados_mascota = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoMascota.objects.all()]
    estados_cita = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCita.objects.all()]
    tipos_pago = [{"clave": t.clave, "nombre": t.nombre} for t in TipoPago.objects.all()]
    pagadas = set(Pago.objects.values_list('cita_id', flat=True))
    citas_sin_pago = [
        {"clave": c.clave, "label": f"#{c.clave} - {c.mascota.nombre} ({c.mascota.cliente.nombre}) - {c.fecha}", "mascota_nombre": c.mascota.nombre, "tamano_nombre": c.mascota.raza.tamano.nombre}
        for c in Cita.objects.select_related('mascota__cliente', 'mascota__raza__tamano').all()
        if c.clave not in pagadas
    ]
    estilistas = [
        {"clave": e.clave, "nombre": f"{e.nombre.strip()} {e.primerapel.strip()}", "puesto": e.puesto.nombre}
        for e in Empleado.objects.select_related('puesto__area').filter(puesto__area__nombre__icontains='estilista')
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
        "estilistas": estilistas,
    })


# ── API GERENCIA DASHBOARD ────────────────────────────────────────────────────

def api_gerencia_dashboard(request):
    total_clientes = Cliente.objects.count()
    clientes_activos = Cliente.objects.filter(estado__nombre__icontains='Activo').count()
    total_mascotas = Mascota.objects.count()
    total_citas = Cita.objects.count()
    citas_realizadas = Cita.objects.filter(estado_cita__nombre__icontains='Realizada').count()
    citas_pendientes = Cita.objects.filter(estado_cita__nombre__icontains='Programada').count()
    total_empleados = Empleado.objects.count()
    ingresos = Pago.objects.aggregate(total=Sum('monto_total'))['total'] or 0
    servicios_top = DetalleCita.objects.values('servicio__nombre').annotate(total=Count('servicio')).order_by('-total')[:5]
    citas_por_estado = list(Cita.objects.values('estado_cita__nombre').annotate(total=Count('clave')))
    return JsonResponse({
        'ok': True,
        'kpis': {
            'total_clientes': total_clientes, 'clientes_activos': clientes_activos,
            'total_mascotas': total_mascotas, 'total_citas': total_citas,
            'citas_realizadas': citas_realizadas, 'citas_pendientes': citas_pendientes,
            'total_empleados': total_empleados, 'ingresos_totales': str(ingresos),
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
            qs = qs.filter(Q(nombre__icontains=q)|Q(primerapel__icontains=q)|Q(usuario__icontains=q))
        data = []
        for e in qs:
            tel = TelefonoEmpleado.objects.filter(empleado=e).first()
            data.append({
                'clave': e.clave, 'nombre': e.nombre.strip(), 'primerApel': e.primerapel.strip(),
                'segApel': (e.segapel or '').strip(), 'usuario': e.usuario,
                'fechaContra': str(e.fechacontra), 'puesto_id': e.puesto.clave,
                'puesto_nombre': e.puesto.nombre, 'area_nombre': e.puesto.area.nombre,
                'telefono': tel.telefono if tel else '',
            })
        return JsonResponse({'ok': True, 'data': data})
    elif request.method == 'POST':
        try:
            body = json.loads(request.body)
            puesto = get_object_or_404(Puesto, clave=body['puesto_id'])
            empleado = Empleado.objects.create(
                nombre=body['nombre'], primerapel=body['primerApel'],
                segapel=body.get('segApel', ''), fechacontra=body['fechaContra'],
                usuario=body['usuario'], claveacceso=body['claveAcceso'], puesto=puesto,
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
            'clave': empleado.clave, 'nombre': empleado.nombre.strip(),
            'primerApel': empleado.primerapel.strip(), 'segApel': (empleado.segapel or '').strip(),
            'usuario': empleado.usuario, 'fechaContra': str(empleado.fechacontra),
            'puesto_id': empleado.puesto.clave, 'puesto_nombre': empleado.puesto.nombre,
            'telefono': tel.telefono if tel else '',
        }})
    elif request.method == 'PUT':
        try:
            body = json.loads(request.body)
            empleado.nombre = body['nombre']; empleado.primerapel = body['primerApel']
            empleado.segapel = body.get('segApel', ''); empleado.fechacontra = body['fechaContra']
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


# ── CATALOGOS GERENCIA ────────────────────────────────────────────────────────

def api_ger_catalogos(request):
    puestos = list(Puesto.objects.select_related('area').values('clave','nombre','descripcion','area__clave','area__nombre'))
    areas = list(Area.objects.values('clave','nombre','descripcion'))
    tipos_pago = list(TipoPago.objects.values('clave','nombre'))
    estados_cita = list(EstadoCita.objects.values('clave','nombre'))
    return JsonResponse({'ok': True, 'puestos': puestos, 'areas': areas, 'tipos_pago': tipos_pago, 'estados_cita': estados_cita})


# ── REPORTES GERENCIA ─────────────────────────────────────────────────────────

def api_ger_reporte_ingresos(request):
    pagos = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago').all().order_by('-fecha_pago')
    data = [{'clave': p.clave, 'fecha': p.fecha_pago.strftime('%Y-%m-%d %H:%M'), 'monto': str(p.monto_total), 'tipo_pago': p.tipo_pago.nombre, 'cliente': f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}", 'mascota': p.cita.mascota.nombre, 'cita_id': p.cita.clave} for p in pagos]
    total = Pago.objects.aggregate(t=Sum('monto_total'))['t'] or 0
    return JsonResponse({'ok': True, 'data': data, 'total': str(total)})


def api_ger_reporte_citas(request):
    qs = Cita.objects.select_related('mascota__cliente', 'estado_cita').all().order_by('-fecha', '-hora')
    data = []
    for c in qs:
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
        servicios = ', '.join(d.servicio.nombre for d in detalles)
        empleado_nombre = detalles.first().empleado.nombre if detalles.exists() else '—'
        total = sum(float(d.precioaplicado) for d in detalles)
        data.append({'clave': c.clave, 'fecha': str(c.fecha), 'hora': str(c.hora)[:5], 'estado': c.estado_cita.nombre, 'mascota': c.mascota.nombre, 'cliente': f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}", 'servicios': servicios, 'empleado': empleado_nombre, 'total': str(round(total, 2))})
    return JsonResponse({'ok': True, 'data': data})


def api_ger_reporte_empleados(request):
    empleados = Empleado.objects.select_related('puesto__area').all()
    data = [{'clave': e.clave, 'nombre': f"{e.nombre.strip()} {e.primerapel.strip()}", 'puesto': e.puesto.nombre, 'area': e.puesto.area.nombre, 'fechaContra': str(e.fechacontra), 'citas_atendidas': DetalleCita.objects.filter(empleado=e).count()} for e in empleados]
    return JsonResponse({'ok': True, 'data': data})


# ── API LOGIN MOVIL ───────────────────────────────────────────────────────────

@csrf_exempt
def api_login(request):
    if request.method == 'POST':
        try:
            data = json.loads(request.body)
            username = data.get('username', '').strip()
            password = data.get('password', '').strip()
            todos = Empleado.objects.select_related('puesto__area').all()
            encontrado = None
            for emp in todos:
                if emp.usuario.strip().lower() == username.lower():
                    if emp.claveacceso.strip() == password:
                        encontrado = emp; break
            if not encontrado:
                return JsonResponse({'ok': False, 'error': 'Usuario o contrasena incorrectos'}, status=401)
            area_nombre = encontrado.puesto.area.nombre.lower()
            rol = 'gerente' if 'gerente' in area_nombre else ('recepcionista' if 'recepcion' in area_nombre else 'estilista')
            return JsonResponse({'ok': True, 'rol': rol, 'area': encontrado.puesto.area.nombre, 'puesto': encontrado.puesto.nombre, 'nombre': f"{encontrado.nombre.strip()} {encontrado.primerapel.strip()}", 'empleado_id': encontrado.clave}, status=200)
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)}, status=400)
    return JsonResponse({'ok': False, 'error': 'Metodo no permitido'}, status=400)
