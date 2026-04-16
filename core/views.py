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


def _hora_24(hora_str, periodo):
    h, m = map(int, hora_str.split(':')[:2])
    if h > 12:
        return f"{h:02d}:{m:02d}"
    if periodo == 'AM':
        if h == 12:
            h = 0
    else:
        if h != 12:
            h += 12
    return f"{h:02d}:{m:02d}"


def _validar_horario_laboral(fecha_str, hora_str, periodo):
    """
    Retorna None si la hora está dentro del horario laboral.
    Retorna un string de error si está fuera.
    """
    from datetime import datetime as dt
    horario = _get_horario()
    DIAS = {0:'lunes',1:'martes',2:'miercoles',3:'jueves',4:'viernes',5:'sabado',6:'domingo'}
    try:
        fecha_dt = dt.strptime(fecha_str, '%Y-%m-%d')
        dia_key = DIAS[fecha_dt.weekday()]
        cfg = horario.get(dia_key, {})
        if not cfg.get('activo', True):
            return f"El negocio no atiende los {dia_key.capitalize()}."
        hora_24 = _hora_24(hora_str, periodo)
        cita_min = dt.strptime(hora_24, '%H:%M').time()
        apertura = dt.strptime(cfg.get('inicio','09:00'), '%H:%M').time()
        cierre   = dt.strptime(cfg.get('fin','18:00'),    '%H:%M').time()
        if cita_min < apertura:
            return f"La hora es antes de la apertura ({cfg['inicio']} {periodo})."
        if cita_min >= cierre:
            return f"La hora es después del cierre ({cfg['fin']}). El negocio cierra a las {cfg['fin']}."
    except Exception:
        pass   # Si falla la validación de horario, no bloqueamos
    return None


def _validar_conflicto_estilista(empleado_id, fecha, hora_str, periodo, excluir_cita_id=None):
    """
    Verifica que el estilista no tenga otra cita a la misma hora exacta.
    Solo bloquea si existe un conflicto en el mismo horario exacto (ocupado).
    """
    from datetime import datetime as dt
    hora_24 = _hora_24(hora_str, periodo)

    qs = DetalleCita.objects.filter(
        empleado_id=empleado_id,
        cita__fecha=fecha,
    ).exclude(
        cita__estado_cita__nombre__in=['Cancelada', 'No asistio']
    ).select_related('cita')

    if excluir_cita_id:
        qs = qs.exclude(cita__clave=excluir_cita_id)

    for detalle in qs:
        cita = detalle.cita
        if not cita.hora:
            continue
        hora_existente_24 = _hora_24(cita.hora.strftime('%H:%M'), cita.indicador_tiempo or 'AM')
        # Solo bloquear si la hora es exactamente la misma
        if hora_24 == hora_existente_24:
            try:
                emp = Empleado.objects.get(clave=empleado_id)
                hora_dt = dt.strptime(hora_existente_24, '%H:%M')
                hora_display = hora_dt.strftime('%I:%M').lstrip('0') or '12'
                return (
                    f"El estilista {emp.nombre} {emp.primerapel} ya está ocupado "
                    f"a las {hora_display} {cita.indicador_tiempo or ''}. "
                    f"Selecciona otro estilista disponible."
                )
            except Exception:
                return "El estilista ya está ocupado en ese horario. Selecciona otro estilista disponible."
    return None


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
                "fecha_registro": str(c.fecha_registro) if c.fecha_registro else '—',
                "mascotas": Mascota.objects.filter(cliente=c).count(),
            })
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)

            # RF-W01: Forzar estado = Activo al crear
            estado_obj = EstadoCliente.objects.get(nombre__iexact='Activo')

            # RF-W01: Validar teléfonos duplicados antes de crear
            telefonos = body.get("telefonos", [])
            tel_simple = body.get("telefono", "").strip()
            if not telefonos and tel_simple:
                telefonos = [{"telefono": tel_simple}]

            for tel in telefonos:
                tel_val = tel.strip() if isinstance(tel, str) else tel.get("telefono", "").strip()
                if tel_val and TelefonoCliente.objects.filter(telefono=tel_val).exists():
                    return JsonResponse({"ok": False, "error": f"El teléfono {tel_val} ya está registrado con otro cliente."})

            # Validar teléfono obligatorio
            telefonos_validos = [t for t in telefonos if (t.strip() if isinstance(t, str) else t.get("telefono", "").strip())]
            if not telefonos_validos:
                return JsonResponse({"ok": False, "error": "El teléfono es obligatorio."})

            # Validar formato de correo
            import re
            correo = body.get("correo", "").strip()
            if correo:
                patron = r'^[^@\s]+@[^@\s]+\.[^@\s]+$'
                if not re.match(patron, correo):
                    return JsonResponse({"ok": False, "error": "El formato del correo no es válido."})

            cliente = Cliente.objects.create(
                nombre=body["nombre"],
                primerapel=body["primerApel"],
                segapel=body.get("segApel", ""),
                correo=body.get("correo") or None,
                estado=estado_obj
            )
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
            "fecha_registro": str(cliente.fecha_registro) if cliente.fecha_registro else '—',
            "mascotas": mascotas,
            "ultima_modificacion": cliente.ultima_modificacion.strftime('%Y-%m-%d %H:%M') if cliente.ultima_modificacion else '—',
            "modificado_por": f"{cliente.modificado_por.nombre} {cliente.modificado_por.primerapel}" if cliente.modificado_por else '—',
        }})

    elif request.method == "PUT":
        try:
            body = json.loads(request.body)
            # Usar .get() con fallback al valor actual para que funcione tanto
            # la edición completa como el toggle de estado (que solo envía estado_id)
            cliente.nombre = body.get("nombre", cliente.nombre)
            cliente.primerapel = body.get("primerApel", cliente.primerapel)
            cliente.segapel = body.get("segApel", cliente.segapel or "")
            if "correo" in body:
                cliente.correo = body["correo"] or None
            cliente.estado = EstadoCliente.objects.get(clave=body.get("estado_id", cliente.estado.clave))

            # RF27: Auditoría
            cliente.ultima_modificacion = timezone.now()
            editor_id = request.session.get('empleado_id')
            if editor_id:
                try:
                    cliente.modificado_por = Empleado.objects.get(clave=editor_id)
                except Empleado.DoesNotExist:
                    pass

            cliente.save()

            telefonos = body.get("telefonos", [])
            tel_simple = body.get("telefono", "").strip()
            if not telefonos and tel_simple:
                telefonos = [{"telefono": tel_simple}]

            for tel in telefonos:
                tel_val = tel.strip() if isinstance(tel, str) else tel.get("telefono", "").strip()
                if tel_val and TelefonoCliente.objects.filter(telefono=tel_val).exclude(cliente=cliente).exists():
                    return JsonResponse({"ok": False, "error": f"El teléfono {tel_val} ya está registrado con otro cliente."})

            TelefonoCliente.objects.filter(cliente=cliente).delete()
            for tel in telefonos:
                tel_val = tel.strip() if isinstance(tel, str) else tel.get("telefono", "").strip()
                if tel_val:
                    TelefonoCliente.objects.create(telefono=tel_val, cliente=cliente)

            # Cascada estado mascotas
            nuevo_estado = cliente.estado.nombre
            mascotas_cambiadas = 0
            if 'inactiv' in nuevo_estado.lower():
                estado_masc = EstadoMascota.objects.filter(nombre__icontains='Inactivo').first()
                if estado_masc:
                    mascotas_cambiadas = Mascota.objects.filter(cliente=cliente).exclude(estado_mascota=estado_masc).update(estado_mascota=estado_masc)
            elif 'activ' in nuevo_estado.lower():
                estado_masc = EstadoMascota.objects.filter(nombre__icontains='Activo').first()
                if estado_masc:
                    mascotas_cambiadas = Mascota.objects.filter(cliente=cliente).exclude(estado_mascota=estado_masc).update(estado_mascota=estado_masc)

            return JsonResponse({"ok": True, "mascotas_cambiadas": mascotas_cambiadas, "nuevo_estado_cliente": nuevo_estado})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})

    elif request.method == "DELETE":
        try:
            estado_inactivo = EstadoCliente.objects.get(nombre__icontains='Inactivo')
            cliente.estado = estado_inactivo
            # RF27: Auditoría en baja
            cliente.ultima_modificacion = timezone.now()
            editor_id = request.session.get('empleado_id')
            if editor_id:
                try:
                    cliente.modificado_por = Empleado.objects.get(clave=editor_id)
                except Empleado.DoesNotExist:
                    pass
            cliente.save()
            # Cascada: inactivar mascotas del cliente
            estado_masc_inactivo = EstadoMascota.objects.filter(nombre__icontains='Inactivo').first()
            mascotas_inactivadas = 0
            if estado_masc_inactivo:
                mascotas_inactivadas = Mascota.objects.filter(cliente=cliente).exclude(
                    estado_mascota=estado_masc_inactivo
                ).update(estado_mascota=estado_masc_inactivo)
            return JsonResponse({"ok": True, "mascotas_inactivadas": mascotas_inactivadas})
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
        qs = Mascota.objects.select_related('cliente', 'raza__tamano', 'estado_mascota', 'modificado_por').all()
        if q:
            qs = qs.filter(Q(nombre__icontains=q) | Q(cliente__nombre__icontains=q))
        if cliente_id:
            qs = qs.filter(cliente_id=cliente_id)
        data = [{
            "clave": m.clave,
            "nombre": m.nombre,
            "sexo": m.sexo or '',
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
            "ultima_modificacion": str(m.ultima_modificacion.strftime('%Y-%m-%d %H:%M')) if m.ultima_modificacion else '—',
            "modificado_por": f"{m.modificado_por.nombre} {m.modificado_por.primerapel}" if m.modificado_por else '—',
        } for m in qs]
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            nombre = body["nombre"].strip()
            cliente = get_object_or_404(Cliente, clave=body["cliente_id"])

            # RF-W04: Validar nombre duplicado para el mismo dueño
            if Mascota.objects.filter(nombre__iexact=nombre, cliente=cliente).exists():
                return JsonResponse({"ok": False, "error": f"Este cliente ya tiene una mascota llamada '{nombre}'."})

            # Validar fecha de nacimiento: no puede ser futura
            fecha_nac = body.get("fechaNac") or None
            if fecha_nac:
                from datetime import date
                try:
                    fecha_nac_dt = date.fromisoformat(fecha_nac)
                    if fecha_nac_dt > date.today():
                        return JsonResponse({"ok": False, "error": "La fecha de nacimiento no puede ser una fecha futura."})
                except ValueError:
                    return JsonResponse({"ok": False, "error": "Formato de fecha de nacimiento inválido."})

            # Validar observaciones obligatorias
            observaciones_masc = body.get("observaciones", "").strip()
            if not observaciones_masc:
                return JsonResponse({"ok": False, "error": "Las observaciones son obligatorias al registrar una mascota."})

            mascota = Mascota.objects.create(
                nombre=nombre,
                sexo=body.get("sexo", "Macho"),
                fechanac=fecha_nac,
                peso=body.get("peso") or None,
                observaciones=observaciones_masc,
                cliente=cliente,
                raza=get_object_or_404(Raza, clave=body["raza_id"]),
                estado_mascota=EstadoMascota.objects.get(nombre__iexact='Activo'),
            )
            return JsonResponse({"ok": True, "clave": mascota.clave})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})


@csrf_exempt
def api_mascota_detalle(request, pk):
    mascota = get_object_or_404(Mascota, clave=pk)

    if request.method == "GET":
        return JsonResponse({"ok": True, "data": {
            "clave":          mascota.clave,
            "nombre":         mascota.nombre,
            "sexo":           mascota.sexo or "",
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
            "ultima_modificacion": mascota.ultima_modificacion.strftime('%Y-%m-%d %H:%M') if mascota.ultima_modificacion else '—',
            "modificado_por": f"{mascota.modificado_por.nombre} {mascota.modificado_por.primerapel}" if mascota.modificado_por else '—',
        }})

    if request.method == "PUT":
        try:
            body = json.loads(request.body)
            # Usar .get() con fallback para que funcione tanto edición completa
            # como el toggle de estado (que solo envía estado_id)
            mascota.nombre = body.get("nombre", mascota.nombre)
            mascota.sexo = body.get("sexo", mascota.sexo or "Macho")
            if "fechaNac" in body:
                fecha_nac_put = body["fechaNac"] or None
                if fecha_nac_put:
                    from datetime import date
                    try:
                        fecha_nac_dt = date.fromisoformat(fecha_nac_put)
                        if fecha_nac_dt > date.today():
                            return JsonResponse({"ok": False, "error": "La fecha de nacimiento no puede ser una fecha futura."})
                    except ValueError:
                        return JsonResponse({"ok": False, "error": "Formato de fecha de nacimiento inválido."})
                mascota.fechanac = fecha_nac_put
            if "peso" in body:
                mascota.peso = body["peso"] or None
            if "observaciones" in body:
                obs_put = body["observaciones"].strip() if body["observaciones"] else ""
                # Si se envía el campo observaciones explícitamente, debe tener valor
                if not obs_put and "nombre" in body:  # "nombre" en body = es edición completa, no toggle
                    return JsonResponse({"ok": False, "error": "Las observaciones son obligatorias."})
                mascota.observaciones = obs_put
            if "cliente_id" in body:
                mascota.cliente = get_object_or_404(Cliente, clave=body["cliente_id"])
            if "raza_id" in body:
                mascota.raza = get_object_or_404(Raza, clave=body["raza_id"])
            mascota.estado_mascota = EstadoMascota.objects.get(clave=body.get("estado_id", mascota.estado_mascota.clave))

            # RF27: Auditoría
            mascota.ultima_modificacion = timezone.now()
            editor_id = request.session.get('empleado_id')
            if editor_id:
                try:
                    mascota.modificado_por = Empleado.objects.get(clave=editor_id)
                except Empleado.DoesNotExist:
                    pass

            mascota.save()
            return JsonResponse({"ok": True})
        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})


# ═══════════════════════════════════════════════════════════════════════════════
# API CITAS (Web + App Móvil)
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_citas(request):
    if request.method == "GET":
        q = request.GET.get('q', '').strip()
        solo_app = request.GET.get('pendientes_app') == '1'  
        
        # 1. Atrapamos el ID, ya sea que Flutter lo mande como 'cliente' o 'cliente_id'
        cliente_id = request.GET.get('cliente_id') or request.GET.get('cliente')
        
        # --- MODO DETECTIVE ---
        print(f"👉 ATENCIÓN: El cliente_id recibido desde Flutter es: '{cliente_id}'")

        qs = Cita.objects.select_related(
            'mascota__cliente', 'mascota__raza__tamano', 'estado_cita', 'empleado', 'modificado_por'
        ).all().order_by('-clave')

        if q:
            qs = qs.filter(Q(mascota__nombre__icontains=q) | Q(mascota__cliente__nombre__icontains=q))
        if solo_app:
            qs = qs.filter(creada_desde_app=True, estado_cita__nombre__icontains='Pendiente')    
        
        # 2. EL FILTRO PROTECTOR (VERSIÓN ESTRICTA QUE YA TENÍAN)
        if cliente_id is not None:
            if cliente_id.strip() in ['', 'null']:
                qs = Cita.objects.none()
            else:
                qs = qs.filter(mascota__cliente_id=cliente_id)
                
        # 3. Limpiamos las mascotas inactivas de la lista del cliente
        qs = qs.exclude(mascota__estado_mascota__nombre__icontains='Inactiv')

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
                "indicador_tiempo": c.indicador_tiempo or 'AM',
                "observaciones": c.observaciones or '',
                "condicion_pelo": c.condicion_pelo or '',
                "condicion_piel": c.condicion_piel or '',
                "estado": c.estado_cita.nombre,
                "estado_id": c.estado_cita.clave,
                "mascota_id": c.mascota.clave,
                "mascota_nombre": c.mascota.nombre,
                "tamano_id": c.mascota.raza.tamano.clave,
                "cliente_id": str(c.mascota.cliente.clave), 
                "tamano_nombre": c.mascota.raza.tamano.nombre,
                "cliente_nombre": f"{c.mascota.cliente.nombre} {c.mascota.cliente.primerapel}",
                "empleado_id": c.empleado.clave if c.empleado else None,
                "empleado_nombre": f"{c.empleado.nombre} {c.empleado.primerapel}" if c.empleado else '',
                "servicios": servicios_list,
                "total": str(round(total_cita, 2)),
                "creada_desde_app": c.creada_desde_app,
                "ultima_modificacion": c.ultima_modificacion.strftime('%Y-%m-%d %H:%M') if c.ultima_modificacion else '—',
                "modificado_por": f"{c.modificado_por.nombre} {c.modificado_por.primerapel}" if c.modificado_por else '—',
            })
        return JsonResponse({"ok": True, "data": data})
    
    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            fecha = body["fecha"]
            hora = body["hora"]
            mascota = get_object_or_404(Mascota.objects.select_related('estado_mascota', 'cliente__estado', 'raza__tamano'), clave=body["mascota_id"])
            tamano_clave = mascota.raza.tamano.clave

            # RF-W09: Validar que la mascota esté activa
            if 'inactiv' in mascota.estado_mascota.nombre.lower():
                return JsonResponse({"ok": False, "error": "No se puede crear una cita para una mascota inactiva."})

            # RF-W09: Validar que el cliente esté activo
            if 'inactiv' in mascota.cliente.estado.nombre.lower():
                return JsonResponse({"ok": False, "error": "No se puede crear una cita para un cliente inactivo."})

            # RF-W13: Validar que la fecha no sea en el pasado
            from datetime import date
            if fecha < str(date.today()):
                return JsonResponse({"ok": False, "error": "No se pueden crear citas con fechas pasadas."})

            # Período AM/PM
            periodo = body.get("indicador_tiempo", "AM").upper()
            if periodo not in ("AM", "PM"):
                periodo = "AM"

            # Validar horario laboral
            error_horario = _validar_horario_laboral(fecha, hora, periodo)
            if error_horario:
                return JsonResponse({"ok": False, "error": error_horario})

            # Detectar si viene de Flutter
            desde_app = body.get("desde_app", False)

            # RF-W09: Forzar estado según origen
            if desde_app:
                try:
                    estado_obj = EstadoCita.objects.get(nombre__icontains='Pendiente')
                except EstadoCita.DoesNotExist:
                    estado_obj = get_object_or_404(EstadoCita, clave=1)
            else:
                # Forzar estado = Programada desde web
                try:
                    estado_obj = EstadoCita.objects.get(nombre__icontains='Pendiente')
                except EstadoCita.DoesNotExist:
                    estado_obj = get_object_or_404(EstadoCita, clave=1)

            # Validar conflicto de estilista (hora exacta)
            servicios_data = body.get("servicios", [])
            empleados_validados = set()
            # Validar el empleado principal de la cita
            empleado_id = body.get("empleado_id")
            # Si no viene empleado_id principal, tomarlo del primer servicio
            if not empleado_id and servicios_data:
                empleado_id = servicios_data[0].get("empleado_id")
            if empleado_id:
                err_est = _validar_conflicto_estilista(empleado_id, fecha, hora, periodo)
                if err_est:
                    return JsonResponse({"ok": False, "error": err_est})
                empleados_validados.add(empleado_id)
            # Validar empleados en servicios (evitar duplicados)
            for s in servicios_data:
                if "empleado_id" in s and s["empleado_id"] not in empleados_validados:
                    err_est = _validar_conflicto_estilista(s["empleado_id"], fecha, hora, periodo)
                    if err_est:
                        return JsonResponse({"ok": False, "error": err_est})
                    empleados_validados.add(s["empleado_id"])

            # Empleado principal (campo directo en Cita, para la vista del estilista)
            empleado_obj = get_object_or_404(Empleado, clave=empleado_id) if empleado_id else None

            # Observaciones obligatorias
            observaciones = body.get("observaciones", "").strip()
            if not observaciones and not desde_app:
                return JsonResponse({"ok": False, "error": "Las observaciones son obligatorias."})

            cita = Cita.objects.create(
                fecha=fecha, hora=hora,
                indicador_tiempo=periodo,
                observaciones=observaciones,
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

            # Enviar correo de confirmación al cliente (solo si no viene de app)
            correo_enviado = False
            if not desde_app:
                try:
                    cita_fresca = Cita.objects.select_related(
                        'mascota__cliente', 'mascota__raza', 'estado_cita', 'empleado'
                    ).get(clave=cita.clave)
                    correo_enviado = _enviar_correo_cita(cita_fresca)
                except Exception as email_err:
                    print(f"[Email] Error al obtener cita fresca: {email_err}")
                    correo_enviado = _enviar_correo_cita(cita)

            msg = "Cita creada. Pendiente de aprobación del administrador." if desde_app else "Cita creada."
            if correo_enviado:
                msg += " Correo de confirmación enviado al cliente."
            return JsonResponse({"ok": True, "clave": cita.clave, "total": total, "mensaje": msg, "correo_enviado": correo_enviado})

        except Exception as e:
            return JsonResponse({"ok": False, "error": str(e)})

    return JsonResponse({"ok": False})


@csrf_exempt
@csrf_exempt
def api_cita_detalle(request, pk):
    cita = get_object_or_404(Cita, clave=pk)

    if request.method == "GET":
        detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
        return JsonResponse({"ok": True, "data": {
            "clave":          cita.clave,
            "fecha":          str(cita.fecha),
            "hora":           str(cita.hora)[:5],
            "indicador_tiempo": cita.indicador_tiempo or 'AM',
            "estado":         cita.estado_cita.nombre,
            "estado_id":      cita.estado_cita.clave,
            "mascota_id":     cita.mascota.clave,
            "mascota_nombre": cita.mascota.nombre,
            "empleado_id":    cita.empleado.clave if cita.empleado else None,
            "observaciones":  cita.observaciones or '',
            "condicion_pelo": cita.condicion_pelo or '',
            "condicion_piel": cita.condicion_piel or '',
            "ultima_modificacion": cita.ultima_modificacion.strftime('%Y-%m-%d %H:%M') if cita.ultima_modificacion else '—',
            "modificado_por": f"{cita.modificado_por.nombre} {cita.modificado_por.primerapel}" if cita.modificado_por else '—',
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

            periodo = body.get("indicador_tiempo", "AM").upper()
            if periodo not in ("AM", "PM"):
                periodo = "AM"

            error_horario = _validar_horario_laboral(fecha, hora, periodo)
            if error_horario:
                return JsonResponse({"ok": False, "error": error_horario})

            servicios_data = body.get("servicios", [])
            empleados_validados_put = set()
            empleado_id_put = body.get("empleado_id")
            if empleado_id_put:
                err_est = _validar_conflicto_estilista(empleado_id_put, fecha, hora, periodo, excluir_cita_id=pk)
                if err_est:
                    return JsonResponse({"ok": False, "error": err_est})
                empleados_validados_put.add(empleado_id_put)
            for s in servicios_data:
                if "empleado_id" in s and s["empleado_id"] not in empleados_validados_put:
                    err_est = _validar_conflicto_estilista(s["empleado_id"], fecha, hora, periodo, excluir_cita_id=pk)
                    if err_est:
                        return JsonResponse({"ok": False, "error": err_est})
                    empleados_validados_put.add(s["empleado_id"])

            cita.fecha = fecha
            cita.hora = hora
            cita.indicador_tiempo = periodo
            observaciones_put = body.get("observaciones", "").strip()
            if not observaciones_put:
                return JsonResponse({"ok": False, "error": "Las observaciones son obligatorias."})
            cita.observaciones = observaciones_put
            cita.condicion_pelo = body.get("condicion_pelo", "")
            cita.condicion_piel = body.get("condicion_piel", "")
            cita.mascota = mascota
            cita.estado_cita = get_object_or_404(EstadoCita, clave=body["estado_id"])
            empleado_id = body.get("empleado_id")
            # Si no viene empleado_id principal, tomarlo del primer servicio
            if not empleado_id and servicios_data:
                empleado_id = servicios_data[0].get("empleado_id")
            if empleado_id:
                cita.empleado = get_object_or_404(Empleado, clave=empleado_id)

            # RF27: Auditoría
            cita.ultima_modificacion = timezone.now()
            editor_id = request.session.get('empleado_id')
            if editor_id:
                try:
                    cita.modificado_por = Empleado.objects.get(clave=editor_id)
                except Empleado.DoesNotExist:
                    pass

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
    Actualiza el estado de la cita, o guarda observaciones/condiciones.
    """
    if request.method == "POST":
        try:
            body = json.loads(request.body)
            cita = get_object_or_404(Cita, clave=pk)
            
            # 1. Si Flutter manda un nuevo estado, lo actualizamos
            nuevo_estado_id = body.get("estado_id")
            if nuevo_estado_id:
                estado = get_object_or_404(EstadoCita, clave=nuevo_estado_id)
                cita.estado_cita = estado
                
            # 2. Si Flutter manda observaciones o condiciones, las guardamos
            if "observaciones" in body:
                cita.observaciones = body.get("observaciones", "")
            if "condicion_pelo" in body:
                cita.condicion_pelo = body.get("condicion_pelo", "")
            if "condicion_piel" in body:
                cita.condicion_piel = body.get("condicion_piel", "")
                
            # 3. Guardamos los cambios en la base de datos
            cita.save()
            
            return JsonResponse({"ok": True, "mensaje": "Cita actualizada correctamente"})
            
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
        qs = Pago.objects.select_related('cita__mascota__cliente', 'tipo_pago', 'registrado_por').all().order_by('-fecha_pago')
        if q:
            qs = qs.filter(Q(cita__mascota__cliente__nombre__icontains=q) | Q(cita__mascota__nombre__icontains=q))
        cliente_id = request.GET.get('cliente_id')
        if cliente_id:
            qs = qs.filter(cita__mascota__cliente__clave=cliente_id)
        data = [{
            "clave": p.clave,
            "fecha_pago": p.fecha_pago.strftime('%Y-%m-%d %H:%M'),
            "monto_total": str(p.monto_total),
            "tipo_pago": p.tipo_pago.nombre,
            "tipo_pago_id": p.tipo_pago.clave,
            "cita_id": p.cita.clave,
            "mascota_nombre": p.cita.mascota.nombre,
            "cliente_nombre": f"{p.cita.mascota.cliente.nombre} {p.cita.mascota.cliente.primerapel}",
            "registrado_por": f"{p.registrado_por.nombre} {p.registrado_por.primerapel}" if p.registrado_por else "—",
        } for p in qs]
        return JsonResponse({"ok": True, "data": data})

    elif request.method == "POST":
        try:
            body = json.loads(request.body)
            cita = get_object_or_404(Cita, clave=body["cita_id"])
            if Pago.objects.filter(cita=cita).exists():
                return JsonResponse({"ok": False, "error": "Esta cita ya tiene un pago registrado"})
            # Validar que la cita esté en un estado pagable (en proceso o completada)
            estado_nombre = cita.estado_cita.nombre.lower() if cita.estado_cita else ''
            import re
            if not re.search(r'proceso|complet|realiz|terminad|finaliz', estado_nombre):
                return JsonResponse({"ok": False, "error": f"Solo se pueden registrar pagos para citas en proceso o completadas. Estado actual: '{cita.estado_cita.nombre}'"})
            monto = body.get("monto_total")
            if not monto:
                detalles = DetalleCita.objects.filter(cita=cita)
                monto = sum(float(d.precioaplicado) for d in detalles)
                if monto == 0:
                    return JsonResponse({"ok": False, "error": "La cita no tiene servicios registrados."})

            # RF-W20: Registrar quién hizo el pago
            empleado_id = request.session.get('empleado_id')
            empleado_obj = Empleado.objects.filter(clave=empleado_id).first() if empleado_id else None

            pago = Pago.objects.create(
                fecha_pago=timezone.now(),
                monto_total=monto,
                tipo_pago=get_object_or_404(TipoPago, clave=body["tipo_pago_id"]),
                cita=cita,
                registrado_por=empleado_obj,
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
        "precio": str(s.precio), "descripcion": s.descripcion or '',
        "categoria": s.categoria or '',
        "activo": s.activo,
    } for s in Servicio.objects.all()]
    return JsonResponse({"ok": True, "data": data})


def api_estilistas(request):
    """Lista de empleados que son estilistas (filtrado por área)."""
    qs = Empleado.objects.select_related('puesto__area').filter(
        puesto__area__nombre__icontains='estilista'
    )
    data = [{'clave': e.clave, 'nombre': f"{e.nombre} {e.primerapel}", 'puesto': e.puesto.nombre} for e in qs]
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
        "sexo": m.sexo or "",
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
    # Solo citas en proceso o completadas pueden recibir pago.
    # Se incluyen SIN importar el estado actual de la mascota o cliente,
    # ya que una mascota puede haberse inactivado después de la cita y
    # el cobro debe seguir siendo posible.
    citas_pagables = Cita.objects.select_related(
        'mascota__cliente', 'mascota__raza__tamano', 'estado_cita'
    ).filter(
        estado_cita__nombre__iregex=r'proceso|complet|realiz|terminad|finaliz'
    ).order_by('-fecha', '-hora')

    citas_sin_pago = [
        {
            "clave": c.clave,
            "label": f"#{c.clave} - {c.mascota.nombre} ({c.mascota.cliente.nombre}) - {c.fecha} [{c.estado_cita.nombre}]",
            "mascota_nombre": c.mascota.nombre,
            "tamano_nombre": c.mascota.raza.tamano.nombre,
            "estado": c.estado_cita.nombre,
        }
        for c in citas_pagables
        if c.clave not in pagadas
    ]

    estilistas = [{
        "clave": e.clave,
        "nombre": f"{e.nombre} {e.primerapel}",
        "puesto": e.puesto.nombre
    } for e in Empleado.objects.select_related('puesto__area').filter(
    puesto__area__nombre='Estilista (Groomer)'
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
                'fecha_registro': e.fecha_registro.strftime('%Y-%m-%d %H:%M') if e.fecha_registro else '—',
            })
        return JsonResponse({'ok': True, 'data': data})

    elif request.method == 'POST':
        try:
            rol = request.session.get('empleado_rol', '')
            if rol != 'gerencia':
                return JsonResponse({'ok': False, 'error': 'No autorizado'}, status=403)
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
            'clave': empleado.clave,
            'nombre': empleado.nombre,
            'primerApel': empleado.primerapel,
            'segApel': empleado.segapel or '',
            'usuario': empleado.usuario,
            'fechaContra': str(empleado.fechacontra),
            'puesto_id': empleado.puesto.clave,
            'puesto_nombre': empleado.puesto.nombre,
            'area_nombre': empleado.puesto.area.nombre,
            'telefono': tel.telefono if tel else '',
            'fecha_registro': empleado.fecha_registro.strftime('%Y-%m-%d %H:%M') if empleado.fecha_registro else '—',
            'ultima_modificacion': empleado.ultima_modificacion.strftime('%Y-%m-%d %H:%M') if getattr(empleado, 'ultima_modificacion', None) else '—',
            'modificado_por': f"{empleado.modificado_por.nombre} {empleado.modificado_por.primerapel}" if getattr(empleado, 'modificado_por', None) else '—',
        }})

    elif request.method == 'PUT':
        try:
            rol = request.session.get('empleado_rol', '')
            if rol != 'gerencia':
                return JsonResponse({'ok': False, 'error': 'No autorizado'}, status=403)
            body = json.loads(request.body)
            empleado.nombre = body['nombre']
            empleado.primerapel = body['primerApel']
            empleado.segapel = body.get('segApel', '')
            empleado.fechacontra = body['fechaContra']
            empleado.usuario = body['usuario']
            if body.get('claveAcceso'):
                empleado.claveacceso = body['claveAcceso']
            empleado.puesto = get_object_or_404(Puesto, clave=body['puesto_id'])
            from django.utils import timezone
            empleado.ultima_modificacion = timezone.now()
            editor_id = request.session.get('empleado_id')
            if editor_id:
                try:
                    empleado.modificado_por = Empleado.objects.get(clave=editor_id)
                except Empleado.DoesNotExist:
                    pass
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
    Móvil: citas del estilista.
    Si se envía ?historial=1, trae el historial.
    De lo contrario, trae la agenda pendiente.
    """
    empleado_id = request.GET.get('empleado_id')
    # Nuevo parámetro: ¿Estamos en la pestaña de historial? (0 = No, 1 = Sí)
    es_historial = request.GET.get('historial') == '1'

    if not empleado_id:
        return JsonResponse({"ok": False, "error": "Parámetro empleado_id requerido"})

    hoy = timezone.now().date()

    # --- LÓGICA DE FILTRADO FUSIONADA ---
    if es_historial:
        # --- LÓGICA PARA EL HISTORIAL ---
        qs = Cita.objects.filter(
            Q(empleado_id=empleado_id) | Q(detallecita__empleado_id=empleado_id),
            Q(estado_cita__nombre__in=['Terminada', 'Cancelada', 'Completada']) | Q(fecha__lt=hoy)
        ).exclude(
            # ¡NUEVO!: Oculta la cita si la mascota está inactiva
            mascota__estado_mascota__nombre__icontains='Inactiv'
        ).select_related(
            'mascota__raza__tamano', 'mascota__cliente', 'estado_cita'
        ).distinct().order_by('-fecha', '-hora')
    else:
        # --- LÓGICA PARA LA AGENDA ---
        qs = Cita.objects.filter(
            Q(empleado_id=empleado_id) | Q(detallecita__empleado_id=empleado_id), 
            fecha__gte=hoy
        ).exclude(
            estado_cita__nombre__in=['Cancelada', 'Terminada', 'Completada']
        ).exclude(
            # ¡NUEVO!: Oculta la cita si la mascota está inactiva
            mascota__estado_mascota__nombre__icontains='Inactiv'
        ).select_related(
            'mascota__raza__tamano', 'mascota__cliente', 'estado_cita'
        ).distinct().order_by('fecha', 'hora')

    # --- CONSTRUCCIÓN DEL DICCIONARIO EXACTAMENTE COMO EL ORIGINAL ---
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
        "indicador_tiempo": cita.indicador_tiempo or 'AM',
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
        detalles = DetalleCita.objects.filter(cita=c).select_related('servicio', 'empleado')
        historial.append({
            "cita_id":        c.clave,
            "fecha":          str(c.fecha),
            "hora":           str(c.hora)[:5],
            "estado":         c.estado_cita.nombre,
            "observaciones":  c.observaciones or '',
            "condicion_pelo": c.condicion_pelo or '',
            "condicion_piel": c.condicion_piel or '',
            "servicios": [d.servicio.nombre for d in detalles],
            "empleados": [f"{d.empleado.nombre} {d.empleado.primerapel}" for d in detalles],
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


# ═══════════════════════════════════════════════════════════════════════════════
# ENVÍO DE CORREO — CONFIRMACIÓN DE CITA
# ═══════════════════════════════════════════════════════════════════════════════

def _enviar_correo_cita(cita):
    """
    Envía correo HTML de confirmación al cliente cuando se crea una cita.
    Funciona desde Admin (recepcionista) y Gerencia.
    """
    try:
        from django.core.mail import EmailMultiAlternatives
        from django.conf import settings

        # Forzar reload del cliente desde BD para evitar cache de Django
        cliente = Cliente.objects.get(clave=cita.mascota.cliente_id)
        correo_destino = cliente.correo
        print(f"[Email] Cliente: {cliente.nombre} | correo_destino={repr(correo_destino)}")
        if not correo_destino or not correo_destino.strip():
            print(f"[Email] SKIP: cliente sin correo registrado (clave={cliente.clave})")
            return False

        detalles = DetalleCita.objects.filter(cita=cita).select_related('servicio', 'empleado')
        total = sum(float(d.precioaplicado) for d in detalles)
        estilista_obj = detalles.first()
        estilista_str = (
            f"{estilista_obj.empleado.nombre} {estilista_obj.empleado.primerapel}"
            if estilista_obj else "Por asignar"
        )

        # ── Filas de servicios para la tabla HTML ──
        filas_html = ""
        for d in detalles:
            filas_html += f"""
            <tr>
              <td style="padding:10px 16px;border-bottom:1px solid #f0e8ff;font-size:14px;color:#333;">{d.servicio.nombre}</td>
              <td style="padding:10px 16px;border-bottom:1px solid #f0e8ff;font-size:14px;color:#6c3fc5;font-weight:700;text-align:right;">${float(d.precioaplicado):,.2f}</td>
            </tr>"""

        obs_block = ""
        if cita.observaciones:
            obs_block = f"""
            <div style="background:#f9f5ff;border-left:4px solid #9b59b6;border-radius:6px;padding:14px 18px;margin-top:18px;">
              <p style="margin:0;font-size:13px;color:#555;">📝 <strong>Observaciones:</strong> {cita.observaciones}</p>
            </div>"""

        # ── Mes en español ──
        MESES = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"]
        fecha_bonita = f"{cita.fecha.day} de {MESES[cita.fecha.month-1]} de {cita.fecha.year}"

        html_body = f"""<!DOCTYPE html>
<html lang="es">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Confirmación de Cita</title></head>
<body style="margin:0;padding:0;background:#f4f0fb;font-family:'Segoe UI',Arial,sans-serif;">

  <!-- WRAPPER -->
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#f4f0fb;padding:40px 0;">
    <tr><td align="center">

      <!-- CARD -->
      <table width="600" cellpadding="0" cellspacing="0" style="max-width:600px;width:100%;background:#ffffff;border-radius:18px;overflow:hidden;box-shadow:0 4px 24px rgba(108,63,197,.15);">

        <!-- HEADER -->
        <tr>
          <td style="background:linear-gradient(135deg,#6c3fc5 0%,#9b59b6 100%);padding:36px 40px;text-align:center;">
            <div style="font-size:48px;margin-bottom:10px;">🐾</div>
            <h1 style="margin:0;color:#ffffff;font-size:26px;font-weight:800;letter-spacing:-0.5px;">Estética Canina</h1>
            <p style="margin:8px 0 0;color:rgba(255,255,255,.8);font-size:14px;">Confirmación de tu cita</p>
          </td>
        </tr>

        <!-- GREETING -->
        <tr>
          <td style="padding:32px 40px 0;">
            <p style="margin:0;font-size:20px;font-weight:700;color:#2d1a4e;">¡Hola, {cliente.nombre} {cliente.primerapel}! 👋</p>
            <p style="margin:10px 0 0;font-size:15px;color:#666;line-height:1.6;">
              Tu cita ha sido registrada exitosamente. A continuación encontrarás todos los detalles.
            </p>
          </td>
        </tr>

        <!-- BADGE CONFIRMADO -->
        <tr>
          <td style="padding:20px 40px 0;">
            <div style="display:inline-block;background:#e8f5e9;border:1.5px solid #4caf50;border-radius:50px;padding:8px 20px;">
              <span style="color:#2e7d32;font-weight:700;font-size:13px;">✅ CITA CONFIRMADA</span>
            </div>
          </td>
        </tr>

        <!-- DETALLES CARD -->
        <tr>
          <td style="padding:24px 40px;">
            <table width="100%" cellpadding="0" cellspacing="0" style="background:#f9f5ff;border-radius:14px;overflow:hidden;border:1px solid #e8d8ff;">

              <!-- FECHA Y HORA -->
              <tr>
                <td style="padding:0;">
                  <table width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="50%" style="padding:18px 20px;border-bottom:1px solid #e8d8ff;border-right:1px solid #e8d8ff;">
                        <p style="margin:0;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#9b59b6;">📅 Fecha</p>
                        <p style="margin:6px 0 0;font-size:16px;font-weight:700;color:#2d1a4e;">{fecha_bonita}</p>
                      </td>
                      <td width="50%" style="padding:18px 20px;border-bottom:1px solid #e8d8ff;">
                        <p style="margin:0;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#9b59b6;">🕐 Hora</p>
                        <p style="margin:6px 0 0;font-size:16px;font-weight:700;color:#2d1a4e;">{str(cita.hora)[:5]} {cita.indicador_tiempo or ''}</p>
                      </td>
                    </tr>
                    <tr>
                      <td width="50%" style="padding:18px 20px;border-right:1px solid #e8d8ff;">
                        <p style="margin:0;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#9b59b6;">🐕 Mascota</p>
                        <p style="margin:6px 0 0;font-size:16px;font-weight:700;color:#2d1a4e;">{cita.mascota.nombre}</p>
                        <p style="margin:3px 0 0;font-size:12px;color:#888;">{cita.mascota.raza.nombre}</p>
                      </td>
                      <td width="50%" style="padding:18px 20px;">
                        <p style="margin:0;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#9b59b6;">👤 Estilista</p>
                        <p style="margin:6px 0 0;font-size:16px;font-weight:700;color:#2d1a4e;">{estilista_str}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
            </table>
          </td>
        </tr>

        <!-- SERVICIOS -->
        <tr>
          <td style="padding:0 40px 24px;">
            <p style="margin:0 0 12px;font-size:13px;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#9b59b6;">✂️ Servicios</p>
            <table width="100%" cellpadding="0" cellspacing="0" style="border-radius:10px;overflow:hidden;border:1px solid #e8d8ff;">
              <thead>
                <tr style="background:#6c3fc5;">
                  <th style="padding:10px 16px;text-align:left;font-size:12px;color:#fff;font-weight:700;text-transform:uppercase;letter-spacing:.5px;">Servicio</th>
                  <th style="padding:10px 16px;text-align:right;font-size:12px;color:#fff;font-weight:700;text-transform:uppercase;letter-spacing:.5px;">Precio</th>
                </tr>
              </thead>
              <tbody>{filas_html}
                <tr style="background:#f9f5ff;">
                  <td style="padding:12px 16px;font-size:15px;font-weight:800;color:#2d1a4e;">💰 Total</td>
                  <td style="padding:12px 16px;font-size:18px;font-weight:800;color:#6c3fc5;text-align:right;">${total:,.2f} MXN</td>
                </tr>
              </tbody>
            </table>
            {obs_block}
          </td>
        </tr>

        <!-- AVISO -->
        <tr>
          <td style="padding:0 40px 28px;">
            <div style="background:#fff8e1;border-radius:10px;padding:16px 20px;border-left:4px solid #f6c23e;">
              <p style="margin:0;font-size:13px;color:#795548;line-height:1.6;">
                ⏰ <strong>Recuerda llegar 5 minutos antes</strong> de tu cita.<br>
                Si necesitas reprogramar o cancelar, contáctanos con anticipación.
              </p>
            </div>
          </td>
        </tr>

        <!-- FOOTER -->
        <tr>
          <td style="background:linear-gradient(135deg,#6c3fc5 0%,#9b59b6 100%);padding:28px 40px;text-align:center;">
            <p style="margin:0;color:rgba(255,255,255,.9);font-size:15px;font-weight:600;">¡Gracias por confiar en nosotros! 🐾❤️</p>
            <p style="margin:8px 0 0;color:rgba(255,255,255,.65);font-size:12px;">
              Este correo fue enviado automáticamente por Estética Canina.<br>
              caninaestetica787@gmail.com
            </p>
          </td>
        </tr>

      </table>
    </td></tr>
  </table>

</body>
</html>"""

        # Texto plano de respaldo
        texto_plano = (
            f"Confirmacion de Cita - Estetica Canina\n\n"
            f"Hola {cliente.nombre} {cliente.primerapel},\n\n"
            f"Tu cita ha sido registrada.\n\n"
            f"Fecha:    {fecha_bonita}\n"
            f"Hora:     {str(cita.hora)[:5]} {cita.indicador_tiempo or ''}\n"
            f"Mascota:  {cita.mascota.nombre}\n"
            f"Estilista:{estilista_str}\n"
            f"Total:    ${total:,.2f} MXN\n\n"
            f"Por favor llega 5 minutos antes.\n\n"
            f"-- Estetica Canina"
        )

        asunto = f"Confirmacion de tu cita - Estetica Canina"
        msg = EmailMultiAlternatives(
            subject=asunto,
            body=texto_plano,
            from_email=settings.DEFAULT_FROM_EMAIL,
            to=[correo_destino.strip()],
        )
        msg.attach_alternative(html_body, "text/html")
        msg.send()
        return True

    except Exception as ex:
        import traceback
        print(f"[Email Error] {ex}")
        traceback.print_exc()
        return False


# ═══════════════════════════════════════════════════════════════════════════════
# API SERVICIOS — CRUD COMPLETO (para Gerencia)
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_ger_servicios(request):
    if request.method == 'GET':
        data = [{
            'clave': s.clave, 'nombre': s.nombre,
            'precio': str(s.precio), 'descripcion': s.descripcion or '',
            'categoria': s.categoria or '',
            'activo': s.activo,
        } for s in Servicio.objects.all().order_by('nombre')]
        return JsonResponse({'ok': True, 'data': data})
    elif request.method == 'POST':
        try:
            body = json.loads(request.body)
            nombre = body['nombre'].strip()

            # RF-W16: Validar nombre único
            if Servicio.objects.filter(nombre__iexact=nombre).exists():
                return JsonResponse({'ok': False, 'error': f'Ya existe un servicio con el nombre "{nombre}".'})

            s = Servicio.objects.create(
                nombre=nombre,
                precio=body['precio'],
                descripcion=body.get('descripcion', ''),
                categoria=body.get('categoria', ''),
                activo=body.get('activo', True),
            )
            return JsonResponse({'ok': True, 'clave': s.clave})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    return JsonResponse({'ok': False})


@csrf_exempt
def api_ger_servicio_detalle(request, pk):
    s = get_object_or_404(Servicio, clave=pk)
    if request.method == 'PUT':
        try:
            body = json.loads(request.body)
            nombre = body['nombre'].strip()

            # RF-W16: Validar nombre único (excluir el propio servicio)
            if Servicio.objects.filter(nombre__iexact=nombre).exclude(clave=pk).exists():
                return JsonResponse({'ok': False, 'error': f'Ya existe un servicio con el nombre "{nombre}".'})

            s.nombre = nombre
            s.precio = body['precio']
            s.descripcion = body.get('descripcion', '')
            s.categoria = body.get('categoria', '')
            s.activo = body.get('activo', True)
            s.save()
            return JsonResponse({'ok': True})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    elif request.method == 'DELETE':
        try:
            s.delete()
            return JsonResponse({'ok': True})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    return JsonResponse({'ok': False})


# ═══════════════════════════════════════════════════════════════════════════════
# API CITA CON CORREO — Sobrescribe api_citas para enviar email al crear
# ═══════════════════════════════════════════════════════════════════════════════

@csrf_exempt
def api_crear_cita_con_correo(request):
    """
    POST /api/admin/citas/ — Crea cita (admin/gerencia) y envía correo al cliente.
    """
    if request.method != 'POST':
        return JsonResponse({'ok': False, 'error': 'Solo POST'})
    try:
        body = json.loads(request.body)
        fecha = body['fecha']
        hora = body['hora']
        mascota = get_object_or_404(Mascota.objects.select_related('estado_mascota', 'cliente__estado', 'raza__tamano'), clave=body['mascota_id'])
        tamano_clave = mascota.raza.tamano.clave

        # RF-W09: Validar que la mascota esté activa
        if 'inactiv' in mascota.estado_mascota.nombre.lower():
            return JsonResponse({'ok': False, 'error': 'No se puede crear una cita para una mascota inactiva.'})

        # RF-W09: Validar que el cliente esté activo
        if 'inactiv' in mascota.cliente.estado.nombre.lower():
            return JsonResponse({'ok': False, 'error': 'No se puede crear una cita para un cliente inactivo.'})

        # RF-W13: Validar que la fecha no sea en el pasado
        from datetime import date
        if fecha < str(date.today()):
            return JsonResponse({'ok': False, 'error': 'No se pueden crear citas con fechas pasadas.'})

        periodo = body.get('indicador_tiempo', 'AM').upper()
        if periodo not in ('AM', 'PM'):
            periodo = 'AM'

        # Validar horario laboral
        error_horario = _validar_horario_laboral(fecha, hora, periodo)
        if error_horario:
            return JsonResponse({'ok': False, 'error': error_horario})

        # RF-W09: Forzar estado = Pendiente siempre
        try:
            estado_obj = EstadoCita.objects.get(nombre__icontains='Pendiente')
        except EstadoCita.DoesNotExist:
            estado_obj = get_object_or_404(EstadoCita, clave=1)

        empleado_id = body.get('empleado_id')
        empleado_obj = get_object_or_404(Empleado, clave=empleado_id) if empleado_id else None

        # Validar conflicto de estilista (hora exacta)
        servicios_data = body.get('servicios', [])
        for s in servicios_data:
            if 'empleado_id' in s:
                err_est = _validar_conflicto_estilista(s['empleado_id'], fecha, hora, periodo)
                if err_est:
                    return JsonResponse({'ok': False, 'error': err_est})

        cita = Cita.objects.create(
            fecha=fecha, hora=hora,
            indicador_tiempo=periodo,
            observaciones=body.get('observaciones', ''),
            condicion_pelo=body.get('condicion_pelo', ''),
            condicion_piel=body.get('condicion_piel', ''),
            mascota=mascota,
            estado_cita=estado_obj,
            empleado=empleado_obj,
            creada_desde_app=False,
        )
        total = 0
        for s in servicios_data:
            servicio = get_object_or_404(Servicio, clave=s['servicio_id'])
            emp = get_object_or_404(Empleado, clave=s['empleado_id']) if 'empleado_id' in s else empleado_obj
            if emp:
                precio = _calcular_precio(servicio.precio, tamano_clave)
                DetalleCita.objects.create(servicio=servicio, cita=cita, empleado=emp, precioaplicado=precio)
                total += precio

        # Enviar correo al cliente
        try:
            cita_fresca = Cita.objects.select_related(
                'mascota__cliente', 'mascota__raza', 'estado_cita', 'empleado'
            ).get(clave=cita.clave)
            correo_enviado = _enviar_correo_cita(cita_fresca)
        except Exception as email_err:
            print(f"[Email] Error al obtener cita fresca: {email_err}")
            correo_enviado = _enviar_correo_cita(cita)

        return JsonResponse({
            'ok': True, 'clave': cita.clave, 'total': total,
            'correo_enviado': correo_enviado,
            'mensaje': 'Cita creada' + (' y correo enviado al cliente.' if correo_enviado else '. (Sin correo registrado)')
        })
    except Exception as e:
        return JsonResponse({'ok': False, 'error': str(e)})

# ═══════════════════════════════════════════════════════════════════════════════
# API HORARIO LABORAL (configuración simple en sesión/JSON)
# ═══════════════════════════════════════════════════════════════════════════════

import os

HORARIO_FILE = os.path.join(os.path.dirname(__file__), 'horario_config.json')

def _get_horario():
    default = {'lunes': {'activo': True, 'inicio': '09:00', 'fin': '18:00'},
               'martes': {'activo': True, 'inicio': '09:00', 'fin': '18:00'},
               'miercoles': {'activo': True, 'inicio': '09:00', 'fin': '18:00'},
               'jueves': {'activo': True, 'inicio': '09:00', 'fin': '18:00'},
               'viernes': {'activo': True, 'inicio': '09:00', 'fin': '18:00'},
               'sabado': {'activo': True, 'inicio': '09:00', 'fin': '15:00'},
               'domingo': {'activo': False, 'inicio': '10:00', 'fin': '14:00'}}
    try:
        if os.path.exists(HORARIO_FILE):
            with open(HORARIO_FILE) as f:
                return json.load(f)
    except:
        pass
    return default

@csrf_exempt
def api_horario(request):
    if request.method == 'GET':
        return JsonResponse({'ok': True, 'horario': _get_horario()})
    elif request.method == 'POST':
        try:
            body = json.loads(request.body)
            with open(HORARIO_FILE, 'w') as f:
                json.dump(body, f)
            return JsonResponse({'ok': True})
        except Exception as e:
            return JsonResponse({'ok': False, 'error': str(e)})
    return JsonResponse({'ok': False})
