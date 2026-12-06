import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { renderPlayers } from '../public/hud.js';

function fixture() {
  const nodes = new Map();
  const lookups = [];
  for (const slot of [1, 2]) {
    for (const suffix of ['name', 'avatar', 'damage']) {
      nodes.set(`p${slot}-${suffix}`, {textContent:'', innerHTML:'', style:{}});
    }
    const icons = Array.from({length:3}, () => ({
      lost:false,
      classList:{toggle(name, enabled) { this.owner.lost = enabled; }},
    }));
    icons.forEach(icon => {icon.classList.owner = icon;});
    const label = {textContent:''};
    nodes.set(`p${slot}-stocks`, {
      icons, label,
      querySelectorAll() {return icons;},
      querySelector() {return label;},
    });
  }
  return {
    nodes, lookups,
    getElementById(id) {lookups.push(id);return nodes.get(id) ?? null;},
  };
}

const luffy = {character:'luffy', damage:0, stocks:3};
const zoro = {character:'zoro', damage:22, stocks:2};

test('maps Godot fighters to the two HUD slots, never to object-derived IDs', () => {
  const root = fixture();
  assert.equal(renderPlayers([luffy, zoro], root), true);
  assert.equal(root.nodes.get('p1-name').textContent, 'MONKEY D. LUFFY');
  assert.equal(root.nodes.get('p2-name').textContent, 'RORONOA ZORO');
  assert.equal(root.nodes.get('p2-damage').innerHTML, '22<small>%</small>');
  assert.ok(root.lookups.every(id => /^p[12]-/.test(id)));
});

test('handles character changes and consecutive live snapshots', () => {
  const root = fixture();
  renderPlayers([luffy, zoro], root);
  renderPlayers([{...zoro, damage:118, stocks:1}, luffy], root);
  assert.equal(root.nodes.get('p1-name').textContent, 'RORONOA ZORO');
  assert.equal(root.nodes.get('p1-avatar').src, '/zoro.svg');
  assert.equal(root.nodes.get('p1-damage').style.color, '#e99b78');
  assert.equal(root.nodes.get('p1-stocks').label.textContent, '1 VIDA');
  assert.deepEqual(root.nodes.get('p1-stocks').icons.map(i => i.lost), [false, true, true]);
});

test('preserves zero damage and zero stocks at the end of a match', () => {
  const root = fixture();
  renderPlayers([{...luffy, stocks:0}, zoro], root);
  assert.equal(root.nodes.get('p1-damage').innerHTML, '0<small>%</small>');
  assert.equal(root.nodes.get('p1-stocks').label.textContent, '0 VIDAS');
  assert.ok(root.nodes.get('p1-stocks').icons.every(i => i.lost));
});

test('rejects incomplete or malformed snapshots before accessing the DOM', () => {
  for (const players of [
    null, {}, [], [luffy], [luffy, zoro, luffy], [luffy, null],
    [luffy, {...zoro, character:'unknown'}], [luffy, {...zoro, damage:NaN}],
    [luffy, {...zoro, stocks:-1}], [luffy, {...zoro, stocks:4}],
  ]) {
    const root = fixture();
    assert.equal(renderPlayers(players, root), false);
    assert.deepEqual(root.lookups, []);
  }
});

test('every HUD element exists in the actual launcher HTML', () => {
  const html = readFileSync(new URL('../public/index.html', import.meta.url), 'utf8');
  for (const slot of [1, 2]) {
    for (const suffix of ['name','avatar','damage','stocks']) {
      assert.ok(html.includes(`id="p${slot}-${suffix}"`));
    }
  }
  assert.match(html, /type="module" src="\/app\.js\?v=/);
});
