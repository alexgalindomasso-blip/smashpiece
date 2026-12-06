<?php
declare(strict_types=1);

/**
 * Carga del worker de juego (HTTP + WS + simulación).
 *
 * Slim API: index.php + bootstrap.php + helpers.php + routes/
 * Worker:   server.php → este cargador → red/ + partida/
 */

require_once __DIR__ . '/partida/Simulacion.php';
require_once __DIR__ . '/helpers.php';
require __DIR__ . '/red/websocket.php';
require __DIR__ . '/red/http.php';
require __DIR__ . '/red/clientes.php';
require __DIR__ . '/partida/salas.php';
require __DIR__ . '/partida/mensajes.php';
require __DIR__ . '/partida/tick.php';
