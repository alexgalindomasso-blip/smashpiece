<?php
declare(strict_types=1);

/**
 * Simulación autoritativa del combate (paso fijo).
 *
 * El cliente solo envía botones (left/right/jump…). Nunca coordenadas ni aciertos.
 * Las plataformas aquí son la colisión real; las de Godot (escena.tscn) solo decoran
 * y deben coincidir visualmente con PLATAFORMAS.
 */
final class Simulacion
{
    /** Ticks de simulación por segundo (snapshots al mismo ritmo). */
    public const HZ = 30;

    /**
     * Colisión de plataformas: cada entrada es [x, y, ancho].
     *  - [160, 390, 640] cubierta / suelo principal
     *  - [230, 285, 180] flotante izquierda
     *  - [550, 285, 180] flotante derecha
     *  - [395, 205, 170] flotante alta
     */
    public const PLATAFORMAS = [
        [160, 390, 640],
        [230, 285, 180],
        [550, 285, 180],
        [395, 205, 170],
    ];

    /** Duración de la partida en segundos de reloj. */
    public const DURACION_SEGUNDOS = 180;

    /** Cuenta atrás inicial: 90 ticks ≈ 3 s a 30 Hz. */
    public const CUENTA_ATRAS_TICKS = 90;

    // -------------------------------------------------------------------------
    // Estado inicial
    // -------------------------------------------------------------------------

    /** Crea un luchador en su spawn (slot 0 izquierda, 1 derecha). */
    public static function crearLuchador(string $personaje, int $slot): array
    {
        return [
            'character' => $personaje,
            'x' => $slot === 0 ? 330.0 : 630.0,
            'y' => 390.0,
            'vx' => 0.0,
            'vy' => 0.0,
            'face' => $slot === 0 ? 1 : -1,
            'damage' => 0,
            'stocks' => 3,
            'jumps' => 0,
            'grounded' => true,
            'cooldown' => 0,
            'special_cd' => 0,
            'dash_cd' => 0,
            'attack' => 0,
            'kind' => 'normal',
            'hit_done' => false,
            'stun' => 0,
            'invincible' => 0,
            'dash' => 0,
            'prev_jump' => false,
        ];
    }

    // -------------------------------------------------------------------------
    // Bucle principal
    // -------------------------------------------------------------------------

    /**
     * Avanza un tick de la sala.
     * Estados: countdown → playing → finished (u otros fuera de combate).
     */
    public static function avanzarTick(array &$sala): void
    {
        if ($sala['state'] === 'countdown') {
            if (--$sala['countdown'] <= 0) {
                $sala['state'] = 'playing';
            }
            return;
        }
        if ($sala['state'] !== 'playing') {
            return;
        }

        $sala['ticks']++;

        foreach ($sala['fighters'] as $i => &$luchador) {
            self::actualizarLuchador($sala, $i, $luchador);
        }
        unset($luchador);

        self::resolverGolpes($sala);
        self::resolverFinPorTiempo($sala);
    }

    // -------------------------------------------------------------------------
    // Por luchador
    // -------------------------------------------------------------------------

    /** Movimiento, ataques, plataformas y KO de un luchador. */
    private static function actualizarLuchador(array &$sala, int $indice, array &$luchador): void
    {
        $entrada = $sala['inputs'][$indice];
        if (($sala['bot'] ?? false) && $indice === 1) {
            $entrada = self::entradaCpu($sala, $luchador);
        }

        self::decrementarTemporizadores($luchador);

        if ($luchador['stocks'] <= 0) {
            return;
        }

        self::aplicarControles($luchador, $entrada);
        $yAnterior = $luchador['y'];
        self::integrarFisica($luchador, $entrada);
        self::resolverPlataformas($luchador, $entrada, $yAnterior);
        self::resolverSalidaDeArena($sala, $indice, $luchador);
    }

    /** IA sencilla del rival en modo practice. */
    private static function entradaCpu(array $sala, array $luchador): array
    {
        $objetivo = $sala['fighters'][0];
        $dx = $objetivo['x'] - $luchador['x'];

        return [
            'left' => $dx < -48,
            'right' => $dx > 48,
            'jump' => (
                ($objetivo['y'] < $luchador['y'] - 40 || $luchador['x'] < 175 || $luchador['x'] > 785)
                && $sala['ticks'] % 24 < 2
            ),
            'attack' => abs($dx) < 95 && abs($objetivo['y'] - $luchador['y']) < 75,
            'special' => abs($dx) < 140 && $sala['ticks'] % 80 < 3,
            'dash' => false,
            'down' => false,
        ];
    }

    private static function decrementarTemporizadores(array &$luchador): void
    {
        foreach (['cooldown', 'special_cd', 'dash_cd', 'attack', 'stun', 'invincible', 'dash'] as $timer) {
            $luchador[$timer] = max(0, $luchador[$timer] - 1);
        }
    }

    /** Interpreta botones: andar, salto, esquiva, ataque / especial. */
    private static function aplicarControles(array &$luchador, array $entrada): void
    {
        if ($luchador['stun'] <= 0) {
            $direccion = (int)($entrada['right'] ?? false) - (int)($entrada['left'] ?? false);
            if ($direccion !== 0) {
                $luchador['face'] = $direccion;
            }
            $friccion = $luchador['grounded'] ? 0.48 : 0.22;
            $luchador['vx'] += ($direccion * 7.4 - $luchador['vx']) * $friccion;

            if (!empty($entrada['jump']) && !$luchador['prev_jump'] && $luchador['jumps'] < 2) {
                $luchador['vy'] = -13.2;
                $luchador['jumps']++;
                $luchador['grounded'] = false;
            }

            if (!empty($entrada['dash']) && $luchador['dash_cd'] === 0) {
                $luchador['dash'] = 5;
                $luchador['dash_cd'] = 34;
                $luchador['invincible'] = max($luchador['invincible'], 5);
            }

            $especial = !empty($entrada['special']) && $luchador['special_cd'] === 0;
            if ($luchador['cooldown'] === 0 && (!empty($entrada['attack']) || $especial)) {
                $luchador['kind'] = $especial ? 'special' : 'normal';
                $luchador['attack'] = $especial ? 14 : 9;
                $luchador['cooldown'] = $especial ? 28 : 17;
                $luchador['hit_done'] = false;
                if ($especial) {
                    $luchador['special_cd'] = 75;
                }
            }
        } else {
            $luchador['vx'] *= 0.97;
        }

        if ($luchador['dash'] > 0) {
            $luchador['vx'] = $luchador['face'] * 17;
        }

        $luchador['prev_jump'] = !empty($entrada['jump']);
    }

    /** Gravedad + integración de posición. */
    private static function integrarFisica(array &$luchador, array $entrada): void
    {
        $luchador['vy'] = min(20, $luchador['vy'] + 0.72);
        if (!empty($entrada['down'])) {
            $luchador['vy'] += 0.7;
        }
        $luchador['x'] += $luchador['vx'];
        $luchador['y'] += $luchador['vy'];
    }

    /**
     * Aterrizaje one-way: solo si caes (vy ≥ 0) y cruzas la Y de la plataforma.
     * Con "down" puedes atravesar las flotantes (y < 390), no la cubierta.
     *
     * @param float $yAnterior Posición Y antes de integrar la física de este tick.
     */
    private static function resolverPlataformas(array &$luchador, array $entrada, float $yAnterior): void
    {
        $luchador['grounded'] = false;

        foreach (self::PLATAFORMAS as [$x, $y, $ancho]) {
            $cae = $luchador['vy'] >= 0 && $yAnterior <= $y + 1 && $luchador['y'] >= $y;
            $enTramo = $luchador['x'] > $x - 9 && $luchador['x'] < $x + $ancho + 9;
            $bajaPlataforma = !empty($entrada['down']) && $y < 390;

            if ($cae && $enTramo && !$bajaPlataforma) {
                $luchador['y'] = (float)$y;
                $luchador['vy'] = 0.0;
                $luchador['grounded'] = true;
                $luchador['jumps'] = 0;
                break;
            }
        }
    }

    /** Fuera de límites → pierde una vida y reaparece. */
    private static function resolverSalidaDeArena(array &$sala, int $indice, array &$luchador): void
    {
        if (!($luchador['y'] > 650 || $luchador['y'] < -170 || $luchador['x'] < -130 || $luchador['x'] > 1090)) {
            return;
        }

        $vidas = $luchador['stocks'] - 1;
        $dano = $luchador['damage'];
        $luchador = self::crearLuchador($luchador['character'], $indice);
        $luchador['stocks'] = $vidas;
        $luchador['y'] = 170.0;
        $luchador['invincible'] = 65;
        $sala['event'] = [
            'id' => ++$sala['event_id'],
            'type' => 'ko',
            'slot' => $indice,
            'damage' => $dano,
        ];

        if ($vidas <= 0) {
            $sala['state'] = 'finished';
            $sala['winner'] = 1 - $indice;
            $sala['finished_at'] = microtime(true);
        }
    }

    // -------------------------------------------------------------------------
    // Combate entre luchadores
    // -------------------------------------------------------------------------

    /** Hitboxes frente al luchador que ataca; un golpe por animación (hit_done). */
    private static function resolverGolpes(array &$sala): void
    {
        for ($i = 0; $i < 2; $i++) {
            $a = &$sala['fighters'][$i];
            $b = &$sala['fighters'][1 - $i];

            if ($a['attack'] <= 0 || $a['hit_done'] || $b['invincible'] > 0 || $b['stocks'] <= 0) {
                unset($a, $b);
                continue;
            }

            $especial = $a['kind'] === 'special';
            $alcance = $a['character'] === 'luffy'
                ? ($especial ? 155 : 87)
                : ($especial ? 112 : 72);
            $dx = $b['x'] - $a['x'];
            $altura = $especial ? 78 : 58;

            if ($dx * $a['face'] >= -15 && abs($dx) < $alcance && abs($b['y'] - $a['y']) < $altura) {
                $dano = ($a['character'] === 'luffy' ? 8 : 10) + ($especial ? 10 : 0);
                $b['damage'] += $dano;
                $empuje = ($especial ? 9 : 5.5) + $b['damage'] * ($especial ? 0.105 : 0.075);
                $b['vx'] = $a['face'] * $empuje;
                $b['vy'] = -$empuje * 0.62;
                $b['stun'] = $especial ? 16 : 10;
                $b['invincible'] = 11;
                $b['grounded'] = false;
                $a['hit_done'] = true;
                $sala['event'] = [
                    'id' => ++$sala['event_id'],
                    'type' => 'hit',
                    'x' => $b['x'],
                    'y' => $b['y'] - 35,
                    'special' => $especial,
                ];
            }
            unset($a, $b);
        }
    }

    /** Al agotar el tiempo gana quien tenga más vidas; empate de vidas → menos daño. */
    private static function resolverFinPorTiempo(array &$sala): void
    {
        if ($sala['ticks'] < self::DURACION_SEGUNDOS * self::HZ || $sala['state'] !== 'playing') {
            return;
        }

        $a = $sala['fighters'][0];
        $b = $sala['fighters'][1];
        $puntosA = $a['stocks'] * 1000 - $a['damage'];
        $puntosB = $b['stocks'] * 1000 - $b['damage'];
        $sala['winner'] = $puntosA === $puntosB ? -1 : ($puntosA > $puntosB ? 0 : 1);
        $sala['state'] = 'finished';
        $sala['finished_at'] = microtime(true);
    }
}
