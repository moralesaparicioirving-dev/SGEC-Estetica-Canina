<?php
// api/logout.php — Cierra la sesión del empleado
session_start();
session_destroy();
header('Content-Type: application/json');
echo json_encode(['ok' => true, 'mensaje' => 'Sesión cerrada']);
