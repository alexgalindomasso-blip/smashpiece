<?php
declare(strict_types=1);

/**
 * Worker de juego (HTTP + WebSocket + simulación 30 Hz).
 *
 * Arranque: PORT=8080 php server/server.php
 *
 * API Slim (sin WS): php -S 0.0.0.0:8080 server/router_dev.php
 * Rutas: /smashpiece/salud, /smashpiece/config, /smashpiece/partida/*
 *
 * Ver cargador.php y routes/ para el mapa de ficheros.
 */

require __DIR__ . '/cargador.php';

// -----------------------------------------------------------------------------
// Arranque
// -----------------------------------------------------------------------------

$puerto = (int)(getenv('PORT') ?: 8080);
$servidor = stream_socket_server("tcp://0.0.0.0:$puerto", $errno, $error);
if (!$servidor) {
    fwrite(STDERR, "No se puede escuchar: $error\n");
    exit(1);
}
stream_set_blocking($servidor, false);

/** @var array<int, array> Clientes indexados por (int)socket */
$clientes = [];
/** @var array<string, array> Salas indexadas por código de 5 caracteres */
$salas = [];
$proximoTick = microtime(true);

$raiz = dirname(__DIR__);
$raizWorkspace = is_dir(dirname($raiz, 2) . '/artifacts/grand-line') ? dirname($raiz, 2) : $raiz;
$artefactos = $raizWorkspace . '/generated-artifacts';

fwrite(STDOUT, "Grand Line Clash: servidor PHP autoritativo en :$puerto (30 Hz)\n");

// -----------------------------------------------------------------------------
// Bucle principal
// -----------------------------------------------------------------------------

while (true) {
    $lectura = [$servidor];
    $escritura = [];
    foreach ($clientes as $c) {
        if (!$c['close']) {
            $lectura[] = $c['socket'];
        }
        if ($c['out'] !== '' || is_resource($c['file'])) {
            $escritura[] = $c['socket'];
        }
    }

    $excepto = null;
    @stream_select($lectura, $escritura, $excepto, 0, 5000);

    foreach ($lectura as $socket) {
        if ($socket === $servidor) {
            aceptarConexiones($servidor);
            continue;
        }
        leerCliente((int)$socket, $socket);
    }

    foreach ($escritura as $socket) {
        escribirCliente((int)$socket, $socket);
    }

    $ahora = microtime(true);
    if ($ahora >= $proximoTick) {
        // No recuperar ticks atrasados sin límite tras una suspensión.
        $proximoTick = max($proximoTick + 1 / Simulacion::HZ, $ahora - 0.05);
        avanzarSimulacion($ahora);
    }
}
