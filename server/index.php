<?php
declare(strict_types=1);

/**
 * Smashpiece API — entrypoint Slim 3 (como rs/index_styleonline.php).
 *
 * Helpers:   server/helpers.php
 * Bootstrap: server/bootstrap.php
 * Salud:     server/routes/saludRoutes.php      (/smashpiece/salud, /healthz)
 * Config:    server/routes/configRoutes.php     (/smashpiece/config, /plataformas)
 * Partida:   server/routes/partidaRoutes.php    (/smashpiece/partida/*)
 * Estáticos: server/routes/estaticosRoutes.php  (/, /game/*, public/)
 *
 * Dev HTTP (sin WS):
 *   php -S 0.0.0.0:8080 server/router_dev.php
 *
 * Juego completo (HTTP + WebSocket + simulación 30 Hz):
 *   PORT=8080 php server/server.php
 */

require dirname(__DIR__) . '/vendor/autoload.php';
require __DIR__ . '/helpers.php';
require __DIR__ . '/bootstrap.php';

$app = new \Slim\App([
    'settings' => [
        'displayErrorDetails' => true,
        'addContentLengthHeader' => false,
    ],
]);

require __DIR__ . '/routes/saludRoutes.php';
require __DIR__ . '/routes/configRoutes.php';
require __DIR__ . '/routes/partidaRoutes.php';
require __DIR__ . '/routes/estaticosRoutes.php';

registerSaludRoutes($app);
registerConfigRoutes($app);
registerPartidaRoutes($app);
registerEstaticosRoutes($app);

$app->run();
