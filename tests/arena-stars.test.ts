import test from 'node:test';
import assert from 'node:assert/strict';
import { arenaBattle } from '../src/core/arena-battle';
import { defaultContent } from '../src/data/content';
import { arenaDeckError, deckError } from '../src/data/gameplay';
import { parseSave } from '../src/services/save-store';
import { gameplayEditor } from '../src/admin/gameplay-editor';

const ARENA_DECK = [
  'solan',
  'solan',
  'solan',
  'lyra',
  'lyra',
  'lyra',
  'aurelia',
  'aurelia',
  'brann',
  'kael',
  'wind',
  'fire',
  'heal',
  'shield',
];

function startArena(cards = ARENA_DECK, enemy = ARENA_DECK) {
  const content = defaultContent();
  const battle = arenaBattle(cards, content, 42, enemy);
  battle.mulligan(0, []);
  battle.mulligan(1, []);
  battle.start();
  battle.aiEnabled = false;
  return battle;
}

function holdCard(battle: ReturnType<typeof startArena>, side: 0 | 1, id: string) {
  const draw = battle.drawDecks![side];
  const inHand = draw.hand.find((card) => card.id === id);
  if (inHand) return inHand;
  const idx = draw.pile.indexOf(id);
  if (idx >= 0) {
    [draw.hand[0].id, draw.pile[idx]] = [draw.pile[idx], draw.hand[0].id];
    return draw.hand[0];
  }
  const dIdx = draw.discard.indexOf(id);
  assert.ok(dIdx >= 0, `Card ${id} missing from deck`);
  [draw.hand[0].id, draw.discard[dIdx]] = [draw.discard[dIdx], draw.hand[0].id];
  return draw.hand[0];
}

function deployHero(
  battle: ReturnType<typeof startArena>,
  side: 0 | 1,
  id: string,
  lane = 1,
  x = side === 0 ? -12 : 12,
) {
  const card = holdCard(battle, side, id);
  battle.mana[side] = 10;
  battle.cooldowns[side][id] = 0;
  assert.equal(battle.play(side, id, lane, x, card.uid), null);
  return battle.units.find((u) => u.side === side && u.heroId === id && u.x === x)!;
}

test('arena deck validation allows up to 3 hero copies and 1 spell copy while preserving cycle-v1', () => {
  const g = defaultContent().gameplay!;
  assert.equal(arenaDeckError(ARENA_DECK, g), null);
  assert.match(deckError(ARENA_DECK, g)!, /1 bản/);

  const tooManyHeroes = [...ARENA_DECK.slice(0, 9), 'solan', 'wind', 'fire', 'heal', 'shield'];
  assert.match(arenaDeckError(tooManyHeroes, g)!, /3 bản/);

  const duplicateSpell = [...ARENA_DECK.slice(0, 13), 'wind'];
  assert.match(arenaDeckError(duplicateSpell, g)!, /1 bản/);
});

test('deploying 3 copies merges into 2-star and 9 copies chains into 3-star with exact stats and merge events', () => {
  const battle = startArena();
  const u1 = deployHero(battle, 0, 'lyra', 0, -12);
  const u2 = deployHero(battle, 0, 'lyra', 2, -10);
  assert.equal(u1.star, 1);
  assert.equal(u2.star, 1);

  // Enemy also deploys 1★ lyra — must not merge with side 0.
  const enemy = deployHero(battle, 1, 'lyra', 1, 12);
  assert.equal(enemy.star, 1);

  const merged2 = deployHero(battle, 0, 'lyra', 1, -8);
  assert.equal(merged2.star, 2);
  assert.equal(battle.units.filter((u) => u.side === 0 && u.heroId === 'lyra').length, 1);
  assert.equal(merged2.maxHp, battle.heroes.lyra.hp * 1.8);
  assert.equal(merged2.attack, battle.heroes.lyra.attack * 1.8);

  const mergeEvents = battle.events.filter((e) => e.type === 'merge');
  assert.equal(mergeEvents.length, 2);
  assert.deepEqual(
    mergeEvents.map((e) => ({ lane: e.lane, x: e.x, toX: e.toX, value: e.value, targetId: e.targetId })),
    [
      { lane: 0, x: -12, toX: -8, value: 2, targetId: merged2.id },
      { lane: 2, x: -10, toX: -8, value: 2, targetId: merged2.id },
    ],
  );

  // Build another 2★ (does not merge with first 2★ yet — need two 2★).
  deployHero(battle, 0, 'lyra', 0, -11);
  deployHero(battle, 0, 'lyra', 0, -10);
  const second2 = deployHero(battle, 0, 'lyra', 0, -9);
  assert.equal(second2.star, 2);
  assert.equal(battle.units.filter((u) => u.side === 0 && u.heroId === 'lyra').length, 2);

  // Third 2★ formed by dropping 3 more copies chains into 3★.
  deployHero(battle, 0, 'lyra', 2, -11);
  deployHero(battle, 0, 'lyra', 2, -10);
  const star3 = deployHero(battle, 0, 'lyra', 1, -7);
  assert.equal(star3.star, 3);
  assert.equal(battle.units.filter((u) => u.side === 0 && u.heroId === 'lyra').length, 1);
  assert.equal(star3.maxHp, battle.heroes.lyra.hp * 3.24);
  assert.equal(star3.attack, battle.heroes.lyra.attack * 3.24);
  assert.equal(battle.snapshot().ruleset, 'arena-v2');
});

test('unit ability damage/heal/shield scales with star ability multiplier', () => {
  const battle = startArena();
  deployHero(battle, 0, 'solan', 1, -12);
  deployHero(battle, 0, 'solan', 1, -11);
  const solan2 = deployHero(battle, 0, 'solan', 1, -10);
  assert.equal(solan2.star, 2);

  const target = deployHero(battle, 1, 'brann', 1, 10);
  solan2.x = 0;
  target.x = 1;
  target.shield = 0;
  const before = target.hp;
  assert.equal(battle.skill(solan2, battle.heroes.solan, [target]), true);
  // Solan base skill damage 85 × 1.5 (2★ ability mult) = 127.5
  assert.equal(before - target.hp, 85 * 1.5);
});
test('save-store preserves valid arenaCards and admin editor exposes Arena v2 section', () => {
  const saved = parseSave(JSON.stringify({ arenaCards: ARENA_DECK }), defaultContent().gameplay);
  assert.deepEqual(saved.arenaCards, ARENA_DECK);
  const bad = parseSave(JSON.stringify({ arenaCards: ['solan'] }), defaultContent().gameplay);
  assert.equal(bad.arenaCards, undefined);
  const html = gameplayEditor(defaultContent());
  assert.ok(html.includes('id="config-arena"'));
  assert.ok(html.includes('gameplay.arena.stars.health.1'));
});
