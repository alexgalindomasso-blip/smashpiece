<?php
declare(strict_types=1);

/**
 * Router para el servidor embebido de PHP (dev HTTP Slim).
 *
 * Uso:
 *   php -S 0.0.0.0:8080 server/router_dev.php
 *
 * Nota: este modo NO abre WebSockets ni simula partidas.
 * Para jugar: PORT=8080 php server/server.php
 */

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$file = dirname(__DIR__) . $path;
if ($path !== '/' && is_file($file)) {
    return false;
}

$_SERVER['SCRIPT_NAME'] = '/';
require __DIR__ . '/index.php';
