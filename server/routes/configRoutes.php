<?php
declare(strict_types=1);

use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Http\Message\ResponseInterface as Response;

/** Config para Godot — /smashpiece/config, /plataformas */
function registerConfigRoutes(\Slim\App $app): void
{
    $app->get('/smashpiece/config', function (Request $request, Response $response) {
        $uri = $request->getUri();
        $https = ($uri->getScheme() === 'https');
        $host = $uri->getHost();
        $port = $uri->getPort();
        $hostPort = $host . ($port && !in_array((int)$port, [80, 443], true) ? ':' . $port : '');
        $ws = ($https ? 'wss://' : 'ws://') . $hostPort . '/ws';
        return smashpieceJson($response, smashpieceConfig($ws));
    });

    $app->get('/smashpiece/plataformas', function (Request $request, Response $response) {
        return smashpieceJson($response, smashpiecePlataformas());
    });
}
