<?php
declare(strict_types=1);

/**
 * Salas en memoria: crear, unirse, emparejar.
 * El código de sala y el slot pertenecen al socket del cliente.
 */

/** Crea sala privada o de práctica (bot). El anfitrión ocupa el slot 0. */
function crearSala(int $id, string $personaje, bool $bot): string
{
    global $salas, $clientes;

    do {
        $codigo = '';
        for ($n = 0; $n < 5; $n++) {
            $codigo .= 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[random_int(0, 31)];
        }
    } while (isset($salas[$codigo]));

    $rival = $personaje === 'luffy' ? 'zoro' : 'luffy';
    $salas[$codigo] = [
        'code' => $codigo,
        'clients' => [$id],
        'bot' => $bot,
        'state' => $bot ? 'countdown' : 'waiting',
        'fighters' => [
            Simulacion::crearLuchador($personaje, 0),
            Simulacion::crearLuchador($rival, 1),
        ],
        'inputs' => [[], []],
        'ticks' => 0,
        'countdown' => Simulacion::CUENTA_ATRAS_TICKS,
        'winner' => -1,
        'event' => null,
        'event_id' => 0,
        'votes' => [],
        'created_at' => microtime(true),
    ];

    $clientes[$id]['room'] = $codigo;
    $clientes[$id]['slot'] = 0;
    enviarMensaje($id, ['type' => 'joined', 'code' => $codigo, 'slot' => 0, 'bot' => $bot]);

    return $codigo;
}

/** Une al slot 1 de una sala en espera. */
function unirseASala(int $id, string $codigo, string $personaje): bool
{
    global $clientes, $salas;

    if (!preg_match('/^[A-Z2-9]{5}$/', $codigo) || !isset($salas[$codigo])) {
        enviarMensaje($id, [
            'type' => 'error',
            'message' => 'No existe esa sala. Revisa el código de 5 caracteres.',
        ]);
        return false;
    }

    $sala = &$salas[$codigo];
    if ($sala['state'] !== 'waiting' || count($sala['clients']) !== 1) {
        enviarMensaje($id, [
            'type' => 'error',
            'message' => 'Esta sala ya está en una partida.',
        ]);
        return false;
    }

    $sala['clients'][] = $id;
    $sala['fighters'][1] = Simulacion::crearLuchador($personaje, 1);
    $sala['state'] = 'countdown';
    $clientes[$id]['room'] = $codigo;
    $clientes[$id]['slot'] = 1;
    enviarMensaje($id, ['type' => 'joined', 'code' => $codigo, 'slot' => 1, 'bot' => false]);

    return true;
}

/** Busca la primera sala libre (waiting, sin bot) o cadena vacía. */
function buscarSalaLibre(): string
{
    global $salas;
    foreach ($salas as $clave => $sala) {
        if ($sala['state'] === 'waiting' && !$sala['bot']) {
            return $clave;
        }
    }
    return '';
}
