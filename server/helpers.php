<?php
declare(strict_types=1);

/**
 * Helpers Smashpiece (equivalente a styleonline/helpers.php).
 * Única fuente de payloads JSON para Slim y el worker WS.
 */

function smashpieceSalud(): array
{
    return [
        'ok' => true,
        'status' => 'ok',
        'engine' => 'PHP ' . PHP_MAJOR_VERSION . '.' . PHP_MINOR_VERSION,
        'tick_rate' => Simulacion::HZ,
        'framework' => 'slim3',
    ];
}

/** Config que consume Godot al arrancar. */
function smashpieceConfig(string $wsUrl = ''): array
{
    return [
        'ok' => true,
        'api' => '/smashpiece',
        'ws' => $wsUrl !== '' ? $wsUrl : '/ws',
        'hz' => Simulacion::HZ,
        'duracion_segundos' => Simulacion::DURACION_SEGUNDOS,
        'cuenta_atras_ticks' => Simulacion::CUENTA_ATRAS_TICKS,
        'plataformas' => Simulacion::PLATAFORMAS,
        'personajes' => ['luffy', 'zoro'],
        'escenarios' => ['thousand_sunny', 'alabasta', 'skypiea'],
    ];
}

function smashpiecePlataformas(): array
{
    return [
        'ok' => true,
        'plataformas' => Simulacion::PLATAFORMAS,
        'nota' => 'Colisión autoritativa. Las escenas Godot deben coincidir visualmente.',
    ];
}

function smashpieceProtocolo(): array
{
    return [
        'ok' => true,
        'transporte' => 'websocket',
        'ruta_ws' => '/ws',
        'cliente_a_servidor' => [
            'ping' => ['time' => 'int'],
            'practice|create|join|quick' => ['character' => 'luffy|zoro', 'code' => 'ABCDE?'],
            'input' => ['left', 'right', 'jump', 'down', 'attack', 'special', 'dash'],
            'rematch' => [],
        ],
        'servidor_a_cliente' => [
            'pong', 'joined', 'snapshot', 'error', 'notice', 'opponent_left',
        ],
        'hz' => Simulacion::HZ,
    ];
}

function smashpieceConstantes(): array
{
    return [
        'ok' => true,
        'hz' => Simulacion::HZ,
        'duracion_segundos' => Simulacion::DURACION_SEGUNDOS,
        'cuenta_atras_ticks' => Simulacion::CUENTA_ATRAS_TICKS,
        'plataformas' => Simulacion::PLATAFORMAS,
    ];
}

/** Resuelve rutas de archivos estáticos (public/, game/, zip). */
function smashpieceResolverEstatico(string $url, string $raiz, string $artefactos): ?array
{
    if (strpos($url, '/game/') === 0) {
        $base = $artefactos . '/web';
        $relativo = substr($url, 6);
    } elseif ($url === '/download/source.zip') {
        $base = $artefactos;
        $relativo = 'grand-line-clash-source.zip';
    } else {
        $base = $raiz . '/public';
        $relativo = ($url === '/' || $url === '') ? 'index.html' : ltrim($url, '/');
    }

    $ruta = realpath($base . '/' . rawurldecode($relativo));
    $baseReal = realpath($base);
    if (!$ruta || !$baseReal || strpos($ruta, $baseReal . '/') !== 0 || !is_file($ruta)) {
        return null;
    }

    $extension = strtolower(pathinfo($ruta, PATHINFO_EXTENSION));
    $mimes = [
        'html' => 'text/html; charset=utf-8',
        'css' => 'text/css',
        'js' => 'application/javascript',
        'wasm' => 'application/wasm',
        'pck' => 'application/octet-stream',
        'png' => 'image/png',
        'svg' => 'image/svg+xml',
        'woff2' => 'font/woff2',
        'ttf' => 'font/ttf',
        'zip' => 'application/zip',
        'json' => 'application/json',
    ];

    return [
        'path' => $ruta,
        'mime' => $mimes[$extension] ?? 'application/octet-stream',
        'cache' => in_array($extension, ['wasm', 'woff2'], true) ? 'public, max-age=86400' : 'no-store',
        'download' => $url === '/download/source.zip',
    ];
}

/** JSON helper para respuestas Slim. */
function smashpieceJson($response, array $data, int $status = 200)
{
    $response = $response->withStatus($status)->withHeader('Content-Type', 'application/json; charset=utf-8');
    $response->getBody()->write(json_encode($data, JSON_UNESCAPED_UNICODE));
    return $response;
}
