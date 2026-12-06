<?php
declare(strict_types=1);

/**
 * Tramas WebSocket (RFC6455) — construcción y consumo.
 * El servidor solo acepta tramas enmascaradas, finales y ≤ 4 KiB (prototipo).
 */

/** Construye una trama WebSocket (texto u opcode de control). */
function tramaWebSocket(string $carga, int $opcode = 1): string
{
    $n = strlen($carga);
    return chr(0x80 | $opcode) . ($n < 126 ? chr($n) : chr(126) . pack('n', $n)) . $carga;
}

/** Parsea tramas WS encoladas (texto JSON, ping/pong, close). */
function consumirTramasWebSocket(int $id): void
{
    global $clientes;

    while (isset($clientes[$id]) && strlen($clientes[$id]['in']) >= 2) {
        $buffer = $clientes[$id]['in'];
        $primero = ord($buffer[0]);
        $segundo = ord($buffer[1]);
        $longitud = $segundo & 127;
        $offset = 2;

        if ($longitud === 126) {
            if (strlen($buffer) < 4) {
                break;
            }
            $longitud = unpack('n', substr($buffer, 2, 2))[1];
            $offset = 4;
        }

        if ($longitud > 4096 || $longitud === 127 || !($segundo & 128) || !($primero & 128)) {
            desconectar($id);
            break;
        }
        if (strlen($buffer) < $offset + 4 + $longitud) {
            break;
        }

        $mascara = substr($buffer, $offset, 4);
        $carga = substr($buffer, $offset + 4, $longitud);
        for ($i = 0; $i < $longitud; $i++) {
            $carga[$i] = $carga[$i] ^ $mascara[$i % 4];
        }
        $clientes[$id]['in'] = substr($buffer, $offset + 4 + $longitud);

        $opcode = $primero & 15;
        if ($opcode === 8) {
            $clientes[$id]['out'] .= tramaWebSocket(substr($carga, 0, 125), 8);
            $clientes[$id]['close'] = true;
            break;
        }
        if ($opcode === 9) {
            $clientes[$id]['out'] .= tramaWebSocket($carga, 10);
            continue;
        }
        if ($opcode !== 1) {
            continue;
        }

        if (microtime(true) - $clientes[$id]['rate_at'] > 1) {
            $clientes[$id]['rate_at'] = microtime(true);
            $clientes[$id]['rate'] = 0;
        }
        if (++$clientes[$id]['rate'] > 100) {
            desconectar($id);
            break;
        }

        $mensaje = json_decode($carga, true);
        if (is_array($mensaje)) {
            alRecibirMensaje($id, $mensaje);
        }
    }
}
