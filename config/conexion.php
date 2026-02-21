<?php
// ============================================================
//  CONFIGURACIÓN DE CONEXIÓN A LA BASE DE DATOS
//  Cambia los valores según tu entorno (XAMPP / servidor)
// ============================================================

define('DB_HOST', 'localhost');
define('DB_USER', 'root');          // Tu usuario de MySQL
define('DB_PASS', '');              // Tu contraseña de MySQL
define('DB_NAME', 'estetica canina');

function conectar(): mysqli {
    $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
    if ($conn->connect_error) {
        http_response_code(500);
        die(json_encode([
            'ok'      => false,
            'mensaje' => 'Error de conexión: ' . $conn->connect_error
        ]));
    }
    $conn->set_charset('utf8mb4');
    return $conn;
}
