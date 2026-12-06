# Grand Line Clash

Prototipo fan-made de platform fighter: **Godot 4.4.1 / GDScript** + **PHP 7.4+**.

## Jugar

Abre el lanzador. Elige Luffy o Zoro y pulsa **Entrar en combate** para entrenar contra la CPU.

Para dos jugadores en dispositivos distintos:
1. Ambos abren la misma dirección web del juego.
2. El anfitrión elige **Online → Crear sala privada** y comparte el código.
3. El segundo jugador elige su personaje, **Online**, introduce el código y pulsa la flecha.
4. El combate empieza automáticamente a los tres segundos.

**Buscar rival automáticamente** empareja con la primera sala libre o crea una sala y espera. No inventa jugadores. Al terminar, ambos jugadores deben pedir revancha.

## Controles

| Acción | Tecla |
|---|---|
| Mover | A/D o flechas |
| Salto / doble salto | W, flecha arriba o espacio |
| Ataque | J |
| Especial | K (2,5 s de recarga) |
| Esquivar | L o Shift |
| Caída rápida / bajar plataforma | S o flecha abajo |

Haz clic en la arena para darle el foco. En dispositivos táctiles, usa los botones bajo la arena.

Tres vidas, tres minutos. El daño aumenta el empuje; salir de los límites cuesta una vida. Al agotarse el tiempo gana quien conserve más vidas; con las mismas vidas gana quien tenga menos daño. Si ambos valores coinciden, empate.

## Ejecutar fuera de Replit

Necesitas Godot 4.4.1, PHP 7.4+ y Python 3 (solo para preparar la exportación Web).

### Desde Cursor / VS Code

Abre **Run and Debug** (Ctrl+Shift+D) y elige:

| Launch | Qué hace |
|---|---|
| **Smashpiece: PHP Server** | Servidor autoritativo en `:8080` con Xdebug |
| **Smashpiece: Server (no debug)** | Mismo servidor, sin depurador |
| **Smashpiece: Web launcher** | Export Web si falta + servidor (`http://localhost:8080`) |
| **Smashpiece: Server + Godot Practice** | Servidor + cliente nativo vs CPU |

También: **Terminal → Run Task…** → `Smashpiece: PHP Server`, `Smashpiece: Godot Practice` o `Smashpiece: Start (scripts/start.sh)`.

### Cliente nativo

```sh
PORT=8080 php server/server.php
godot --path godot -- --mode=practice --api=http://127.0.0.1:8080 --server=ws://127.0.0.1:8080/ws
```

Solo API Slim (sin WebSocket ni partidas):
```sh
php -S 0.0.0.0:8080 server/router_dev.php
curl http://127.0.0.1:8080/smashpiece/config
```

Para una sala nativa: `--mode=create`. Para entrar: `--mode=join --room=ABCDE`.
Personaje: `--character=luffy` o `--character=zoro`.
También puedes importar `godot/project.godot` en el editor y ejecutar la escena. Sin argumentos arranca la vista previa; utiliza los argumentos anteriores en las opciones de ejecución del editor.

### Cliente web

En este repositorio, desde la raíz:
```sh
bash artifacts/grand-line/scripts/build.sh
PORT=8080 php artifacts/grand-line/server/server.php
```
Abre `http://localhost:8080`. El script descarga **solo** la plantilla Web monohilo oficial y exporta el cliente a `generated-artifacts/web`.

Para usar el ZIP descargable de forma independiente, extráelo en una carpeta y ejecuta desde esa carpeta:
```sh
bash scripts/build.sh
PORT=8080 php server/server.php
```
La descarga de las plantillas requiere Internet. La exportación Web no necesita SharedArrayBuffer.

## Arquitectura

- `godot/scripts/main.gd`: red WebSocket, entrada, interpolación, interfaz en arena y audio.
- `godot/scripts/arena_art.gd`: escenario original dibujado con primitivas pixeladas.
- `godot/scripts/fighter_art.gd`: sprites originales dibujados con una paleta de píxeles.
- `server/index.php`: API Slim 3 (como StyleOnline): `/smashpiece/salud`, `/config`, `/partida/*`.
- `server/server.php`: worker de juego (HTTP + WebSocket + simulación 30 Hz). Arranque habitual.
- `server/partida/Simulacion.php`: física, plataformas, hitboxes, daño, empuje, vidas, CPU y victorias.
- `server/routes/`: registro de rutas Slim (`register*Routes`).
- `server/red/`: handshake WebSocket y ciclo de vida de clientes (worker).
- `public/`: lanzador HTML/CSS/JS. No implementa el juego: incrusta la exportación WebAssembly de Godot y recibe su estado.

El servidor es autoritativo: solo acepta botones; el cliente no decide sus coordenadas ni si ha acertado. Cada conexión tiene su propio puesto asignado. Las salas viven en memoria, caducan y se eliminan al desconectarse un jugador. Los movimientos se reinician tras 600 ms sin entrada. Límites de conexiones, mensajes, tamaño y caducidad incluidos para uso de prototipo.

## Límites del prototipo

- Una arena, dos personajes, ataque básico y especial por personaje.
- No hay cuentas, persistencia, ranking, rollback, predicción del cliente ni recuperación tras desconexión.
- Requiere un solo proceso PHP persistente y soporte de WebSockets del proxy. No funciona en hosting PHP clásico que solo ejecute una petición y termine.
- Los dos jugadores necesitan acceso al mismo servidor. En la versión nativa, utiliza una URL accesible para el segundo equipo; no su `localhost`.
- Exponerlo a Internet requiere TLS/WSS en el proxy. La exportación Web usa la misma dirección del lanzador y selecciona WSS en HTTPS.
- El protocolo admite mensajes JSON pequeños no fragmentados, tal como los envía `WebSocketPeer`; no es una biblioteca WebSocket de propósito general.
- Arte y movimientos son provisionales, no un juego comercial terminado.

One Piece y los personajes pertenecen a sus titulares. Proyecto no oficial, sin fines comerciales. No contiene recursos extraídos de juegos oficiales.
# smashpiece
