<?php
declare(strict_types=1);

/**
 * HTTP del worker: API /smashpiece/* (helpers), estáticos y handshake /ws.
 */

/** Atiende la petición HTTP inicial o el upgrade a WebSocket. */
function atenderPeticionHttp(int $id, string $cabeceras): void
{
    global $clientes, $raiz, $artefactos, $puerto;

    $c = &$clientes[$id];
    $lineas = explode("\r\n", $cabeceras);
    $partes = explode(' ', array_shift($lineas));
    $metodo = $partes[0] ?? '';
    $url = parse_url($partes[1] ?? '/', PHP_URL_PATH) ?: '/';

    $h = [];
    foreach ($lineas as $linea) {
        if (strpos($linea, ':') !== false) {
            [$k, $v] = explode(':', $linea, 2);
            $h[strtolower(trim($k))] = trim($v);
        }
    }

    if ($url === '/ws' && strtolower($h['upgrade'] ?? '') === 'websocket') {
        completarHandshakeWebSocket($c, $h);
        return;
    }

    if (!in_array($metodo, ['GET', 'HEAD'], true)) {
        responderHttp($c, '405 Method Not Allowed', 'text/plain; charset=utf-8', 'Method not allowed');
        return;
    }

    $api = smashpieceApiPayload($url, $h, isset($puerto) ? (int)$puerto : 8080);
    if ($api !== null) {
        responderJson($c, $api, $metodo);
        return;
    }

    servirArchivoEstatico($c, $metodo, $url, $raiz, $artefactos);
}

/**
 * Resuelve payloads de la API Slim. Null = no es ruta API.
 * @param array<string,string> $h
 */
function smashpieceApiPayload(string $url, array $h, int $puerto): ?array
{
    switch ($url) {
        case '/smashpiece/salud':
        case '/healthz':
            return smashpieceSalud();
        case '/smashpiece/config':
            $host = $h['host'] ?? ('127.0.0.1:' . $puerto);
            $https = (!empty($h['x-forwarded-proto']) && $h['x-forwarded-proto'] === 'https');
            return smashpieceConfig(($https ? 'wss://' : 'ws://') . $host . '/ws');
        case '/smashpiece/plataformas':
            return smashpiecePlataformas();
        case '/smashpiece/partida/protocolo':
            return smashpieceProtocolo();
        case '/smashpiece/partida/constantes':
            return smashpieceConstantes();
        default:
            return null;
    }
}

/** Handshake RFC6455 → 101 Switching Protocols. */
function completarHandshakeWebSocket(array &$c, array $h): void
{
    $clave = $h['sec-websocket-key'] ?? '';
    if (strlen((string)base64_decode($clave, true)) !== 16 || ($h['sec-websocket-version'] ?? '') !== '13') {
        $c['out'] = "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
        $c['close'] = true;
        return;
    }

    $accept = base64_encode(sha1($clave . '258EAFA5-E914-47DA-95CA-C5AB0DC85B11', true));
    $c['out'] = "HTTP/1.1 101 Switching Protocols\r\n"
        . "Upgrade: websocket\r\n"
        . "Connection: Upgrade\r\n"
        . "Sec-WebSocket-Accept: $accept\r\n\r\n";
    $c['ws'] = true;
}

/** GET/HEAD de public/, /game/* (WASM). */
function servirArchivoEstatico(array &$c, string $metodo, string $url, string $raiz, string $artefactos): void
{
    $info = smashpieceResolverEstatico($url, $raiz, $artefactos);
    if ($info === null) {
        responderHttp($c, '404 Not Found', 'text/plain; charset=utf-8', 'Not found');
        return;
    }

    $longitud = filesize($info['path']);
    $c['out'] = "HTTP/1.1 200 OK\r\n"
        . "Content-Type: {$info['mime']}\r\n"
        . "Content-Length: $longitud\r\n"
        . "Connection: close\r\n"
        . "Cache-Control: {$info['cache']}\r\n"
        . "X-Content-Type-Options: nosniff\r\n";
    if ($info['download']) {
        $c['out'] .= "Content-Disposition: attachment; filename=\"grand-line-clash-source.zip\"\r\n";
    }
    $c['out'] .= "\r\n";

    if ($metodo !== 'HEAD') {
        $c['file'] = fopen($info['path'], 'rb');
    }
    $c['close'] = true;
}

function responderJson(array &$c, array $data, string $metodo = 'GET'): void
{
    $cuerpo = json_encode($data, JSON_UNESCAPED_UNICODE);
    responderHttp($c, '200 OK', 'application/json; charset=utf-8', $metodo === 'HEAD' ? '' : $cuerpo);
}

function responderHttp(array &$c, string $estado, string $mime, string $cuerpo): void
{
    $longitud = strlen($cuerpo);
    $c['out'] = "HTTP/1.1 $estado\r\n"
        . "Content-Type: $mime\r\n"
        . "Content-Length: $longitud\r\n"
        . "Connection: close\r\n"
        . "Cache-Control: no-store\r\n"
        . "X-Content-Type-Options: nosniff\r\n\r\n"
        . $cuerpo;
    $c['close'] = true;
}
