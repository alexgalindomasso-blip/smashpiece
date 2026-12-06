<?php
declare(strict_types=1);

/**
 * Tick a 30 Hz: limpia inactivos, avanza la física y emite snapshots.
 */

/** Simula salas, limpia inactivos y emite snapshots. */
function avanzarSimulacion(float $ahora): void
{
    global $clientes, $salas;

    foreach ($clientes as $id => $c) {
        $timeout = $c['ws'] ? 40 : 30;
        if ($ahora - $c['last'] > $timeout || strlen($c['out']) > 2 * 1024 * 1024) {
            desconectar($id);
        } elseif ($c['room'] && $ahora - $c['last_input'] > 0.6 && isset($salas[$c['room']])) {
            // Sin entrada reciente → soltar botones (evita quedarse andando).
            $salas[$c['room']]['inputs'][$c['slot']] = [];
        }
    }

    foreach ($salas as $codigo => &$sala) {
        Simulacion::avanzarTick($sala);

        if ($ahora - $sala['created_at'] > 1200) {
            foreach ($sala['clients'] as $par) {
                enviarMensaje($par, [
                    'type' => 'error',
                    'message' => 'La sala ha caducado. Crea una nueva partida.',
                ]);
                if (isset($clientes[$par])) {
                    $clientes[$par]['room'] = null;
                }
            }
            unset($salas[$codigo]);
            continue;
        }

        $snapshot = [
            'type' => 'snapshot',
            'state' => $sala['state'],
            'code' => $codigo,
            'fighters' => $sala['fighters'],
            'time' => max(0, Simulacion::DURACION_SEGUNDOS - intdiv($sala['ticks'], Simulacion::HZ)),
            'countdown' => (int)ceil($sala['countdown'] / Simulacion::HZ),
            'winner' => $sala['winner'],
            'event' => $sala['event'],
            'bot' => $sala['bot'],
        ];
        foreach ($sala['clients'] as $par) {
            enviarMensaje($par, $snapshot);
        }
    }
    unset($sala);
}
