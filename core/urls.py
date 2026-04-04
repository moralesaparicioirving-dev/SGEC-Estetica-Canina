from django.urls import path
from . import views

urlpatterns = [
    # ── AUTH ──────────────────────────────────────────────────────────────────
    path('', views.login_view, name='login'),
    path('logout/', views.logout_view, name='logout'),

    # ── VISTAS WEB ────────────────────────────────────────────────────────────
    path('administrativo/', views.administrativo, name='administrativo'),
    path('gerencia/', views.gerencia, name='gerencia'),
    path('estilista/', views.estilista_view, name='estilista_dashboard'),

    # ── API CLIENTES ──────────────────────────────────────────────────────────
    path('api/clientes/',          views.api_clientes,        name='api_clientes'),
    path('api/clientes',           views.api_clientes,        name='api_clientes_ns'),
    path('api/clientes/<int:pk>/', views.api_cliente_detalle, name='api_cliente_detalle'),
    path('api/clientes/<int:pk>',  views.api_cliente_detalle, name='api_cliente_detalle_ns'),

    # ── API MASCOTAS ──────────────────────────────────────────────────────────
    path('api/mascotas/',          views.api_mascotas,        name='api_mascotas'),
    path('api/mascotas',           views.api_mascotas,        name='api_mascotas_ns'),
    path('api/mascotas/<int:pk>/', views.api_mascota_detalle, name='api_mascota_detalle'),
    path('api/mascotas/<int:pk>',  views.api_mascota_detalle, name='api_mascota_detalle_ns'),

    # ── API CITAS ─────────────────────────────────────────────────────────────
    path('api/citas/',                      views.api_citas,                  name='api_citas'),
    path('api/citas',                       views.api_citas,                  name='api_citas_ns'),
    path('api/citas/<int:pk>/',             views.api_cita_detalle,           name='api_cita_detalle'),
    path('api/citas/<int:pk>',              views.api_cita_detalle,           name='api_cita_detalle_ns'),
    path('api/citas/<int:pk>/estado/',      views.api_actualizar_estado_cita, name='api_actualizar_estado_cita'),
    path('api/citas/<int:pk>/estado',       views.api_actualizar_estado_cita, name='api_actualizar_estado_cita_ns'),
    path('api/disponibilidad/',             views.api_disponibilidad,         name='api_disponibilidad'),
    path('api/disponibilidad',              views.api_disponibilidad,         name='api_disponibilidad_ns'),

    # ── API PAGOS ─────────────────────────────────────────────────────────────
    path('api/pagos/',                        views.api_pagos,           name='api_pagos'),
    path('api/pagos',                         views.api_pagos,           name='api_pagos_ns'),
    path('api/pagos/monto-cita/<int:cita_id>/', views.api_pago_monto_cita, name='api_pago_monto_cita'),
    path('api/pagos/monto-cita/<int:cita_id>',  views.api_pago_monto_cita, name='api_pago_monto_cita_ns'),

    # ── API CATÁLOGOS / SERVICIOS / ESTILISTAS ────────────────────────────────
    path('api/servicios/',   views.api_servicios,  name='api_servicios'),
    path('api/servicios',    views.api_servicios,  name='api_servicios_ns'),
    path('api/estilistas/',  views.api_estilistas, name='api_estilistas'),
    path('api/estilistas',   views.api_estilistas, name='api_estilistas_ns'),
    path('api/catalogos/',   views.api_catalogos,  name='api_catalogos'),
    path('api/catalogos',    views.api_catalogos,  name='api_catalogos_ns'),

    # ── API GERENCIA ──────────────────────────────────────────────────────────
    path('api/gerencia/dashboard/',            views.api_gerencia_dashboard,     name='api_gerencia_dashboard'),
    path('api/gerencia/dashboard',             views.api_gerencia_dashboard,     name='api_gerencia_dashboard_ns'),
    path('api/gerencia/empleados/',            views.api_ger_empleados,          name='api_ger_empleados'),
    path('api/gerencia/empleados',             views.api_ger_empleados,          name='api_ger_empleados_ns'),
    path('api/gerencia/empleados/<int:pk>/',   views.api_ger_empleado_detalle,   name='api_ger_empleado_detalle'),
    path('api/gerencia/empleados/<int:pk>',    views.api_ger_empleado_detalle,   name='api_ger_empleado_detalle_ns'),
    path('api/gerencia/catalogos/',            views.api_ger_catalogos,          name='api_ger_catalogos'),
    path('api/gerencia/catalogos',             views.api_ger_catalogos,          name='api_ger_catalogos_ns'),
    path('api/gerencia/reporte/ingresos/',     views.api_ger_reporte_ingresos,   name='api_ger_reporte_ingresos'),
    path('api/gerencia/reporte/ingresos',      views.api_ger_reporte_ingresos,   name='api_ger_reporte_ingresos_ns'),
    path('api/gerencia/reporte/citas/',        views.api_ger_reporte_citas,      name='api_ger_reporte_citas'),
    path('api/gerencia/reporte/citas',         views.api_ger_reporte_citas,      name='api_ger_reporte_citas_ns'),
    path('api/gerencia/reporte/empleados/',    views.api_ger_reporte_empleados,  name='api_ger_reporte_empleados'),
    path('api/gerencia/reporte/empleados',     views.api_ger_reporte_empleados,  name='api_ger_reporte_empleados_ns'),

    # ── API MÓVIL (Flutter) — Auth ────────────────────────────────────────────
    path('api/login/', views.api_login, name='api_login'),
    path('api/login', views.api_login, name='api_login_ns'),
    
    # NUEVAS RUTAS PARA EL LOGIN DE CLIENTES
    path('api/login/cliente/', views.api_login_cliente, name='api_login_cliente'),
    path('api/login/cliente', views.api_login_cliente, name='api_login_cliente_ns'),

    # ── API ESTILISTA (Web + Móvil) ───────────────────────────────────────────
    path('api/citas/<int:pk>/detalle/',  views.api_cita_get, name='api_cita_get'),
    path('api/citas/<int:pk>/detalle',   views.api_cita_get, name='api_cita_get_ns'),

    path('api/estilista/citas/',         views.api_estilista_citas,             name='api_estilista_citas'),
    path('api/estilista/citas',          views.api_estilista_citas,             name='api_estilista_citas_ns'),
    path('api/estilista/jornada/',       views.api_estilista_jornada,           name='api_estilista_jornada'),
    path('api/estilista/jornada',        views.api_estilista_jornada,           name='api_estilista_jornada_ns'),
    path('api/estilista/notificaciones/', views.api_estilista_notificaciones,   name='api_estilista_notificaciones'),
    path('api/estilista/notificaciones',  views.api_estilista_notificaciones,   name='api_estilista_notificaciones_ns'),

    path('api/estilista/mascotas/<int:mascota_id>/historial/',
         views.api_estilista_mascota_historial, name='api_estilista_mascota_historial'),
    path('api/estilista/mascotas/<int:mascota_id>/historial',
         views.api_estilista_mascota_historial, name='api_estilista_mascota_historial_ns'),

    path('api/estilista/mascotas/<int:pk>/',
         views.api_estilista_actualizar_mascota, name='api_estilista_actualizar_mascota'),
    path('api/estilista/mascotas/<int:pk>',
         views.api_estilista_actualizar_mascota, name='api_estilista_actualizar_mascota_ns'),

    # ── API SERVICIOS CRUD (Gerencia) ──────────────────────────────────────────
    path('api/gerencia/servicios/',          views.api_ger_servicios,        name='api_ger_servicios'),
    path('api/gerencia/servicios',           views.api_ger_servicios,        name='api_ger_servicios_ns'),
    path('api/gerencia/servicios/<int:pk>/', views.api_ger_servicio_detalle, name='api_ger_servicio_detalle'),
    path('api/gerencia/servicios/<int:pk>',  views.api_ger_servicio_detalle, name='api_ger_servicio_detalle_ns'),

    # ── API CITA CON CORREO ────────────────────────────────────────────────────
    path('api/admin/citas/',  views.api_crear_cita_con_correo, name='api_crear_cita_con_correo'),
    path('api/admin/citas',   views.api_crear_cita_con_correo, name='api_crear_cita_con_correo_ns'),

    # ── API HORARIO LABORAL ────────────────────────────────────────────────────
    path('api/gerencia/horario/',  views.api_horario, name='api_horario'),
    path('api/gerencia/horario',   views.api_horario, name='api_horario_ns'),

    # ── API CLIENTES / MASCOTAS CRUD (Gerencia) ────────────────────────────────
    path('api/gerencia/clientes/',          views.api_clientes,        name='api_ger_clientes'),
    path('api/gerencia/clientes/<int:pk>/', views.api_cliente_detalle, name='api_ger_cliente_detalle'),
    path('api/gerencia/mascotas/',          views.api_mascotas,        name='api_ger_mascotas'),
    path('api/gerencia/mascotas/<int:pk>/', views.api_mascota_detalle, name='api_ger_mascota_detalle'),
    path('api/gerencia/citas/',             views.api_citas,           name='api_ger_citas'),
    path('api/gerencia/citas/<int:pk>/',    views.api_cita_detalle,    name='api_ger_cita_detalle'),
    path('api/gerencia/citas/<int:pk>/estado/', views.api_actualizar_estado_cita, name='api_ger_estado_cita'),
]
