<?php
// ============================================================
//  api/clientes.php  —  CRUD completo de clientes
//
//  GET    /api/clientes.php              → listar todos
//  POST   /api/clientes.php              → crear
//  PUT    /api/clientes.php?id=X         → actualizar
//  DELETE /api/clientes.php?id=X         → dar de baja (estado)
// ============================================================

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') { http_response_code(204); exit; }

require_once '../config/conexion.php';

$conn   = conectar();
$method = $_SERVER['REQUEST_METHOD'];
$id     = isset($_GET['id']) ? (int)$_GET['id'] : 0;

// ─── HELPER: respuesta JSON ──────────────────────────────────
function resp(bool $ok, string $msg, $data = null): void {
    $r = ['ok' => $ok, 'mensaje' => $msg];
    if ($data !== null) $r['data'] = $data;
    echo json_encode($r, JSON_UNESCAPED_UNICODE);
}

// ════════════════════════════════════════════════════════════
//  GET — Listar clientes con su teléfono y cantidad de mascotas
// ════════════════════════════════════════════════════════════
if ($method === 'GET') {

    $sql = "
        SELECT  c.clave, c.nombre, c.primerApel, c.segApel, c.correo,
        COALESCE(tc.Telefono, '') AS telefono,
        COUNT(DISTINCT m.clave)  AS total_mascotas,
        ec.nombre                AS estado,        -- viene del JOIN
        c.estado                 AS estado_id      -- para el SELECT del modal
        FROM    cliente c
        LEFT JOIN telefono_cliente tc ON tc.cliente = c.clave
        LEFT JOIN mascota           m  ON m.cliente  = c.clave
        JOIN     estado_cliente    ec ON ec.clave   = c.estado
        GROUP BY c.clave, tc.Telefono, ec.nombre
    ";

    $res  = $conn->query($sql);
    $rows = [];
    while ($row = $res->fetch_assoc()) {
        $rows[] = $row;
    }
    resp(true, 'ok', $rows);
    $conn->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  POST — Crear cliente
// ════════════════════════════════════════════════════════════
if ($method === 'POST') {
    $body     = json_decode(file_get_contents('php://input'), true);
    $nombre   = trim($body['nombre']     ?? '');
    $apel1    = trim($body['primerApel'] ?? '');
    $apel2    = trim($body['segApel']    ?? '');
    $correo   = trim($body['correo']     ?? '');
    $telefono = trim($body['telefono']   ?? '');
    $estado   = trim($body['estado']     ?? 'Activo');

    if ($nombre === '' || $apel1 === '' || $correo === '') {
        resp(false, 'Nombre, primer apellido y correo son requeridos');
        exit;
    }

    // Verificar correo duplicado
    $chk = $conn->prepare("SELECT clave FROM cliente WHERE correo = ?");
    $chk->bind_param('s', $correo);
    $chk->execute();
    if ($chk->get_result()->num_rows > 0) {
        resp(false, 'El correo ya está registrado');
        $chk->close(); $conn->close(); exit;
    }
    $chk->close();

    $conn->begin_transaction();
    try {
        // Obtener clave del estado
        $stmtEstado = $conn->prepare("SELECT clave FROM estado_cliente WHERE nombre = ?");
        $stmtEstado->bind_param('s', $estado);
        $stmtEstado->execute();
        $resEstado = $stmtEstado->get_result()->fetch_assoc();
        $stmtEstado->close();

        if (!$resEstado) {
            resp(false, 'Estado no válido');
            $conn->close(); exit;
        }
        $estadoId = $resEstado['clave'];

        // Insertar cliente
        $ins = $conn->prepare("
            INSERT INTO cliente (nombre, primerApel, segApel, correo, estado)
            VALUES (?, ?, ?, ?, ?)
        ");
        $ins->bind_param('ssssi', $nombre, $apel1, $apel2, $correo, $estadoId);
        $ins->execute();
        $nuevoId = $conn->insert_id;
        $ins->close();

        // Insertar teléfono si viene
        if ($telefono !== '') {
            $insTel = $conn->prepare("
                INSERT INTO telefono_cliente (Telefono, cliente) VALUES (?, ?)
            ");
            $insTel->bind_param('si', $telefono, $nuevoId);
            $insTel->execute();
            $insTel->close();
        }

        $conn->commit();
        resp(true, 'Cliente registrado correctamente', ['id' => $nuevoId]);
    } catch (Exception $e) {
        $conn->rollback();
        resp(false, 'Error al registrar: ' . $e->getMessage());
    }

    $conn->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  PUT — Actualizar cliente
// ════════════════════════════════════════════════════════════
if ($method === 'PUT') {
    if ($id <= 0) { resp(false, 'ID inválido'); exit; }

    $body     = json_decode(file_get_contents('php://input'), true);
    $nombre   = trim($body['nombre']    ?? '');
    $apel1    = trim($body['primerApel'] ?? '');
    $apel2    = trim($body['segApel']    ?? '');
    $correo   = trim($body['correo']    ?? '');
    $telefono = trim($body['telefono']  ?? '');

    if ($nombre === '' || $apel1 === '' || $correo === '') {
        resp(false, 'Nombre, primer apellido y correo son requeridos');
        exit;
    }

    $conn->begin_transaction();
    try {
        $upd = $conn->prepare("
            UPDATE cliente SET nombre=?, primerApel=?, segApel=?, correo=?
            WHERE clave=?
        ");
        $upd->bind_param('ssssi', $nombre, $apel1, $apel2, $correo, $id);
        $upd->execute();
        $upd->close();

        // Actualizar teléfono: borrar el anterior e insertar
        $del = $conn->prepare("DELETE FROM telefono_cliente WHERE cliente=?");
        $del->bind_param('i', $id);
        $del->execute();
        $del->close();

        if ($telefono !== '') {
            $insTel = $conn->prepare("
                INSERT INTO telefono_cliente (Telefono, cliente) VALUES (?, ?)
            ");
            $insTel->bind_param('si', $telefono, $id);
            $insTel->execute();
            $insTel->close();
        }

        $conn->commit();
        resp(true, 'Cliente actualizado correctamente');
    } catch (Exception $e) {
        $conn->rollback();
        resp(false, 'Error al actualizar: ' . $e->getMessage());
    }

    $conn->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  DELETE — Dar de baja (cambio de estado, no eliminación física)
// ════════════════════════════════════════════════════════════
if ($method === 'DELETE') {
    if ($id <= 0) { resp(false, 'ID inválido'); exit; }

    $stmt = $conn->prepare("
        UPDATE cliente 
        SET estado = (SELECT clave FROM estado_cliente WHERE nombre = 'Inactivo')
        WHERE clave = ?
    ");
    $stmt->bind_param('i', $id);
    $stmt->execute();
    $stmt->close();

    resp(true, 'Cliente dado de baja correctamente');
    $conn->close();
    exit;
}

resp(false, 'Método no soportado');
$conn->close();
