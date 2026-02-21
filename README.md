# estetica_canina_m

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# 🐾 Estética Canina — Guía de Instalación y Conexión

## Estructura de archivos que debes tener en XAMPP

```
C:/xampp/htdocs/estetica_canina/
│
├── index.html              ← Login (ya conectado a la API)
├── administrativo.php      ← Panel admin (protegido por sesión)
├── style.css               ← Tu hoja de estilos (la misma que ya tienes)
├── app.js                  ← Tu JS de animaciones (el mismo que ya tienes)
│
├── config/
│   └── conexion.php        ← ⚙️ Configuración de la BD
│
├── api/
│   ├── login.php           ← POST: autenticar empleado
│   ├── logout.php          ← GET:  cerrar sesión
│   └── clientes.php        ← CRUD completo de clientes
│
└── migracion_estado_cliente.sql  ← Ejecutar UNA vez en phpMyAdmin
```

---

## PASOS DE INSTALACIÓN

### 1. Copia los archivos
Coloca todos los archivos dentro de:
```
C:\xampp\htdocs\estetica_canina\
```

### 2. Importa la base de datos
- Abre `http://localhost/phpmyadmin`
- Crea la base de datos llamada **`estetica canina`** (con espacio)
- Importa tu archivo `estetica_canina.sql`

### 3. Ejecuta la migración
En phpMyAdmin → pestaña **SQL**, pega y ejecuta:
```sql
ALTER TABLE `cliente`
  ADD COLUMN `estado` VARCHAR(10) NOT NULL DEFAULT 'Activo'
  AFTER `correo`;
```
*(Solo se hace una vez. Agrega la columna de estado Activo/Inactivo)*

### 4. Verifica la conexión
Abre `config/conexion.php` y confirma que los datos coincidan:
```php
define('DB_HOST', 'localhost');
define('DB_USER', 'root');   // tu usuario MySQL
define('DB_PASS', '');       // tu contraseña (vacía en XAMPP por defecto)
define('DB_NAME', 'estetica canina');
```

### 5. Prueba el login
- Accede a `http://localhost/estetica_canina/`
- **Usuario:** `MariaT`
- **Contraseña:** `MT090222`

---

## CÓMO FUNCIONA LA CONEXIÓN

```
NAVEGADOR (JS)  ──fetch──►  api/login.php  ──mysqli──►  MySQL
                                  │
                           Crea $_SESSION
                                  │
                           Redirige a ──►  administrativo.php
                                                │
                                         Carga clientes ──►  api/clientes.php
                                                                    │
                                                             SELECT / INSERT
                                                             UPDATE / DELETE
```

### Login (api/login.php)
- Recibe `{ usuario, clave }` en JSON
- Busca el empleado con JOIN a `puesto` y `area`
- Acepta contraseñas en **texto plano** (como `MT090222`) y también **hash bcrypt**
- Crea la sesión PHP y devuelve los datos del empleado

### CRUD Clientes (api/clientes.php)
| Método | Acción |
|--------|--------|
| GET    | Listar todos con teléfono y conteo de mascotas |
| POST   | Crear cliente + insertar teléfono |
| PUT    | Actualizar datos + actualizar teléfono |
| DELETE | Cambiar estado a "Inactivo" (baja lógica) |

---

## SEGURIDAD IMPLEMENTADA
- ✅ Prepared statements (protección contra SQL Injection)
- ✅ Sesiones PHP (solo empleados logueados acceden al panel)
- ✅ Transacciones en INSERT/UPDATE (datos íntegros)
- ✅ Baja lógica (no se borran clientes de la BD)

---

## PRÓXIMOS PASOS SUGERIDOS
- Hashear las contraseñas con `password_hash()` al crear empleados nuevos
- Agregar CRUD de Mascotas, Citas y Servicios con el mismo patrón
- Implementar roles: el Gerente ve todo, la Recepcionista solo clientes/citas
