# 🐾 SGEC — Sistema de Gestión para Estética Canina

Sistema integral de gestión de citas, clientes y servicios para una estética canina.  
Desarrollado con arquitectura cliente-servidor: plataforma **web en Django** y **aplicación móvil en Flutter**, comunicadas mediante una **API REST**.

---

## 📋 Descripción

El SGEC permite administrar de forma centralizada los procesos operativos de una estética canina, incluyendo el control de citas, gestión de empleados, roles de acceso y reportes por área. Cuenta con tres perfiles de usuario con vistas y permisos diferenciados.

---

## 🛠️ Tecnologías utilizadas

| Capa | Tecnología |
|------|-----------|
| Backend | Python 3, Django |
| Base de datos | MySQL |
| Frontend web | HTML5, CSS3, JavaScript |
| App móvil | Flutter (Dart) |
| API | Django REST (JSON) |
| Control de versiones | Git / GitHub |
| Herramientas | VS Code, Android Studio, phpMyAdmin |

---

## 📁 Estructura del proyecto

```
proyecto_final/
├── estetica_canina/          # Configuración principal Django
│   ├── settings.py
│   ├── urls.py
│   ├── wsgi.py
│   └── asgi.py
├── core/                     # App principal
│   ├── models.py             # Modelos de base de datos
│   ├── views.py              # Vistas web + endpoints API REST
│   ├── urls.py               # Rutas unificadas
│   ├── admin.py
│   ├── migrations/
│   └── templates/core/
│       ├── index.html        # Login (todos los roles)
│       ├── administrativo.html   # Panel Admin / Recepcionista
│       ├── gerencia.html         # Panel Gerencia
│       ├── estilista_dashboard.html  # Panel Estilista
│       └── base_dashboard.html   # Plantilla base compartida
├── staticfiles/
│   └── core/
│       ├── css/style.css
│       └── img/
├── database/
│   ├── estetica_canina_original.sql  # BD original
│   └── actualizar_bd.sql             # Script de migración
├── requirements.txt
└── manage.py
```

---

## 👥 Roles y acceso

| Rol | Cómo se detecta | Vista |
|-----|----------------|-------|
| Gerencia | `is_superuser=True` o área contiene "gerente/gerencia" | `/gerencia/` |
| Admin / Recepcionista | `is_staff=True` o área contiene "recepcion/admin" | `/administrativo/` |
| Estilista | Cualquier otro empleado registrado | `/estilista/` |

### Flujo de login
1. El usuario accede a `/` y ve el formulario de login
2. Django Auth valida usuario y contraseña
3. Se busca el empleado con ese `usuario` en la tabla `empleado`
4. Se redirige automáticamente según su rol y área

---

## 🌐 API REST — Referencia

**URL base:** `http://TU_IP:8000`

Todos los endpoints devuelven JSON con la forma:
```json
{ "ok": true, "data": [...] }
{ "ok": false, "error": "Mensaje de error" }
```

### 🔐 Autenticación
```
POST /api/login/
```
```json
// Body
{ "username": "maria", "password": "1234" }

// Respuesta exitosa
{
  "ok": true,
  "rol": "estilista",
  "nombre": "Maria García",
  "empleado_id": 3,
  "area": "Estilistas",
  "puesto": "Estilista Senior"
}
```
**Roles posibles:** `gerencia`, `admin`, `estilista`

---

## 📱 Ramas del repositorio

| Rama | Contenido |
|------|-----------|
| `master` | Plataforma web completa (Django + HTML/CSS/JS) |
| `version_1` | Versión inicial del sistema |
| `conexion-api` | Desarrollo de endpoints API REST |
| `conexion-api-django` | Integración API con Django |
| `front-movil` | Interfaz móvil Flutter |
| `main` | Rama de integración general |

---

## 🚀 Instalación y configuración

### Requisitos previos
- Python 3.10+
- MySQL 8+
- pip
- Git

### 1. Clonar el repositorio
```bash
git clone https://github.com/moralesaparicioirving-dev/SGEC-Estetica-Canina.git
cd SGEC-Estetica-Canina
```

### 2. Instalar dependencias
```bash
pip install -r requirements.txt
```

### 3. Configurar la base de datos
- Abre MySQL / phpMyAdmin
- Importa `database/estetica_canina_original.sql`
- Ejecuta `database/actualizar_bd.sql` para aplicar la migración

### 4. Configurar credenciales en `estetica_canina/settings.py`
```python
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': 'estetica_canina',
        'USER': 'root',
        'PASSWORD': '',        # Tu contraseña MySQL
        'HOST': 'localhost',
        'PORT': '3306',
    }
}
```

### 5. Aplicar migraciones
```bash
python manage.py migrate
```

### 6. Crear superusuario
```bash
python manage.py createsuperuser
```
> El `username` debe coincidir con el campo `usuario` del empleado en la BD.

### 7. Correr el servidor
```bash
# Desarrollo local
python manage.py runserver

# Para conectar Flutter desde celular real (misma red Wi-Fi)
python manage.py runserver 0.0.0.0:8000
```

---

## 📸 Capturas de pantalla

> *Próximamente — capturas del panel web y la app móvil.*

---

## 👨‍💻 Autor

**Irving de Jesús Morales Aparicio**  
Técnico en Programación | Estudiante de T.S.U. en Desarrollo de Software Multiplataforma  
Universidad Tecnológica de Tijuana  

[![GitHub](https://img.shields.io/badge/GitHub-moralesaparicioirving--dev-181717?logo=github)](https://github.com/moralesaparicioirving-dev)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Perfil-0077B5?logo=linkedin)](https://linkedin.com/in/TU_PERFIL)

---

## 🤝 Colaboradores

Proyecto académico desarrollado en equipo — Universidad Tecnológica de Tijuana, 2024.

---

*Proyecto académico integrador — T.S.U. Desarrollo de Software Multiplataforma, UTT 2024*
