import { renderPlayers } from './hud.js';

const $ = (id) => document.getElementById(id);
const frame = $('game');
let character = 'luffy';
let mode = 'practice';
let playing = false;
let sound = true;
let currentRoom = '';
let activeMode = '';
let roomAnnounced = false;
let previousState = 'preview';
let gameLoaded = false;
let loadingTimeout;
const characters = {
  luffy: {name: 'MONKEY D. LUFFY', short: 'Monkey D.<br>Luffy', role: 'CAPITÁN · CUERPO A CUERPO', ability: 'Gomu Gomu no Mi'},
  zoro: {name: 'RORONOA ZORO', short: 'Roronoa<br>Zoro', role: 'ESPADACHÍN · TRES ESPADAS', ability: 'Santoryu · Onigiri'},
};
function command(action, extras = {}) {
  frame.contentWindow?.postMessage({target:'grandline', action, ...extras}, location.origin);
}
function toast(message) {
  $('game-toast').textContent = message;
  $('game-toast').hidden = false;
  clearTimeout(toast.timeout);
  toast.timeout = setTimeout(() => $('game-toast').hidden = true, 5000);
}
function openDialog(name) { $(name + '-dialog').showModal(); }
document.querySelectorAll('[data-dialog]').forEach((button) => button.addEventListener('click', () => openDialog(button.dataset.dialog)));
document.querySelectorAll('dialog').forEach((dialog) => {
  dialog.querySelectorAll('.dialog-close,.dialog-done').forEach((button) => button.addEventListener('click', () => {dialog.close(); if (playing) frame.focus();}));
  dialog.addEventListener('click', (event) => { if(event.target === dialog) { const r = dialog.getBoundingClientRect(); if(event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) dialog.close(); } });
});
document.querySelector('[data-action=home]').addEventListener('click', () => {
  if (playing) backToMenu(); else window.scrollTo({top:0, behavior:'smooth'});
});
document.querySelectorAll('[data-mode]').forEach((button) => button.addEventListener('click', () => {
  if (playing) {toast('Vuelve al menú antes de cambiar el modo.');return;}
  mode = button.dataset.mode;
  document.querySelectorAll('[data-mode]').forEach(b => b.classList.toggle('selected', b === button));
  $('online-options').hidden = mode !== 'online';
  $('mode-description').textContent = mode === 'practice' ? 'Practica tus movimientos contra la CPU.' : 'Crea una sala o únete a la de un amigo.';
  $('play').firstElementChild.textContent = mode === 'online' ? 'CREAR SALA PRIVADA' : 'ENTRAR EN COMBATE';
  $('hud-mode').textContent = mode === 'online' ? 'MULTIJUGADOR' : 'ENTRENAMIENTO';
  $('p2-slot').textContent = mode === 'online' ? 'JUGADOR 2' : 'CPU';
}));
document.querySelectorAll('[data-character]').forEach((button) => button.addEventListener('click', () => {
  if (playing) {toast('Vuelve al menú para elegir otro luchador.');return;}
  character = button.dataset.character;
  const data = characters[character];
  $('selected-portrait').src = '/' + character + '.svg';
  $('selected-portrait').alt = `Sprite original de ${character === 'luffy' ? 'Luffy' : 'Zoro'}`;
  $('selected-name').innerHTML = data.short;
  $('selected-class').textContent = data.role;
  $('selected-fruit').textContent = data.ability;
  document.querySelector('.portrait-number').textContent = character === 'luffy' ? '01' : '02';
  document.querySelectorAll('[data-character]').forEach(b => {
    b.classList.toggle('selected', b === button);
    b.setAttribute('aria-pressed', String(b === button));
    b.querySelector('.crew-check').textContent = b === button ? '✓' : '↗';
  });
  command('character', {character});
  previewHUD();
}));
function previewHUD() {
  renderPlayers([
    {character, damage:0, stocks:3},
    {character:character === 'luffy' ? 'zoro' : 'luffy', damage:0, stocks:3},
  ]);
}
function loadGame(gameMode, room = '') {
  clearTimeout(loadingTimeout);
  gameLoaded = false;
  activeMode = gameMode;
  roomAnnounced = false;
  previousState = 'connecting';
  currentRoom = '';
  playing = gameMode !== 'preview';
  $('game-loading').hidden = false;
  $('game-loading').querySelector('b').textContent = 'IZANDO LAS VELAS';
  $('game-loading').querySelector('span').textContent = 'Iniciando Godot 4…';
  $('game-toast').hidden = true;
  $('arena-caption').hidden = playing;
  $('back-menu').hidden = !playing;
  $('play').disabled = playing;
  $('play').firstElementChild.textContent = playing ? 'PREPARANDO COMBATE…' : mode === 'online' ? 'CREAR SALA PRIVADA' : 'ENTRAR EN COMBATE';
  const query = new URLSearchParams({mode:gameMode,character,room});
  frame.src = '/game/index.html?' + query;
  loadingTimeout = setTimeout(() => {
    if (!gameLoaded) {
      $('game-loading').querySelector('b').textContent = 'EL JUEGO TARDA EN CARGAR';
      $('game-loading').querySelector('span').textContent = 'Necesitas WebGL 2. Prueba recargar la página o abre el proyecto en Godot.';
      $('play').disabled = false;
    }
  }, 45000);
}
function startGame(gameMode, room = '') {
  loadGame(gameMode,room);
  if (matchMedia('(max-width:740px)').matches) $('game-viewport').scrollIntoView({behavior:'smooth',block:'center'});
}
$('play').addEventListener('click', () => startGame(mode === 'online' ? 'create' : 'practice'));
$('quick-match').addEventListener('click', () => {if(!playing) startGame('quick');});
$('join-room').addEventListener('click', joinRoom);
$('room-input').addEventListener('input', event => {event.target.value = event.target.value.toUpperCase().replace(/[^A-Z2-9]/g,'');});
$('room-input').addEventListener('keydown', event => {if(event.key === 'Enter') joinRoom();});
function joinRoom() {
  if (playing) {toast('Vuelve al menú antes de entrar en otra sala.');return;}
  const room = $('room-input').value.trim().toUpperCase();
  if (!/^[A-Z2-9]{5}$/.test(room)) {
    $('room-input').setCustomValidity('Introduce el código de 5 caracteres de la sala.');
    $('room-input').reportValidity();
    $('room-input').setCustomValidity('');
    return;
  }
  startGame('join',room);
}
function backToMenu() {
  document.querySelectorAll('dialog[open]').forEach(dialog => dialog.close());
  loadGame('preview');
  $('play').disabled = false;
  $('timer').textContent = '03:00';
  $('p1-slot').textContent = 'JUGADOR 1';
  $('p2-slot').textContent = mode === 'online' ? 'JUGADOR 2' : 'CPU';
  $('match-status').textContent = 'VISTA PREVIA';
  $('match-status').classList.remove('playing');
  $('setup-foot').textContent = 'SIN REGISTRO. DIRECTO A LA ACCIÓN.';
  $('play').onclick = null;
  previewHUD();
}
$('back-menu').addEventListener('click',backToMenu);
$('sound').addEventListener('click', () => {
  sound = !sound;
  command('mute',{enabled:sound});
  $('sound').setAttribute('aria-pressed',String(sound));
  $('sound').setAttribute('aria-label',sound ? 'Desactivar sonido' : 'Activar sonido');
  $('sound').title = sound ? 'Desactivar sonido' : 'Activar sonido';
  $('sound').style.opacity = sound ? '1' : '.4';
});
$('fullscreen').addEventListener('click', async () => {
  try {
    if(document.fullscreenElement) await document.exitFullscreen();
    else await frame.requestFullscreen();
    frame.focus();
  } catch { toast('Tu navegador no permite la pantalla completa.'); }
});
$('copy-room').addEventListener('click',async () => {
  try {
    await navigator.clipboard.writeText(currentRoom);
    $('copy-room').firstChild.textContent = 'CÓDIGO COPIADO ';
    setTimeout(() => $('copy-room').firstChild.textContent = 'COPIAR CÓDIGO ',2000);
  } catch { $('share-code').focus(); toast('Copia el código que aparece en pantalla: ' + currentRoom); }
});
let rematchReady = false;
window.addEventListener('message', (event) => {
  if(event.origin !== location.origin || event.source !== frame.contentWindow || event.data?.source !== 'grandline') return;
  const data = event.data;
  if(data.loaded && !gameLoaded) {
    gameLoaded = true;
    clearTimeout(loadingTimeout);
    $('game-loading').hidden = true;
    command('mute',{enabled:sound});
    if(playing) frame.focus();
    else command('character',{character});
  }
  const state = data.state;
  if (!renderPlayers(data.players)) {
    console.warn('Ignored an invalid player snapshot from the Godot client.');
    return;
  }
  if(data.room) currentRoom = data.room;
  const labels = {preview:'VISTA PREVIA',connecting:'CONECTANDO',waiting:'ESPERANDO RIVAL',countdown:'¡PREPÁRATE!',playing:'EN COMBATE',finished:'COMBATE FINALIZADO',error:'SIN CONEXIÓN',disconnected:'DESCONECTADO'};
  $('match-status').textContent = labels[state] || state;
  $('match-status').classList.toggle('playing',state === 'playing');
  const seconds = data.time ?? 180;
  $('timer').textContent = `${Math.floor(seconds/60).toString().padStart(2,'0')}:${(seconds%60).toString().padStart(2,'0')}`;
  if(playing) {
    $('p1-slot').textContent = data.slot === 0 ? 'JUGADOR 1 · TÚ' : 'JUGADOR 1';
    $('p2-slot').textContent = activeMode === 'practice' ? 'CPU' : data.slot === 1 ? 'JUGADOR 2 · TÚ' : 'JUGADOR 2';
    $('connection-status').textContent = state === 'error' || state === 'disconnected' ? 'SIN CONEXIÓN' : `PHP · 30 HZ · ${data.ping || '—'} MS`;
    $('connection-dot').className = 'connection-dot ' + (['error','disconnected'].includes(state) ? 'offline' : 'live');
  } else {
    $('connection-status').textContent = 'GODOT 4 + PHP';
    $('connection-dot').className = 'connection-dot';
  }
  if(state === 'waiting') {
    $('setup-foot').innerHTML = `SALA <b>${currentRoom}</b> · ESPERANDO AL SEGUNDO JUGADOR`;
    $('play').firstElementChild.textContent = 'COMPARTIR CÓDIGO: ' + currentRoom;
    $('play').disabled = false;
    if(!roomAnnounced) {
      roomAnnounced = true;
      $('share-code').textContent = currentRoom;
      openDialog('room');
    }
  } else if(state === 'playing' || state === 'countdown') {
    $('play').disabled = true;
    $('play').firstElementChild.textContent = state === 'playing' ? 'COMBATE EN CURSO' : '¡PREPÁRATE PARA LUCHAR!';
    $('setup-foot').textContent = activeMode === 'practice' ? 'ENTRENAMIENTO CONTRA LA CPU' : 'SALA ' + currentRoom + ' · 2 JUGADORES';
    $('room-dialog').close();
    rematchReady = false;
  } else if(state === 'finished') {
    $('play').disabled = rematchReady;
    $('play').firstElementChild.textContent = rematchReady ? 'ESPERANDO AL RIVAL…' : 'PEDIR REVANCHA';
    $('setup-foot').textContent = data.winner === -1 ? '¡EMPATE! EL MAR NO TIENE FAVORITOS.' : data.winner === data.slot ? '¡VICTORIA! TU LEYENDA CRECE.' : 'UNA DERROTA NO ES EL FINAL.';
  } else if(['error','disconnected'].includes(state)) {
    $('play').disabled = true;
    $('play').firstElementChild.textContent = 'VUELVE AL MENÚ';
    $('setup-foot').textContent = data.message || 'No se pudo conectar. Vuelve al menú.';
    if(previousState !== state) toast(data.message || 'Conexión cerrada.');
  }
  if(data.message && state === 'finished') $('setup-foot').textContent = data.message;
  previousState = state;
});
// Intercept before the original listener without creating another WebSocket.
const originalPlay = $('play');
originalPlay.addEventListener('click', (event) => {
  if (previousState === 'waiting' && playing) {
    event.stopImmediatePropagation();
    $('share-code').textContent = currentRoom;
    openDialog('room');
  } else if (previousState === 'finished' && playing) {
    event.stopImmediatePropagation();
    rematchReady = true;
    command('rematch');
    originalPlay.disabled = true;
    originalPlay.firstElementChild.textContent = 'REVANCHA SOLICITADA';
    frame.focus();
  }
}, {capture:true});
const touch = {};
if(matchMedia('(pointer:coarse)').matches) $('touch-controls').hidden = false;
document.querySelectorAll('[data-key]').forEach(button => {
  button.addEventListener('pointerdown',event => {
    event.preventDefault();
    button.setPointerCapture(event.pointerId);
    touch[button.dataset.key] = true;
    command('input',{buttons:touch});
  });
  const release = () => {touch[button.dataset.key] = false;command('input',{buttons:touch});};
  button.addEventListener('pointerup',release);
  button.addEventListener('pointercancel',release);
  button.addEventListener('lostpointercapture',release);
});
window.addEventListener('blur',() => {Object.keys(touch).forEach(k => touch[k] = false);command('input',{buttons:touch});});
fetch('/healthz').then(response => response.json()).then(data => {
  if(data.status === 'ok' && !playing) $('connection-status').textContent = 'GODOT 4 + ' + data.engine.toUpperCase();
}).catch(() => { $('connection-status').textContent = 'SERVIDOR NO DISPONIBLE';$('connection-dot').classList.add('offline'); });
loadingTimeout = setTimeout(() => {
  if(!gameLoaded) {
    $('game-loading').querySelector('b').textContent = 'EL JUEGO TARDA EN CARGAR';
    $('game-loading').querySelector('span').textContent = 'Comprueba que tu navegador admite WebGL 2.';
  }
},45000);
