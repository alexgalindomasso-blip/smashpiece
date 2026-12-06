<?php
declare(strict_types=1);

/**
 * Mensajes de juego JSON sobre WebSocket.
 * Tipos de entrada: ping, create, join, quick, practice, input, rematch.
 * Los nombres type/* se mantienen en inglés: es el contrato con Godot.
 */

/** Interpreta un mensaje del cliente. */
function alRecibirMensaje(int $id, array $mensaje): void
{
    global $clientes, $salas;

    $cliente = &$clientes[$id];
    $tipo = $mensaje['type'] ?? '';

    if ($tipo === 'ping') {
        enviarMensaje($id, ['type' => 'pong', 'time' => $mensaje['time'] ?? 0]);
        return;
    }

    if (in_array($tipo, ['create', 'join', 'quick', 'practice'], true)) {
        gestionarEntradaASala($id, $tipo, $mensaje);
        return;
    }

    $codigo = $cliente['room'];
    if (!$codigo || !isset($salas[$codigo])) {
        return;
    }
    $sala = &$salas[$codigo];

    if ($tipo === 'input') {
        $entrada = [];
        foreach (['left', 'right', 'jump', 'down', 'attack', 'special', 'dash'] as $tecla) {
            $entrada[$tecla] = ($mensaje[$tecla] ?? false) === true;
        }
        $sala['inputs'][$cliente['slot']] = $entrada;
        $cliente['last_input'] = microtime(true);
        return;
    }

    if ($tipo === 'rematch' && $sala['state'] === 'finished') {
        gestionarRevancha($id, $sala);
    }
}

/** create / join / quick / practice → crear o unirse a sala. */
function gestionarEntradaASala(int $id, string $tipo, array $mensaje): void
{
    global $clientes, $salas;

    $cliente = &$clientes[$id];
    if ($cliente['room']) {
        enviarMensaje($id, [
            'type' => 'error',
            'message' => 'Ya estás en una sala. Vuelve al menú para cambiar.',
        ]);
        return;
    }
    if (count($salas) >= 40) {
        enviarMensaje($id, [
            'type' => 'error',
            'message' => 'Servidor lleno. Prueba en un momento.',
        ]);
        return;
    }

    $personaje = in_array($mensaje['character'] ?? '', ['luffy', 'zoro'], true)
        ? $mensaje['character']
        : 'luffy';
    $codigo = strtoupper((string)($mensaje['code'] ?? ''));

    if ($tipo === 'quick') {
        $codigo = buscarSalaLibre();
    }

    if ($tipo === 'join' || ($tipo === 'quick' && $codigo !== '')) {
        unirseASala($id, $codigo, $personaje);
        return;
    }

    crearSala($id, $personaje, $tipo === 'practice');
}

/** Ambos (o el bot) deben pedir revancha para reiniciar. */
function gestionarRevancha(int $id, array &$sala): void
{
    global $clientes;

    $slot = $clientes[$id]['slot'];
    $sala['votes'][$slot] = true;

    if ($sala['bot'] || count($sala['votes']) === 2) {
        foreach ($sala['fighters'] as $i => $luchador) {
            $sala['fighters'][$i] = Simulacion::crearLuchador($luchador['character'], $i);
        }
        $sala['ticks'] = 0;
        $sala['countdown'] = Simulacion::CUENTA_ATRAS_TICKS;
        $sala['state'] = 'countdown';
        $sala['inputs'] = [[], []];
        $sala['votes'] = [];
        return;
    }

    enviarMensaje($id, [
        'type' => 'notice',
        'message' => 'Revancha solicitada. Esperando al rival…',
    ]);
}
