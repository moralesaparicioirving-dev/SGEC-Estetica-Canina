<?php
// ============================================================
//  api/login.php  —  Autenticación de empleados
//  POST { usuario, clave }
//  Devuelve JSON { ok, mensaje, empleado? }
// ============================================================

session_start();
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST');

require_once '../config/conexion.php';

// Solo aceptar POST
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['ok' => false, 'mensaje' => 'Método no permitido']);
    exit;
}

// Leer body JSON
$body    = json_decode(file_get_contents('php://input'), true);
$usuario = trim($body['usuario'] ?? '');
$clave   = trim($body['clave']   ?? '');

if ($usuario === '' || $clave === '') {
    echo json_encode(['ok' => false, 'mensaje' => 'Usuario y contraseña son requeridos']);
    exit;
}

$conn = conectar();

// Buscar empleado por usuario
$stmt = $conn->prepare("
    SELECT e.clave, e.nombre, e.primerApel, e.segApel, e.usuario, e.claveAcceso,
           p.nombre AS puesto, a.nombre AS area
    FROM   empleado e
    JOIN   puesto   p ON p.clave = e.puesto
    JOIN   area     a ON a.clave = p.area
    WHERE  e.usuario = ?
    LIMIT 1
");
$stmt->bind_param('s', $usuario);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows === 0) {
    echo json_encode(['ok' => false, 'mensaje' => 'Usuario o contraseña incorrectos']);
    $stmt->close(); $conn->close();
    exit;
}

$emp = $result->fetch_assoc();

// ─── Verificar contraseña ────────────────────────────────────
// Soporta tanto contraseñas en texto plano (legacy) como hash bcrypt
$claveOk = false;
if (password_verify($clave, $emp['claveAcceso'])) {
    $claveOk = true;          // hash bcrypt
} elseif ($clave === $emp['claveAcceso']) {
    $claveOk = true;          // texto plano (legado – la BD tiene 'MT090222')
}

if (!$claveOk) {
    echo json_encode(['ok' => false, 'mensaje' => 'Usuario o contraseña incorrectos']);
    $stmt->close(); $conn->close();
    exit;
}

// Crear sesión
$_SESSION['empleado_id']   = $emp['clave'];
$_SESSION['empleado_nom']  = $emp['nombre'] . ' ' . $emp['primerApel'];
$_SESSION['empleado_area'] = $emp['area'];
$_SESSION['puesto']        = $emp['puesto'];

echo json_encode([
    'ok'      => true,
    'mensaje' => 'Acceso correcto',
    'empleado' => [
        'id'     => $emp['clave'],
        'nombre' => $emp['nombre'] . ' ' . $emp['primerApel'],
        'puesto' => $emp['puesto'],
        'area'   => $emp['area'],
    ]
]);

$stmt->close();
$conn->close();
