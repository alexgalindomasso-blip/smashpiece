<?php
declare(strict_types=1);

use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Http\Message\ResponseInterface as Response;

/** Rutas de salud — /smashpiece/salud y compat /healthz */
function registerSaludRoutes(\Slim\App $app): void
{
    $app->get('/smashpiece/salud', function (Request $request, Response $response) {
        return smashpieceJson($response, smashpieceSalud());
    });

    $app->get('/healthz', function (Request $request, Response $response) {
        return smashpieceJson($response, smashpieceSalud());
    });
}
