<?php
declare(strict_types=1);

/**
 * Bootstrap Smashpiece API (estilo styleonline/bootstrap.php).
 * CORS ligero + dominio. Requiere helpers.php cargado antes.
 */

if (isset($_SERVER['HTTP_ORIGIN'])) {
    $origin = $_SERVER['HTTP_ORIGIN'];
    if (preg_match('#^https?://(localhost|127\.0\.0\.1)(:\d+)?$#', $origin)) {
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Vary: Origin');
        header('Access-Control-Allow-Credentials: true');
    }
}

header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Origin, Content-Type, Accept, Authorization');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

date_default_timezone_set('Europe/Madrid');

require_once __DIR__ . '/partida/Simulacion.php';
