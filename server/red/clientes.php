<?php
declare(strict_types=1);

/**
 * Ciclo de vida de clientes TCP: aceptar, leer, escribir, desconectar, enviar JSON.
 */

/** Encola un mensaje JSON hacia un cliente (sobre WebSocket). */
function enviarMensaje(int $id, array $datos): void
{
    global $clientes;
    if (isset($clientes[$id])) {
        $clientes[$id]['out'] .= tramaWebSocket(
            json_encode($datos, JSON_UNESCAPED_UNICODE | JSON_PARTIAL_OUTPUT_ON_ERROR)
        );
    }
}

/** Cierra el socket, avisa al rival y destruye la sala si la había. */
function desconectar(int $id): void
{
    global $clientes, $salas;
    if (!isset($clientes[$id])) {
        return;
    }

    $codigo = $clientes[$id]['room'];
    if ($codigo && isset($salas[$codigo])) {
        $sala = &$salas[$codigo];
        foreach ($sala['clients'] as $par) {
            if ($par !== $id && isset($clientes[$par])) {
                enviarMensaje($par, [
                    'type' => 'opponent_left',
                    'message' => 'El rival se ha desconectado. Crea una nueva partida.',
                ]);
                $clientes[$par]['room'] = null;
            }
        }
        unset($salas[$codigo]);
    }

    if (is_resource($clientes[$id]['file'])) {
        fclose($clientes[$id]['file']);
    }
    fclose($clientes[$id]['socket']);
    unset($clientes[$id]);
}

/** Acepta conexiones nuevas (máx. 100 clientes). */
function aceptarConexiones($servidor): void
{
    global $clientes;
    while (($socket = @stream_socket_accept($servidor, 0)) !== false) {
        if (count($clientes) >= 100) {
            fclose($socket);
            continue;
        }
        stream_set_blocking($socket, false);
        $clientes[(int)$socket] = [
            'socket' => $socket,
            'ws' => false,
            'in' => '',
            'out' => '',
            'file' => null,
            'close' => false,
            'room' => null,
            'slot' => 0,
            'last' => microtime(true),
            'last_input' => microtime(true),
            'rate_at' => microtime(true),
            'rate' => 0,
        ];
    }
}

/** Lee datos entrantes: HTTP hasta handshake, luego tramas WS. */
function leerCliente(int $id, $socket): void
{
    global $clientes;

    $datos = @fread($socket, 65536);
    if ($datos === false || ($datos === '' && feof($socket))) {
        desconectar($id);
        return;
    }

    $clientes[$id]['last'] = microtime(true);
    $clientes[$id]['in'] .= $datos;

    if (!$clientes[$id]['ws']) {
        $fin = strpos($clientes[$id]['in'], "\r\n\r\n");
        if ($fin !== false) {
            $cabeceras = substr($clientes[$id]['in'], 0, $fin);
            $clientes[$id]['in'] = substr($clientes[$id]['in'], $fin + 4);
            atenderPeticionHttp($id, $cabeceras);
        } elseif (strlen($clientes[$id]['in']) > 16384) {
            desconectar($id);
        }
        return;
    }

    consumirTramasWebSocket($id);
}

/** Vacía el buffer de salida (y archivos estáticos en streaming). */
function escribirCliente(int $id, $socket): void
{
    global $clientes;
    if (!isset($clientes[$id])) {
        return;
    }

    $c = &$clientes[$id];
    if (strlen($c['out']) < 65536 && is_resource($c['file'])) {
        $c['out'] .= fread($c['file'], 131072);
        if (feof($c['file'])) {
            fclose($c['file']);
            $c['file'] = null;
        }
    }

    if ($c['out'] !== '') {
        $escritos = @fwrite($socket, substr($c['out'], 0, 131072));
        if ($escritos === false) {
            desconectar($id);
            return;
        }
        $c['out'] = substr($c['out'], $escritos);
    }

    if ($c['close'] && $c['out'] === '' && !is_resource($c['file'])) {
        desconectar($id);
    }
    unset($c);
}
