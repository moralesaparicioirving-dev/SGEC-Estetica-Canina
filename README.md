# 🐾 Estética Canina — Proyecto Web Unificado

Sistema de gestión para la estética canina con tres módulos web y API REST para la app móvil Flutter.

---

## 📁 Estructura del Proyecto

```
proyecto_final/
├── estetica_canina/          # Configuración Django
│   ├── settings.py
│   ├── urls.py
│   ├── wsgi.py
│   └── asgi.py
├── core/                     # App principal
│   ├── models.py             # Todos los modelos de la BD
│   ├── views.py              # Vistas web + todas las APIs
│   ├── urls.py               # Rutas unificadas
│   ├── admin.py
│   ├── migrations/
│   ├── templates/core/
│   │   ├── index.html              # Login (todos los roles)
│   │   ├── administrativo.html     # Panel Admin/Recepcionista
│   │   ├── gerencia.html           # Panel Gerencia
│   │   ├── estilista_dashboard.html# Panel Estilista
│   │   └── base_dashboard.html     # Base compartida
│   └── static/core/
│       ├── css/style.css
│       └── img/
├── database/
│   ├── estetica_canina_original.sql  # BD original
│   └── actualizar_bd.sql             # Script de migración
├── requirements.txt
└── manage.py
```

---

## 🚀 Instalación

### 1. Instalar dependencias
```bash
pip install -r requirements.txt
```

### 2. Configurar la base de datos
- Abre MySQL/phpMyAdmin
- Importa `database/estetica_canina_original.sql`
- Luego ejecuta `database/actualizar_bd.sql` para agregar la columna nueva

### 3. Configurar credenciales de BD en `estetica_canina/settings.py`
```python
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': 'estetica_canina',   # Sin espacio
        'USER': 'root',
        'PASSWORD': '',              # Tu contraseña MySQL
        'HOST': 'localhost',
        'PORT': '3306',
    }
}
```

### 4. Aplicar migraciones de Django
```bash
python manage.py migrate
```

### 5. Crear superusuario Django (para que el login web funcione)
```bash
python manage.py createsuperuser
```
> **Importante:** El `username` del superusuario debe coincidir con el campo `usuario` en la tabla `empleado`. Ejemplo: si en la BD el empleado tiene `usuario = 'hilda'`, crea el superusuario con username `hilda`.

### 6. Correr el servidor
```bash
# Para desarrollo local:
python manage.py runserver

# Para que Flutter (en celular real) se conecte:
python manage.py runserver 0.0.0.0:8000
```

---

## 👥 Roles y Acceso

| Rol | Cómo se detecta | Vista |
|-----|----------------|-------|
| **Gerencia** | `is_superuser=True` O área del empleado contiene "gerente/gerencia" | `/gerencia/` |
| **Admin/Recepcionista** | `is_staff=True` O área contiene "recepcion/admin" | `/administrativo/` |
| **Estilista** | Cualquier otro empleado | `/estilista/` |

### Flujo del login
1. El usuario entra a `/` y ve el formulario de login
2. Django Auth valida usuario/contraseña
3. Se busca el `Empleado` con ese `usuario` para leer su `puesto → área`
4. Según el área → redirige a la vista correspondiente

---

## 🌐 API REST — Referencia Completa

**URL base:** `http://TU_IP:8000`

Todos los endpoints devuelven JSON con la forma:
```json
{ "ok": true, "data": [...] }
{ "ok": false, "error": "Mensaje de error" }
```

---

### 🔐 Autenticación

#### `POST /api/login/`
Login para la app móvil Flutter.

**Body:**
```json
{ "username": "maria", "password": "1234" }
```
**Respuesta exitosa:**
```json
{
  "ok": true,
  "rol": "estilista",
  "nombre": "Maria García",
  "empleado_id": 3,
  "area": "Estilistas",
  "puesto": "Estilista Senior"
}
```
**Posibles roles:** `gerencia`, `admin`, `estilista`

---

### 📅 Citas

#### `GET /api/citas/`
Lista todas las citas.
- `?q=texto` — filtra por mascota o cliente
- `?pendientes_app=1` — solo citas pendientes creadas desde la app (para el admin)

**Respuesta:**
```json
{
  "ok": true,
  "data": [{
    "clave": 1,
    "fecha": "2025-04-10",
    "hora": "10:00",
    "estado": "Programada",
    "estado_id": 1,
    "mascota_id": 2,
    "mascota_nombre": "Max",
    "tamano_nombre": "Mediano",
    "cliente_nombre": "Ana López",
    "empleado_id": 3,
    "empleado_nombre": "Maria García",
    "servicios": [
      { "servicio_id": 1, "servicio_nombre": "Baño", "precio_aplicado": "120.00" }
    ],
    "total": "120.00",
    "creada_desde_app": false
  }]
}
```

#### `POST /api/citas/`
Crear una cita. Si viene de Flutter, envía `"desde_app": true` — el estado se pondrá automáticamente en "Pendiente" para que el admin la apruebe.

**Body mínimo (desde Flutter):**
```json
{
  "fecha": "2025-04-15",
  "hora": "11:00",
  "mascota_id": 2,
  "observaciones": "El perro es reactivo",
  "desde_app": true
}
```

**Body completo (desde admin web):**
```json
{
  "fecha": "2025-04-15",
  "hora": "11:00",
  "mascota_id": 2,
  "estado_id": 1,
  "empleado_id": 3,
  "observaciones": "Baño completo",
  "condicion_pelo": "Normal",
  "condicion_piel": "Normal",
  "desde_app": false,
  "servicios": [
    { "servicio_id": 1, "empleado_id": 3 }
  ]
}
```

#### `PUT /api/citas/<id>/`
Actualizar una cita (misma estructura que POST).

#### `DELETE /api/citas/<id>/`
Eliminar una cita.

#### `POST /api/citas/<id>/estado/`
Cambiar solo el estado de una cita. Usado por el estilista y por el admin para aprobar/rechazar citas de la app.

```json
{ "estado_id": 2 }
```

#### `GET /api/disponibilidad/?fecha=2025-04-15`
Consulta horarios ocupados en una fecha (para que Flutter evite conflictos al agendar).

```json
{
  "ok": true,
  "fecha": "2025-04-15",
  "horarios_ocupados": [
    { "hora": "10:00", "mascota": "Max", "cliente": "Ana López", "estado": "Programada" }
  ],
  "empleados_ocupados": [
    { "empleado_id": 3, "nombre": "Maria García", "horas_ocupadas": ["10:00"] }
  ]
}
```

---

### 👤 Clientes

| Método | Ruta | Acción |
|--------|------|--------|
| GET | `/api/clientes/` | Listar (acepta `?q=texto`) |
| POST | `/api/clientes/` | Crear |
| GET | `/api/clientes/<id>/` | Detalle |
| PUT | `/api/clientes/<id>/` | Editar |
| DELETE | `/api/clientes/<id>/` | Dar de baja (cambia estado a Inactivo) |

**Body POST/PUT:**
```json
{
  "nombre": "Ana",
  "primerApel": "López",
  "segApel": "Martínez",
  "correo": "ana@email.com",
  "telefono": "6641234567",
  "estado_id": 1
}
```

---

### 🐕 Mascotas

| Método | Ruta | Acción |
|--------|------|--------|
| GET | `/api/mascotas/` | Listar (acepta `?q=` y `?cliente_id=`) |
| POST | `/api/mascotas/` | Crear |
| PUT | `/api/mascotas/<id>/` | Editar |
| DELETE | `/api/mascotas/<id>/` | Dar de baja |

**Body POST/PUT:**
```json
{
  "nombre": "Max",
  "fechaNac": "2020-03-15",
  "peso": "12.5",
  "observaciones": "Alérgico al champú de avena",
  "cliente_id": 1,
  "raza_id": 3,
  "estado_id": 1
}
```

---

### 💳 Pagos

| Método | Ruta | Acción |
|--------|------|--------|
| GET | `/api/pagos/` | Listar |
| POST | `/api/pagos/` | Registrar pago |
| GET | `/api/pagos/monto-cita/<cita_id>/` | Calcular monto de una cita |

**Body POST:**
```json
{
  "cita_id": 5,
  "tipo_pago_id": 1,
  "monto_total": "240.00"
}
```
> Si omites `monto_total`, se calcula automáticamente desde `detalle_cita`.

---

### 🗂️ Catálogos

#### `GET /api/catalogos/`
Devuelve todo lo necesario para poblar selects en la app:
- `razas`, `clientes_activos`, `mascotas_activas`
- `estados_cliente`, `estados_mascota`, `estados_cita`
- `tipos_pago`, `citas_sin_pago`, `estilistas`

#### `GET /api/servicios/`
Lista de servicios con precio base.

#### `GET /api/estilistas/`
Lista de empleados estilistas.

---

### 📊 Gerencia

| Ruta | Descripción |
|------|-------------|
| `GET /api/gerencia/dashboard/` | KPIs: clientes, citas, ingresos, citas pendientes de app |
| `GET /api/gerencia/empleados/` | Lista empleados |
| `POST /api/gerencia/empleados/` | Crear empleado |
| `GET /api/gerencia/empleados/<id>/` | Detalle |
| `PUT /api/gerencia/empleados/<id>/` | Editar |
| `DELETE /api/gerencia/empleados/<id>/` | Eliminar |
| `GET /api/gerencia/catalogos/` | Puestos, áreas, tipos de pago |
| `GET /api/gerencia/reporte/ingresos/` | Reporte de pagos |
| `GET /api/gerencia/reporte/citas/` | Reporte de todas las citas |
| `GET /api/gerencia/reporte/empleados/` | Reporte de empleados con citas atendidas |

---

## 📱 Flujo Cita desde App Móvil

```
[Flutter]                          [Django Backend]                [Admin Web]
   │                                      │                            │
   ├─ POST /api/login/ ──────────────────►│                            │
   │◄── {ok, rol, empleado_id} ──────────┤                            │
   │                                      │                            │
   ├─ GET /api/catalogos/ ───────────────►│                            │
   │◄── {mascotas, razas, servicios} ─────┤                            │
   │                                      │                            │
   ├─ GET /api/disponibilidad/?fecha= ───►│                            │
   │◄── {horarios_ocupados} ──────────────┤                            │
   │                                      │                            │
   ├─ POST /api/citas/                    │                            │
   │   {desde_app:true, mascota_id, ...} ►│                            │
   │◄── {ok, clave, mensaje:"Pendiente"} ─┤                            │
   │                                      │                            │
   │                                      │◄─ GET /api/citas/          │
   │                                      │      ?pendientes_app=1 ────┤
   │                                      │──► {cita con badge "📱"} ──►│
   │                                      │                            │
   │                                      │◄─ POST /api/citas/5/estado/│
   │                                      │      {estado_id: (Confirmar)}│
   │                                      │────────────────────────────►│
   │                                      │                            │
   ├─ GET /api/citas/ ───────────────────►│                            │
   │◄── {estado: "Programada"} ───────────┤                            │
```

---

## ⚙️ Notas Técnicas

- **CORS habilitado** (`CORS_ALLOW_ALL_ORIGINS = True`) para que Flutter se conecte desde cualquier IP/red
- **`USE_TZ = False`** para evitar problemas de zona horaria con MySQL
- **`ALLOWED_HOSTS = ['*']`** para desarrollo; en producción pon solo tu dominio
- El campo `creada_desde_app` es un `BooleanField` que actúa como bandera para que el admin filtre las citas de la app y las apruebe o rechace
- Los precios se calculan automáticamente según el tamaño del perro (pequeño x1, mediano x2, grande x3)
