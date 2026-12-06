const fighterNames = {
  luffy: 'MONKEY D. LUFFY',
  zoro: 'RORONOA ZORO',
};

function isFighter(fighter) {
  return fighter !== null && typeof fighter === 'object'
    && Object.hasOwn(fighterNames, fighter.character)
    && Number.isFinite(fighter.damage) && fighter.damage >= 0
    && Number.isInteger(fighter.stocks) && fighter.stocks >= 0 && fighter.stocks <= 3;
}

/**
 * Only the array position determines the HUD slot. Fighter data must never be
 * used as a DOM identifier (Array.forEach passes the fighter before the index).
 * Reject incomplete snapshots before changing either player's display.
 */
export function renderPlayers(players, root = document) {
  if (!Array.isArray(players) || players.length !== 2 || !players.every(isFighter)) {
    return false;
  }
  for (let slot = 0; slot < 2; slot++) {
    const fighter = players[slot];
    const id = `p${slot + 1}`;
    const element = (suffix) => {
      const node = root.getElementById(`${id}-${suffix}`);
      if (!node) throw new Error(`Player HUD element is missing: ${id}-${suffix}`);
      return node;
    };
    element('name').textContent = fighterNames[fighter.character];
    element('avatar').src = `/${fighter.character}.svg`;
    const damage = Math.floor(fighter.damage);
    element('damage').innerHTML = `${damage}<small>%</small>`;
    element('damage').style.color = damage > 100 ? '#e99b78' : damage > 60 ? '#efc47b' : '';
    const stocks = element('stocks');
    stocks.querySelectorAll('i').forEach((icon, index) => {
      icon.classList.toggle('lost', index >= fighter.stocks);
    });
    stocks.querySelector('span').textContent = `${fighter.stocks} ${fighter.stocks === 1 ? 'VIDA' : 'VIDAS'}`;
  }
  return true;
}
