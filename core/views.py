"""
views.py — Proyecto Estética Canina UNIFICADO
=============================================
Login directo contra la tabla `empleado` en MySQL.
NO requiere crear superusuarios en Django.
El rol se detecta por el área del puesto del empleado.
"""

from django.shortcuts import render, redirect, get_object_or_404
from django.contrib import messages
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.db.models import Sum, Count, Q
from django.utils import timezone
import json
from datetime import datetime, timedelta

from .models import (
    Area, Puesto,
    Empleado, TelefonoEmpleado,
    Cliente, EstadoCliente, TelefonoCliente,
    Mascota, Raza, EstadoMascota, Tamano,
    Cita, EstadoCita, DetalleCita,
    Servicio, Pago, TipoPago,
)


# ═══════════════════════════════════════════════════════════════════════════════
# UTILIDADES INTERNAS
# ═══════════════════════════════════════════════════════════════════════════════

def _get_rol(empleado):
    """
    Detecta el rol leyendo el nombre del área del puesto.
    Ajusta las palabras clave según los nombres de área en tu BD.
    """
    area = empleado.puesto.area.nombre.lower()
    if 'gerente' in area or 'gerencia' in area:
        return 'gerencia'
    elif 'recepcion' in area or 'admin' in area or 'recepción' in area:
        return 'admin'
    else:
        return 'estilista'


def _calcular_precio(precio_base, tamano_clave):
    """Ajusta precio según tamaño del perro."""
    precio = float(precio_base)
    if tamano_clave == 2:
        return round(precio * 2, 2)
    elif tamano_clave == 3:
        return round(precio * 3, 2)
    return round(precio, 2)


def _require_login(request):
    """Verifica que el empleado haya iniciado sesión via sesión Django."""
    return 'empleado_id' in request.session


# ═══════════════════════════════════════════════════════════════════════════════
# AUTENTICACIÓN — LOGIN DIRECTO A LA BD (sin Django Auth / superusuarios)
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def login_view(request):
    """
    Login unificado para WEB y APP MÓVIL (Flutter).
    Valida directo contra la tabla empleado en MySQL.
    No necesita createsuperuser ni Django Auth.
    """
    if request.method == "POST":

        es_api = request.content_type == 'application/json'

        if es_api:
            try:
                body = json.loads(request.body)
            except Exception:
                return JsonResponse({"ok": False, "error": "JSON inválido"}, status=400)
            username_p = body.get("username", "").strip()
            password_p = body.get("password", "").strip()
        else:
            username_p = request.POST.get("username", "").strip()
            password_p = request.POST.get("password", "").strip()

        encontrado = None
        try:
            todos = Empleado.objects.select_related('puesto__area').all()
            for emp in todos:
                if emp.usuario.strip().lower() == username_p.lower():
                    if emp.claveacceso.strip() == password_p:
                        encontrado = emp
                        break
        except Exception as e:
            if es_api:
                return JsonResponse({"ok": False, "error": str(e)}, status=500)
            messages.error(request, "Error al conectar con la base de datos")
            return render(request, "core/index.html")

        if encontrado:
            rol = _get_rol(encontrado)
            nombre_display = f"{encontrado.nombre.strip()} {encontrado.primerapel.strip()}"

            # Limpiar sesión anterior antes de guardar la nueva
            # Evita que datos de un login previo (ej. admin) contaminen la sesión del nuevo usuario
            request.session.flush()

            request.session['empleado_id']     = encontrado.clave
            request.session['empleado_nombre'] = nombre_display
            request.session['empleado_area']   = encontrado.puesto.area.nombre
            request.session['empleado_puesto'] = encontrado.puesto.nombre
            request.session['empleado_rol']    = rol

            if es_api:
                return JsonResponse({
                    "ok": True,
                    "rol": rol,
                    "nombre": nombre_display,
                    "empleado_id": encontrado.clave,
                    "area": encontrado.puesto.area.nombre,
                    "puesto": encontrado.puesto.nombre,
                })

            if rol == 'gerencia':
                return redirect('gerencia')
            elif rol == 'admin':
                return redirect('administrativo')
            else:
                return redirect('estilista_dashboard')

        else:
            if es_api:
                return JsonResponse({"ok": False, "error": "Usuario o contraseña incorrectos"}, status=401)
            messages.error(request, "Usuario o contraseña incorrectos")

    return render(request, "core/index.html")


def logout_view(request):
    request.session.flush()
    return redirect('login')

# ═══════════════════════════════════════════════════════════════════════════════
# VISTAS WEB
# ═══════════════════════════════════════════════════════════════════════════════

def administrativo(request):
    """Vista del Administrador/Recepcionista."""
    if not _require_login(request):
        return redirect('login')
    nombre = request.session.get('empleado_nombre', request.user.username)
    iniciales = ''.join(p[0].upper() for p in nombre.split()[:2]) if nombre else 'A'
    return render(request, "core/administrativo.html", {
        'empleado': {'nombre': nombre, 'iniciales': iniciales}
    })


def gerencia(request):
    """Vista de Gerencia. Solo accesible para empleados con rol gerencia."""
    if not _require_login(request):
        return redirect('login')
    rol = request.session.get('empleado_rol', '')
    if rol != 'gerencia':
        return redirect('administrativo')
    nombre = request.session.get('empleado_nombre', '')
    puesto = request.session.get('empleado_puesto', 'Gerente')
    iniciales = ''.join(p[0].upper() for p in nombre.split()[:2]) if nombre else 'G'
    return render(request, "core/gerencia.html", {
        'gerente': {'nombre': nombre, 'iniciales': iniciales, 'puesto': puesto}
    })


def estilista_view(request):
    """Vista del Estilista: muestra las citas del dia asignadas a el."""
    if not _require_login(request):
        return redirect('login')

    nombre_display = request.session.get('empleado_nombre', request.user.username)
    empleado_id = request.session.get('empleado_id')
    empleado_obj = None

    if empleado_id:
        try:
            empleado_obj = Empleado.objects.get(clave=empleado_id)
        except Empleado.DoesNotExist:
            pass

    iniciales = ''.join(p[0].upper() for p in nombre_display.split()[:2]) if nombre_display else 'E'
    hoy = timezone.now().date()

    # Buscar citas de hoy donde el estilista aparece:
    # 1) como empleado directo en Cita.empleado
    # 2) como empleado en DetalleCita (citas creadas desde admin)
    ids_por_detalle = DetalleCita.objects.filter(
        empleado=empleado_obj,
        cita__fecha=hoy
    ).values_list('cita__clave', flat=True)

    citas_hoy = Cita.objects.filter(
        Q(fecha=hoy, empleado=empleado_obj) | Q(clave__in=ids_por_detalle)
    ).select_related('mascota__raza', 'mascota__cliente', 'estado_cita').distinct().order_by('hora')

    # Enriquecer citas con datos de servicio
    for cita in citas_hoy:
        detalle = DetalleCita.objects.filter(cita=cita).select_related('servicio').first()
        cita.servicio_nombre = detalle.servicio.nombre if detalle else "Sin servicio"
        cita.nombre_estado = cita.estado_cita.nombre if cita.estado_cita else "Pendiente"
        cita.raza_nombre = cita.mascota.raza.nombre if cita.mascota.raza else "N/A"

    context = {
        'empleado': {'nombre': nombre_display, 'iniciales': iniciales},
        'hoy': hoy,
        'citas': citas_hoy,
        'stats': {
            'pendientes': citas_hoy.filter(estado_cita__nombre__icontains='Pendiente').count(),
            'en_proceso': citas_hoy.filter(estado_cita__nombre__icontains='proceso').count(),
            'terminadas': citas_hoy.filter(estado_cita__nombre__icontains='Complet').count(),
        }
    }
    return render(request, "core/estilista_dashboard.html", context)


# ═══════════════════════════════════════════════════════════════════════════════
# API MÓVIL (Flutter) — LOGIN
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_login(request):
    """Alias del login para la ruta /api/login/ que usa Flutter."""
    return login_view(request)

@csrf_exempt
def api_login_cliente(request):
    """
    Login exclusivo para clientes usando solo su número de teléfono.
    Busca en la tabla TelefonoCliente y devuelve los datos del Cliente.
    """
    if request.method == "POST":
        try:
            body = json.loads(request.body)
            telefono_p = body.get("telefono", "").strip()

            if not telefono_p:
                return JsonResponse({"ok": False, "error": "Por favor ingresa un número de teléfono."}, status=400)

            # Buscamos si existe ese teléfono en la base de datos
            # Usamos select_related para traer los datos del cliente de un solo golpe
            tel_obj = TelefonoCliente.objects.select_related('cliente__estado').filter(telefono=telefono_p).first()

            if tel_obj:
                cliente = tel_obj.cliente
                
                # Opcional: Verificar que el cliente no esté dado de baja
                if 'inactivo' in cliente.estado.nombre.lower():
                    return JsonResponse({"ok": False, "error": "Esta cuenta está inactiva. Contacta a recepción."}, status=401)

                # Si todo está bien, le damos la bienvenida
                return JsonResponse({
                    "ok": True,
                    "rol": "cliente",
                    "cliente_id": cliente.clave,
                    "nombre": f"{cliente.nombre} {cliente.primerapel}".strip(),
                })
            else:
                return JsonResponse({"ok": False, "error": "Teléfono no registrado. Verifica tu número."}, status=401)

        except Exception as e:
            return JsonResponse({"ok": False, "error": f"Error del servidor: {str(e)}"}, status=500)

    return JsonResponse({"ok": False, "error": "Método no permitido"}, status=405)


# ═══════════════════════════════════════════════════════════════════════════════
# API CLIENTES
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_clientes(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        qs = Cliente.objects.select_related('estado').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q) | Q(primerapel__icontains=q) | Q(correo__icontains=q))
        data = []
        for c in qs:
            telefonos = list(TelefonoCliente.objects.filter(cliente=c).values('clave', 'telefono'))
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
                "mascotas": Mascota.objects.filter(cliente=c).count(),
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
            # Soporte para múltiples teléfonos o uno solo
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

    return JsonResponse({"ok": False, "error": "Método no permitido"})


@csrf_exempt
def api_cliente_detalle(request, pk):
    cliente = get_object_or_404(Cliente, clave=pk)

    if request.method == "GET":
        telefonos = list(TelefonoCliente.objects.filter(cliente=cliente).values('clave', 'telefono'))
        mascotas = list(Mascota.objects.filter(cliente=cliente).select_related('raza').values(
            'clave', 'nombre', 'raza__nombre'
        ))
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
            "mascotas": mascotas,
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
            # Reemplazar teléfonos
            TelefonoCliente.objects.filter(cliente=cliente).delete()
            telefonos = body.get("telefonos", [])
            tel_simple = body.get("telefono", "").strip()
            if not telefonos and tel_simple:
                telefonos = [{"telefono": tel_simple}]
            for tel in telefonos:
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


# ═══════════════════════════════════════════════════════════════════════════════
# API MASCOTAS
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_mascotas(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        cliente_id = request.GET.get('cliente_id')
        qs = Mascota.objects.select_related('cliente', 'raza__tamano', 'estado_mascota').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q) | Q(cliente__nombre__icontains=q))
        if cliente_id:
            qs = qs.filter(cliente_id=cliente_id)
        data = [{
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
        } for m in qs]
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

    if request.method == "GET":
        return JsonResponse({"ok": True, "data": {
            "clave":          mascota.clave,
            "nombre":         mascota.nombre,
            "fechaNac":       str(mascota.fechanac) if mascota.fechanac else "",
            "peso":           str(mascota.peso) if mascota.peso else "",
            "observaciones":  mascota.observaciones or "",
            "estado":         mascota.estado_mascota.nombre,
            "estado_id":      mascota.estado_mascota.clave,
            "cliente_id":     mascota.cliente.clave,
            "cliente_nombre": f"{mascota.cliente.nombre} {mascota.cliente.primerapel}",
            "raza_id":        mascota.raza.clave,
            "raza_nombre":    mascota.raza.nombre,
            "tamano_id":      mascota.raza.tamano.clave,
            "tamano_nombre":  mascota.raza.tamano.nombre,
        }})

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


# ═══════════════════════════════════════════════════════════════════════════════
# API CITAS (Web + App Móvil)
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_citas(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        solo_app = request.GET.get('pendientes_app') == '1'  # Filtro especial para admin: ver citas de la app
        qs = Cita.objects.select_related(
            'mascota__cliente', 'mascota__raza__tamano', 'estado_cita', 'empleado'
        ).all().order_by('-fecha', '-hora')
        if q:
            qs = qs.filter(Q(mascota__nombre__icontains=q) | Q(mascota__cliente__nombre__icontains=q))
        if solo_app:
            qs = qs.filter(creada_desde_app=True, estado_cita__nombre__icontains='Pendiente')
        data = []
        for c in qs:
            detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
            servicios_list = [{
                "servicio_id": d.servicio.clave,
                "servicio_nombre": d.servicio.nombre,
                "empleado_id": d.empleado.clave,
                "empleado_nombre": f"{d.empleado.nombre} {d.empleado.primerapel}",
                "precio_aplicado": str(d.precioaplicado),
            } for d in detalles]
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
                "empleado_id": c.empleado.clave if c.empleado else None,
                "empleado_nombre": f"{c.empleado.nombre} {c.empleado.primerapel}" if c.empleado else '',
                "servicios": servicios_list,
                "total": str(round(total_cita, 2)),
                "creada_desde_app": c.creada_desde_app,
            })
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            fecha = body["fecha"]
            hora = body["hora"]
            mascota = get_object_or_404(Mascota, clave=body["mascota_id"])
            tamano_clave = mascota.raza.tamano.clave

            # Validar disponibilidad horaria (±30 min)
            hora_dt = datetime.strptime(hora, "%H:%M")
            hora_min = (hora_dt - timedelta(minutes=30)).strftime("%H:%M:%S")
            hora_max = (hora_dt + timedelta(minutes=30)).strftime("%H:%M:%S")

            conflicto = Cita.objects.filter(
                fecha=fecha, hora__gte=hora_min, hora__lte=hora_max,
            ).exclude(estado_cita__nombre__in=['Cancelada', 'No asistio'])
            if conflicto.exists():
                return JsonResponse({"ok": False, "error": "Ya existe una cita en ese horario (±30 min). Elige otro horario."})

            # Detectar si viene de Flutter
            desde_app = body.get("desde_app", False)

            # Si viene de Flutter, el estado inicial es "Pendiente" (requiere aprobación del admin)
            if desde_app:
                try:
                    estado_obj = EstadoCita.objects.get(nombre__icontains='Pendiente')
                except EstadoCita.DoesNotExist:
                    estado_obj = get_object_or_404(EstadoCita, clave=1)
            else:
                estado_obj = get_object_or_404(EstadoCita, clave=body["estado_id"])

            # Validar disponibilidad del estilista si se especifica
            servicios_data = body.get("servicios", [])
            for s in servicios_data:
                if "empleado_id" in s:
                    emp_id = s["empleado_id"]
                    emp_ocupado = DetalleCita.objects.filter(
                        empleado_id=emp_id, cita__fecha=fecha,
                        cita__hora__gte=hora_min, cita__hora__lte=hora_max,
                    ).exclude(cita__estado_cita__nombre__in=['Cancelada', 'No asistio'])
                    if emp_ocupado.exists():
                        emp_obj = Empleado.objects.get(clave=emp_id)
                        return JsonResponse({"ok": False, "error": f"El estilista {emp_obj.nombre} ya tiene cita en ese horario."})

            # Empleado principal (campo directo en Cita, para la vista del estilista)
            empleado_id = body.get("empleado_id")
            empleado_obj = get_object_or_404(Empleado, clave=empleado_id) if empleado_id else None

            cita = Cita.objects.create(
                fecha=fecha, hora=hora,
                observaciones=body.get("observaciones", ""),
                condicion_pelo=body.get("condicion_pelo", ""),
                condicion_piel=body.get("condicion_piel", ""),
                mascota=mascota,
                estado_cita=estado_obj,
                empleado=empleado_obj,
                creada_desde_app=desde_app,
            )

            total = 0
            for s in servicios_data:
                servicio = get_object_or_404(Servicio, clave=s["servicio_id"])
                empleado = get_object_or_404(Empleado, clave=s["empleado_id"]) if "empleado_id" in s else empleado_obj
                if empleado:
                    precio = _calcular_precio(servicio.precio, tamano_clave)
                    DetalleCita.objects.create(
                        servicio=servicio, cita=cita,
                        empleado=empleado, precioaplicado=precio
                    )
                    total += precio

            msg = "Cita creada. Pendiente de aprobación del administrador." if desde_app else "Cita creada."
            return JsonResponse({"ok": True, "clave": cita.clave, "total": total, "mensaje": msg})

        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})

    return JsonResponse({"ok": False})


@csrf_exempt
def api_cita_detalle(request, pk):
    cita = get_object_or_404(Cita, clave=pk)

    if request.method == "GET":
        detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
        return JsonResponse({"ok": True, "data": {
            "clave":          cita.clave,
            "fecha":          str(cita.fecha),
            "hora":           str(cita.hora)[:5],
            "estado":         cita.estado_cita.nombre,
            "estado_id":      cita.estado_cita.clave,
            "mascota_id":     cita.mascota.clave,
            "mascota_nombre": cita.mascota.nombre,
            "empleado_id":    cita.empleado.clave if cita.empleado else None,
            "observaciones":  cita.observaciones or '',
            "condicion_pelo": cita.condicion_pelo or '',
            "condicion_piel": cita.condicion_piel or '',
            "servicios": [{
                "servicio_id":     d.servicio.clave,
                "servicio_nombre": d.servicio.nombre,
                "empleado_id":     d.empleado.clave,
                "precio_aplicado": str(d.precioaplicado),
            } for d in detalles],
        }})

    if request.method == "PUT":
        try:
            body = json.loads(request.body)
            fecha = body["fecha"]
            hora = body["hora"]
            mascota = get_object_or_404(Mascota, clave=body["mascota_id"])
            tamano_clave = mascota.raza.tamano.clave

            hora_dt = datetime.strptime(hora, "%H:%M")
            hora_min = (hora_dt - timedelta(minutes=30)).strftime("%H:%M:%S")
            hora_max = (hora_dt + timedelta(minutes=30)).strftime("%H:%M:%S")

            conflicto = Cita.objects.filter(
                fecha=fecha, hora__gte=hora_min, hora__lte=hora_max,
            ).exclude(estado_cita__nombre__in=['Cancelada', 'No asistio']).exclude(clave=pk)
            if conflicto.exists():
                return JsonResponse({"ok": False, "error": "Ya existe una cita en ese horario."})

            servicios_data = body.get("servicios", [])
            for s in servicios_data:
                if "empleado_id" in s:
                    emp_id = s["empleado_id"]
                    emp_ocupado = DetalleCita.objects.filter(
                        empleado_id=emp_id, cita__fecha=fecha,
                        cita__hora__gte=hora_min, cita__hora__lte=hora_max,
                    ).exclude(cita__estado_cita__nombre__in=['Cancelada', 'No asistio']).exclude(cita__clave=pk)
                    if emp_ocupado.exists():
                        emp_obj = Empleado.objects.get(clave=emp_id)
                        return JsonResponse({"ok": False, "error": f"El estilista {emp_obj.nombre} ya tiene cita en ese horario."})

            cita.fecha = fecha
            cita.hora = hora
            cita.observaciones = body.get("observaciones", "")
            cita.condicion_pelo = body.get("condicion_pelo", "")
            cita.condicion_piel = body.get("condicion_piel", "")
            cita.mascota = mascota
            cita.estado_cita = get_object_or_404(EstadoCita, clave=body["estado_id"])
            empleado_id = body.get("empleado_id")
            if empleado_id:
                cita.empleado = get_object_or_404(Empleado, clave=empleado_id)
            cita.save()

            DetalleCita.objects.filter(cita=cita).delete()
            for s in servicios_data:
                servicio = get_object_or_404(Servicio, clave=s["servicio_id"])
                empleado = get_object_or_404(Empleado, clave=s["empleado_id"]) if "empleado_id" in s else cita.empleado
                if empleado:
                    precio = _calcular_precio(servicio.precio, tamano_clave)
                    DetalleCita.objects.create(
                        servicio=servicio, cita=cita, empleado=empleado, precioaplicado=precio
                    )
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


@csrf_exempt
def api_actualizar_estado_cita(request, pk):
    """
    Cambia el estado de una cita.
    Usado por:
     - Estilista (Flutter o web): actualiza 'En proceso' / 'Finalizado'
     - Admin (web): Acepta o Rechaza citas que llegaron de la app
    """
    if request.method == "POST":
        try:
            body = json.loads(request.body)
            nuevo_estado_id = body.get("estado_id")
            cita = get_object_or_404(Cita, clave=pk)
            estado = get_object_or_404(EstadoCita, clave=nuevo_estado_id)
            cita.estado_cita = estado
            cita.save()
            return JsonResponse({"ok": True, "estado": estado.nombre})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False, "error": "Método no permitido"})


def api_disponibilidad(request):
    """Retorna horarios ocupados en una fecha (para que Flutter no choque al agendar)."""
    fecha = request.GET.get('fecha', '')
    if not fecha:
        return JsonResponse({"ok": False, "error": "Parámetro fecha requerido"})
    citas_dia = Cita.objects.filter(fecha=fecha).exclude(
        estado_cita__nombre__in=['Cancelada', 'No asistio']
    ).select_related('mascota__cliente', 'estado_cita')
    horarios_ocupados = []
    empleados_ocupados = {}
    for c in citas_dia:
        detalles = DetalleCita.objects.filter(cita=c).select_related('empleado', 'servicio')
        empleados_cita = [f"{d.empleado.nombre} {d.empleado.primerapel}" for d in detalles]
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
                    "nombre": f"{d.empleado.nombre} {d.empleado.primerapel}",
                    "horas_ocupadas": []
                }
            empleados_ocupados[eid]["horas_ocupadas"].append(str(c.hora)[:5])
    return JsonResponse({
        "ok": True,
        "fecha": fecha,
        "horarios_ocupados": horarios_ocupados,
        "empleados_ocupados": list(empleados_ocupados.values()),
    })


# ═══════════════════════════════════════════════════════════════════════════════
# API PAGOS
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_pagos(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        qs = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago').all().order_by('-fecha_pago')
        if q:
            qs = qs.filter(Q(cita__mascota__cliente__nombre__icontains=q) | Q(cita__mascota__nombre__icontains=q))
        data = [{
            "clave": p.clave,
            "fecha_pago": p.fecha_pago.strftime('%Y-%m-%d %H:%M'),
            "monto_total": str(p.monto_total),
            "tipo_pago": p.tipo_pago.nombre,
            "tipo_pago_id": p.tipo_pago.clave,
            "cita_id": p.cita.clave,
            "mascota_nombre": p.cita.mascota.nombre,
            "cliente_nombre": f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}",
        } for p in qs]
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            cita = get_object_or_404(Cita, clave=body["cita_id"])
            if Pago.objects.filter(cita=cita).exists():
                return JsonResponse({"ok": False, "error": "Esta cita ya tiene un pago registrado"})
            # Calcular monto automáticamente si no se especifica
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


def api_pago_monto_cita(request, cita_id):
    """Calcula el monto de una cita a partir de sus detalle_cita."""
    cita = get_object_or_404(Cita, clave=cita_id)
    detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
    if not detalles.exists():
        return JsonResponse({"ok": False, "error": "Esta cita no tiene servicios registrados", "monto": "0.00", "servicios": []})
    servicios = [{
        "nombre": d.servicio.nombre,
        "precio_base": str(d.servicio.precio),
        "precio_aplicado": str(d.precioaplicado),
        "empleado": f"{d.empleado.nombre} {d.empleado.primerapel}",
    } for d in detalles]
    total = sum(float(d.precioaplicado) for d in detalles)
    return JsonResponse({
        "ok": True,
        "monto": str(round(total, 2)),
        "tamano": cita.mascota.raza.tamano.nombre,
        "servicios": servicios,
    })


# ═══════════════════════════════════════════════════════════════════════════════
# API SERVICIOS Y CATÁLOGOS
# ═══════════════════════════════════════════════════════════════════════════════

def api_servicios(request):
    data = [{
        "clave": s.clave, "nombre": s.nombre,
        "precio": str(s.precio), "descripcion": s.descripcion or ''
    } for s in Servicio.objects.all()]
    return JsonResponse({"ok": True, "data": data})


def api_estilistas(request):
    """Lista de empleados que son estilistas (filtrado por área)."""
    qs = Empleado.objects.select_related('puesto__area').filter(
        puesto__area__nombre__icontains='estilista'
    )
    data = [{
        "clave": e.clave,
        "nombre": f"{e.nombre} {e.primerapel}",
        "puesto": e.puesto.nombre
    } for e in qs]
    return JsonResponse({"ok": True, "data": data})


def api_catalogos(request):
    """
    Devuelve todos los catálogos necesarios para poblar formularios en web y Flutter.
    Incluye: razas, clientes activos, mascotas activas, estados, tipos de pago,
             citas sin pago, estilistas.
    """
    razas = [{
        "clave": r.clave, "nombre": r.nombre,
        "tamano": r.tamano.nombre, "tamano_id": r.tamano.clave
    } for r in Raza.objects.select_related('tamano').all()]

    clientes_activos = [{
        "clave": c.clave,
        "nombre": f"{c.nombre} {c.primerapel} {c.segapel or ''}".strip()
    } for c in Cliente.objects.filter(estado__nombre__icontains='Activo')]

    mascotas_activas = [{
        "clave": m.clave, "nombre": m.nombre,
        "cliente": f"{m.cliente.nombre} {m.cliente.primerapel}",
        "tamano_id": m.raza.tamano.clave, "tamano_nombre": m.raza.tamano.nombre
    } for m in Mascota.objects.select_related('cliente', 'raza__tamano').filter(
        estado_mascota__nombre__icontains='Activo'
    )]

    estados_cliente = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCliente.objects.all()]
    estados_mascota = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoMascota.objects.all()]
    estados_cita = [{"clave": e.clave, "nombre": e.nombre} for e in EstadoCita.objects.all()]
    tipos_pago = [{"clave": t.clave, "nombre": t.nombre} for t in TipoPago.objects.all()]

    pagadas = set(Pago.objects.values_list('cita_id', flat=True))
    citas_sin_pago = [{
        "clave": c.clave,
        "label": f"#{c.clave} - {c.mascota.nombre} ({c.mascota.cliente.nombre}) - {c.fecha}",
        "mascota_nombre": c.mascota.nombre,
        "tamano_nombre": c.mascota.raza.tamano.nombre
    } for c in Cita.objects.select_related('mascota__cliente', 'mascota__raza__tamano').all()
      if c.clave not in pagadas]

    estilistas = [{
        "clave": e.clave,
        "nombre": f"{e.nombre} {e.primerapel}",
        "puesto": e.puesto.nombre
    } for e in Empleado.objects.select_related('puesto__area').filter(
        puesto__area__nombre__icontains='estilista'
    )]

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


# ═══════════════════════════════════════════════════════════════════════════════
# API GERENCIA — DASHBOARD KPIs
# ═══════════════════════════════════════════════════════════════════════════════

def api_gerencia_dashboard(request):
    hoy = timezone.now().date()
    ingresos = Pago.objects.aggregate(total=Sum('monto_total'))['total'] or 0
    servicios_top = list(
        DetalleCita.objects.values('servicio__nombre')
        .annotate(total=Count('servicio')).order_by('-total')[:5]
    )
    citas_por_estado = list(
        Cita.objects.values('estado_cita__nombre').annotate(total=Count('clave'))
    )
    return JsonResponse({
        'ok': True,
        'kpis': {
            'total_clientes': Cliente.objects.count(),
            'clientes_activos': Cliente.objects.filter(estado__nombre__icontains='Activo').count(),
            'total_mascotas': Mascota.objects.count(),
            'total_citas': Cita.objects.count(),
            'citas_hoy': Cita.objects.filter(fecha=hoy).count(),
            'citas_realizadas': Cita.objects.filter(estado_cita__nombre__icontains='Realizada').count(),
            'citas_pendientes': Cita.objects.filter(estado_cita__nombre__icontains='Pendiente').count(),
            'citas_pendientes_app': Cita.objects.filter(creada_desde_app=True, estado_cita__nombre__icontains='Pendiente').count(),
            'total_empleados': Empleado.objects.count(),
            'ingresos_totales': str(ingresos),
        },
        'servicios_top': servicios_top,
        'citas_por_estado': citas_por_estado,
    })


# ═══════════════════════════════════════════════════════════════════════════════
# API GERENCIA — EMPLEADOS CRUD
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_ger_empleados(request):
    if request.method == 'GET':
        q = request.GET.get('q', '').strip()
        qs = Empleado.objects.select_related('puesto__area').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q) | Q(primerapel__icontains=q) | Q(usuario__icontains=q))
        data = []
        for e in qs:
            tel = TelefonoEmpleado.objects.filter(empleado=e).first()
            data.append({
                'clave': e.clave, 'nombre': e.nombre, 'primerApel': e.primerapel,
                'segApel': e.segapel or '', 'usuario': e.usuario,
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
            'clave': empleado.clave, 'nombre': empleado.nombre,
            'primerApel': empleado.primerapel, 'segApel': empleado.segapel or '',
            'usuario': empleado.usuario, 'fechaContra': str(empleado.fechacontra),
            'puesto_id': empleado.puesto.clave, 'puesto_nombre': empleado.puesto.nombre,
            'area_nombre': empleado.puesto.area.nombre,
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
                    tel_obj.telefono = tel_val
                    tel_obj.save()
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


# ═══════════════════════════════════════════════════════════════════════════════
# API GERENCIA — CATÁLOGOS Y REPORTES
# ═══════════════════════════════════════════════════════════════════════════════

def api_ger_catalogos(request):
    puestos = list(Puesto.objects.select_related('area').values(
        'clave', 'nombre', 'descripcion', 'area__clave', 'area__nombre'
    ))
    areas = list(Area.objects.values('clave', 'nombre', 'descripcion'))
    tipos_pago = list(TipoPago.objects.values('clave', 'nombre'))
    estados_cita = list(EstadoCita.objects.values('clave', 'nombre'))
    return JsonResponse({'ok': True, 'puestos': puestos, 'areas': areas,
                         'tipos_pago': tipos_pago, 'estados_cita': estados_cita})


def api_ger_reporte_ingresos(request):
    pagos = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago').all().order_by('-fecha_pago')
    data = [{
        'clave': p.clave,
        'fecha': p.fecha_pago.strftime('%Y-%m-%d %H:%M'),
        'monto': str(p.monto_total),
        'tipo_pago': p.tipo_pago.nombre,
        'cliente': f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}",
        'mascota': p.cita.mascota.nombre,
        'cita_id': p.cita.clave,
    } for p in pagos]
    total = Pago.objects.aggregate(t=Sum('monto_total'))['t'] or 0
    return JsonResponse({'ok': True, 'data': data, 'total': str(total)})


def api_ger_reporte_citas(request):
    qs = Cita.objects.select_related('mascota__cliente', 'estado_cita').all().order_by('-fecha', '-hora')
    data = []
    for c in qs:
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
        servicios = ', '.join(d.servicio.nombre for d in detalles)
        primer_emp = detalles.first()
        empleado_nombre = f"{primer_emp.empleado.nombre} {primer_emp.empleado.primerapel}" if primer_emp else '—'
        total = sum(float(d.precioaplicado) for d in detalles)
        data.append({
            'clave': c.clave, 'fecha': str(c.fecha), 'hora': str(c.hora)[:5],
            'estado': c.estado_cita.nombre, 'mascota': c.mascota.nombre,
            'cliente': f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
            'servicios': servicios, 'empleado': empleado_nombre,
            'total': str(round(total, 2)), 'desde_app': c.creada_desde_app,
        })
    return JsonResponse({'ok': True, 'data': data})


def api_ger_reporte_empleados(request):
    empleados = Empleado.objects.select_related('puesto__area').all()
    data = [{
        'clave': e.clave,
        'nombre': f"{e.nombre} {e.primerapel}",
        'puesto': e.puesto.nombre,
        'area': e.puesto.area.nombre,
        'fechaContra': str(e.fechacontra),
        'citas_atendidas': DetalleCita.objects.filter(empleado=e).count(),
    } for e in empleados]
    return JsonResponse({'ok': True, 'data': data})


# ═══════════════════════════════════════════════════════════════════════════════
# API ESTILISTA — Móvil + Web
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_estilista_jornada(request):
    """
    Móvil: marcar inicio / fin de jornada laboral.
    POST { accion: 'inicio'|'fin', empleado_id: int, hora: ISO string }
    """
    if request.method == 'POST':
        try:
            body = json.loads(request.body)
            accion      = body.get('accion')       # 'inicio' o 'fin'
            empleado_id = body.get('empleado_id')
            hora        = body.get('hora')
            # Validar empleado
            empleado = get_object_or_404(Empleado, clave=empleado_id)
            return JsonResponse({
                "ok": True,
                "accion": accion,
                "empleado": f"{empleado.nombre} {empleado.primerapel}",
                "hora": hora,
                "mensaje": f"Jornada {accion} registrada correctamente."
            })
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False, "error": "Método no permitido"})


@csrf_exempt
def api_estilista_citas(request):
    """
    Móvil: citas del estilista filtrables por fecha.
    GET ?empleado_id=X&fecha=YYYY-MM-DD
    """
    empleado_id = request.GET.get('empleado_id')
    fecha       = request.GET.get('fecha', str(timezone.now().date()))

    if not empleado_id:
        return JsonResponse({"ok": False, "error": "Parámetro empleado_id requerido"})

    qs = Cita.objects.filter(
        empleado_id=empleado_id, fecha=fecha
    ).select_related(
        'mascota__raza__tamano', 'mascota__cliente', 'estado_cita'
    ).order_by('hora')

    data = []
    for c in qs:
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio')
        data.append({
            "clave":          c.clave,
            "fecha":          str(c.fecha),
            "hora":           str(c.hora)[:5],
            "estado":         c.estado_cita.nombre,
            "estado_id":      c.estado_cita.clave,
            "mascota_id":     c.mascota.clave,
            "mascota_nombre": c.mascota.nombre,
            "raza":           c.mascota.raza.nombre,
            "tamano":         c.mascota.raza.tamano.nombre,
            "cliente_nombre": f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
            "observaciones":  c.observaciones or '',
            "condicion_pelo": c.condicion_pelo or '',
            "condicion_piel": c.condicion_piel or '',
            "creada_desde_app": c.creada_desde_app,
            "servicios": [{
                "servicio_id":   d.servicio.clave,
                "nombre":        d.servicio.nombre,
                "precio":        str(d.precioaplicado),
            } for d in detalles],
        })
    return JsonResponse({"ok": True, "data": data, "total": len(data)})


@csrf_exempt
def api_cita_get(request, pk):
    """
    GET detalle completo de una cita individual.
    Usado por web (modal observaciones) y móvil.
    """
    if request.method != 'GET':
        return JsonResponse({"ok": False, "error": "Solo GET"})
    cita = get_object_or_404(Cita, clave=pk)
    detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
    data = {
        "clave":          cita.clave,
        "fecha":          str(cita.fecha),
        "hora":           str(cita.hora)[:5],
        "estado":         cita.estado_cita.nombre,
        "estado_id":      cita.estado_cita.clave,
        "mascota_id":     cita.mascota.clave,
        "mascota_nombre": cita.mascota.nombre,
        "empleado_id":    cita.empleado.clave if cita.empleado else None,
        "observaciones":  cita.observaciones or '',
        "condicion_pelo": cita.condicion_pelo or '',
        "condicion_piel": cita.condicion_piel or '',
        "creada_desde_app": cita.creada_desde_app,
        "servicios": [{
            "servicio_id":   d.servicio.clave,
            "servicio_nombre": d.servicio.nombre,
            "empleado_id":   d.empleado.clave,
            "precio_aplicado": str(d.precioaplicado),
        } for d in detalles],
    }
    return JsonResponse({"ok": True, "data": data})


@csrf_exempt
def api_estilista_mascota_historial(request, mascota_id):
    """
    Móvil: historial de observaciones previas de una mascota.
    GET /api/estilista/mascotas/<mascota_id>/historial/
    """
    mascota = get_object_or_404(Mascota, clave=mascota_id)
    citas = Cita.objects.filter(mascota=mascota).select_related('estado_cita').order_by('-fecha', '-hora')
    historial = []
    for c in citas:
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio')
        historial.append({
            "cita_id":        c.clave,
            "fecha":          str(c.fecha),
            "hora":           str(c.hora)[:5],
            "estado":         c.estado_cita.nombre,
            "observaciones":  c.observaciones or '',
            "condicion_pelo": c.condicion_pelo or '',
            "condicion_piel": c.condicion_piel or '',
            "servicios": [d.servicio.nombre for d in detalles],
        })
    return JsonResponse({
        "ok": True,
        "mascota_id":   mascota.clave,
        "mascota_nombre": mascota.nombre,
        "historial":    historial,
        "total":        len(historial),
    })


@csrf_exempt
def api_estilista_actualizar_mascota(request, pk):
    """
    Móvil/Web: actualizar datos básicos de una mascota (peso, observaciones).
    PATCH /api/estilista/mascotas/<pk>/
    Body: { peso, observaciones, condicion_pelo, condicion_piel }
    """
    mascota = get_object_or_404(Mascota, clave=pk)
    if request.method == 'PATCH':
        try:
            body = json.loads(request.body)
            if 'peso'          in body: mascota.peso          = body['peso'] or None
            if 'observaciones' in body: mascota.observaciones = body['observaciones']
            mascota.save()
            return JsonResponse({"ok": True, "mensaje": "Mascota actualizada."})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})
    return JsonResponse({"ok": False, "error": "Método no permitido"})


@csrf_exempt
def api_estilista_notificaciones(request):
    """
    Móvil: endpoint de polling para citas recién asignadas al estilista.
    GET ?empleado_id=X&desde=YYYY-MM-DDTHH:MM:SS
    Retorna citas asignadas después de la fecha dada.
    """
    empleado_id = request.GET.get('empleado_id')
    desde_str   = request.GET.get('desde', '')

    if not empleado_id:
        return JsonResponse({"ok": False, "error": "empleado_id requerido"})

    qs = Cita.objects.filter(empleado_id=empleado_id).select_related('mascota', 'estado_cita')

    if desde_str:
        try:
            desde_dt = datetime.fromisoformat(desde_str.replace('Z', '+00:00'))
            # Filtrar citas de hoy en adelante; el campo fecha es DateField
            qs = qs.filter(fecha__gte=desde_dt.date())
        except ValueError:
            pass

    citas_nuevas = []
    for c in qs.order_by('-fecha', '-hora')[:20]:
        citas_nuevas.append({
            "cita_id":        c.clave,
            "fecha":          str(c.fecha),
            "hora":           str(c.hora)[:5],
            "mascota_nombre": c.mascota.nombre,
            "estado":         c.estado_cita.nombre,
        })

    return JsonResponse({"ok": True, "notificaciones": citas_nuevas, "total": len(citas_nuevas)})
