import test from 'node:test';
import assert from 'node:assert/strict';
import { arenaBattle } from '../src/core/arena-battle';
import { defaultContent, validateContent } from '../src/data/content';

const DECK = [
  'solan',
  'solan',
  'solan',
  'aurelia',
  'brann',
  'brann',
  'kael',
  'kael',
  'lyra',
  'nyx',
  'wind',
  'fire',
  'heal',
  'shield',
];

function setup() {
  const c = defaultContent();
  const b = arenaBattle(DECK, c, 7, DECK);
  b.mulligan(0, []);
  b.mulligan(1, []);
  b.start();
  b.aiEnabled = false;
  return b;
}

function hold(b: ReturnType<typeof setup>, side: 0 | 1, id: string) {
  const draw = b.drawDecks![side];
  const existing = draw.hand.find((card) => card.id === id);
  if (existing) return existing;
  const i = draw.pile.indexOf(id);
  assert.ok(i >= 0, `Card ${id} missing from hand/pile`);
  [draw.hand[0].id, draw.pile[i]] = [draw.pile[i], draw.hand[0].id];
  return draw.hand[0];
}

function deploy(b: ReturnType<typeof setup>, side: 0 | 1, id: string, x = side === 0 ? -10 : 10) {
  const card = hold(b, side, id);
  b.mana[side] = 10;
  b.cooldowns[side][id] = 0;
  assert.equal(b.play(side, id, 1, x, card.uid), null);
  return b.units.find((u) => u.side === side && u.heroId === id && u.x === x)!;
}

test('field synergies activate tiers 2/4/6 dynamically as units enter and die without stacking lower tiers', () => {
  const b = setup();
  // 1 dawn unit: no tier active
  const s1 = deploy(b, 0, 'solan', -12);
  assert.equal(b.has(0, 'dawn'), false);
  assert.equal(s1.shield, 0);

  // 2nd dawn unit (aurelia): dawn tier 2 (40 shield) activates for new unit; not stacked with anything else
  const a1 = deploy(b, 0, 'aurelia', -11);
  assert.equal(b.has(0, 'dawn'), true);
  assert.equal(a1.shield, 40);
  // Shield is granted only on spawn, not retroactively to s1 across ticks
  b.step();
  assert.equal(s1.shield, 0);

  // 4 guardians on field: tier 4 (×1.4 HP, NOT ×1.2 × 1.4)
  const g1 = deploy(b, 0, 'brann', -10);
  const g2 = deploy(b, 0, 'kael', -9);
  assert.equal(g1.maxHp, b.heroes.brann.hp * 1.2);
  const g3 = deploy(b, 0, 'brann', -8);
  const g4 = deploy(b, 0, 'kael', -7);
  assert.ok(Math.abs(g1.maxHp - b.heroes.brann.hp * 1.4) < 1e-6);
  assert.ok(Math.abs(g4.maxHp - b.heroes.kael.hp * 1.4) < 1e-6);

  // Set g1 to 1 HP before losing tier 4 -> rescaling down must never kill g1 (hp >= 1)
  g1.hp = 1;
  g3.hp = 0;
  g4.hp = 0;
  b.step();
  assert.ok(Math.abs(g1.maxHp - b.heroes.brann.hp * 1.2) < 1e-6);
  assert.ok(g1.hp >= 1);
  assert.ok(g2.hp > 0);
});

test('AI prefers deploying a hero that completes a merge when two 1-star copies are alive', () => {
  const b = setup();
  deploy(b, 1, 'solan', 12);
  deploy(b, 1, 'solan', 11);
  b.mana[1] = 10;
  b.cooldowns[1].solan = 0;
  b.arena!.ai.mergeBonus = 100;
  b.gameplay.ai.cardRandom = 0;
  hold(b, 1, 'solan');
  b.ai(1);
  assert.ok(b.units.some((u) => u.side === 1 && u.heroId === 'solan' && u.star === 2));
});

test('arena gameplay validation rejects malformed tiers, star multipliers, and draft order', () => {
  const c1 = defaultContent();
  c1.gameplay!.arena!.stars.health = [1, 2] as unknown as [number, number, number];
  assert.throws(() => validateContent(c1), /Gameplay/);

  const c2 = defaultContent();
  c2.gameplay!.arena!.tiers.dawn[1].required = 2; // not strictly increasing
  assert.throws(() => validateContent(c2), /Gameplay/);

  const c3 = defaultContent();
  c3.gameplay!.arena!.draft.order = [0, 1]; // wrong length for picks=5
  assert.throws(() => validateContent(c3), /Gameplay/);
});
