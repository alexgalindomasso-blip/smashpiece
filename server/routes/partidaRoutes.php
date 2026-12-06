<?php
declare(strict_types=1);

use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Http\Message\ResponseInterface as Response;

/**
 * Info de partida — /smashpiece/partida/*
 * La partida en vivo sigue por WebSocket (/ws).
 */
function registerPartidaRoutes(\Slim\App $app): void
{
    $app->get('/smashpiece/partida/protocolo', function (Request $request, Response $response) {
        return smashpieceJson($response, smashpieceProtocolo());
    });

    $app->get('/smashpiece/partida/constantes', function (Request $request, Response $response) {
        return smashpieceJson($response, smashpieceConstantes());
    });
}
