<?php
declare(strict_types=1);

use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Http\Message\ResponseInterface as Response;

/**
 * Lanzador HTML y export Web — /, /game/*, /download/source.zip, estáticos public/
 * Registrar DESPUÉS de las rutas /smashpiece/* para no capturarlas.
 */
function registerEstaticosRoutes(\Slim\App $app): void
{
    $servir = function (Request $request, Response $response, string $url) {
        $raizRepo = dirname(__DIR__, 2);
        $artefactos = $raizRepo . '/generated-artifacts';

        $info = smashpieceResolverEstatico($url, $raizRepo, $artefactos);
        if ($info === null) {
            $response->getBody()->write('Not found');
            return $response->withStatus(404)->withHeader('Content-Type', 'text/plain; charset=utf-8');
        }

        $body = file_get_contents($info['path']);
        $response->getBody()->write($body === false ? '' : $body);
        $response = $response
            ->withHeader('Content-Type', $info['mime'])
            ->withHeader('Cache-Control', $info['cache'])
            ->withHeader('X-Content-Type-Options', 'nosniff');
        if ($info['download']) {
            $response = $response->withHeader(
                'Content-Disposition',
                'attachment; filename="grand-line-clash-source.zip"'
            );
        }
        return $response;
    };

    $app->get('/', function (Request $request, Response $response) use ($servir) {
        return $servir($request, $response, '/');
    });

    $app->get('/game/{path:.*}', function (Request $request, Response $response, array $args) use ($servir) {
        return $servir($request, $response, '/game/' . ($args['path'] ?? ''));
    });

    $app->get('/download/source.zip', function (Request $request, Response $response) use ($servir) {
        return $servir($request, $response, '/download/source.zip');
    });

    $app->get('/{file:.+}', function (Request $request, Response $response, array $args) use ($servir) {
        $file = $args['file'] ?? '';
        if (strpos($file, 'smashpiece/') === 0) {
            $response->getBody()->write('Not found');
            return $response->withStatus(404);
        }
        return $servir($request, $response, '/' . $file);
    });
}
