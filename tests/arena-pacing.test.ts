import test from 'node:test';
import assert from 'node:assert/strict';
import { arenaBattle } from '../src/core/arena-battle';
import { cycleBattle } from '../src/core/cycle-battle';
import { currentPhase } from '../src/core/systems/pacing';
import { DEFAULT_ARENA_DECK, DEFAULT_CARD_DECK, ENEMY_ARENA_DECK, ENEMY_CARD_DECK } from '../src/data/card-decks';
import { defaultContent, validateContent } from '../src/data/content';
import { composeRuleModules, extractRuleModules, migrateRuleModule } from '../src/data/rule-modules';
import { STEP } from '../src/data/rules';

function setupArena(content = defaultContent()) {
  const b = arenaBattle(DEFAULT_ARENA_DECK.slice(), content, 101, ENEMY_ARENA_DECK.slice());
  b.aiEnabled = false;
  b.mulligan(0, []);
  b.mulligan(1, []);
  b.start();
  return b;
}

function holdCard(b: ReturnType<typeof setupArena>, side: 0 | 1, id: string) {
  const draw = b.drawDecks![side];
  const inHand = draw.hand.find((c) => c.id === id);
  if (inHand) return inHand;
  const pIdx = draw.pile.indexOf(id);
  if (pIdx >= 0) {
    [draw.hand[0].id, draw.pile[pIdx]] = [draw.pile[pIdx], draw.hand[0].id];
    return draw.hand[0];
  }
  const dIdx = draw.discard.indexOf(id);
  assert.ok(dIdx >= 0, `Card ${id} missing from deck`);
  [draw.hand[0].id, draw.discard[dIdx]] = [draw.discard[dIdx], draw.hand[0].id];
  return draw.hand[0];
}

test('arena-v2 mana regeneration scales by pacing phase (0.7 / 1.05 / 2.1)', () => {
  const b = setupArena();
  assert.equal(currentPhase(b.gameplay, 30).id, 'opening');
  assert.equal(currentPhase(b.gameplay, 90).id, 'clash');
  assert.equal(currentPhase(b.gameplay, 150).id, 'double');

  b.tick = 600;
  b.time = 600 * STEP;
  b.mana[0] = 0;
  for (let i = 0; i < 20; i++) b.step();
  assert.ok(Math.abs(b.mana[0] - 0.7) < 1e-6, `Expected 0.7 mana at 30s, got ${b.mana[0]}`);

  b.tick = 1800;
  b.time = 1800 * STEP;
  b.mana[0] = 0;
  for (let i = 0; i < 20; i++) b.step();
  assert.ok(Math.abs(b.mana[0] - 1.05) < 1e-6, `Expected 1.05 mana at 90s, got ${b.mana[0]}`);

  b.tick = 3000;
  b.time = 3000 * STEP;
  b.mana[0] = 0;
  for (let i = 0; i < 20; i++) b.step();
  assert.ok(Math.abs(b.mana[0] - 2.1) < 1e-6, `Expected 2.1 mana at 150s, got ${b.mana[0]}`);
});

test('arena-v2 hero global cooldown scales by pacing phase (2.6s / 2.0s / 1.4s)', () => {
  const b = setupArena();

  b.tick = 600;
  b.time = 30;
  b.mana[0] = 10;
  const c1 = holdCard(b, 0, 'solan');
  assert.equal(b.play(0, 'solan', 1, -10, c1.uid), null);
  assert.ok(Math.abs(b.cooldowns[0].solan - (30 + 2.6)) < 1e-6);

  b.tick = 1800;
  b.time = 90;
  b.mana[0] = 10;
  const c2 = holdCard(b, 0, 'lyra');
  assert.equal(b.play(0, 'lyra', 1, -10, c2.uid), null);
  assert.ok(Math.abs(b.cooldowns[0].lyra - (90 + 2.0)) < 1e-6);

  b.tick = 3000;
  b.time = 150;
  b.mana[0] = 10;
  const c3 = holdCard(b, 0, 'ezran');
  assert.equal(b.play(0, 'ezran', 1, -10, c3.uid), null);
  assert.ok(Math.abs(b.cooldowns[0].ezran - (150 + 1.4)) < 1e-6);
});

test('arena-v2 applies spell overrides while cycle-v1 retains original spells', () => {
  const content = defaultContent();
  const arena = arenaBattle(DEFAULT_ARENA_DECK.slice(), content, 1, ENEMY_ARENA_DECK.slice());
  const cycle = cycleBattle(DEFAULT_CARD_DECK.slice(), content, 1, ENEMY_CARD_DECK.slice());

  assert.equal(arena.gameplay.spells.wind.effects[0].amount, 60);
  assert.equal(arena.gameplay.spells.wind.effects[1].amount, 3);
  assert.equal(arena.gameplay.spells.fire.effects[0].amount, 70);
  assert.equal(arena.gameplay.spells.lightning.effects[0].amount, 330);
  assert.equal(arena.gameplay.spells.ice.effects[0].amount, 90);
  assert.equal(arena.gameplay.spells.ice.effects[1].duration, 2.5);
  assert.equal(arena.gameplay.spells.heal.effects[0].percentMaxHp, 0.3);
  assert.equal(arena.gameplay.spells.shield.effects[0].capPercentMaxHp, 0.5);
  assert.equal(arena.gameplay.spells.weaken.effects[0].amount, 0.65);
  assert.equal(arena.gameplay.spells.haste.effects[0].amount, 1.4);

  assert.equal(cycle.gameplay.spells.wind.effects[0].amount, 20);
  assert.equal(cycle.gameplay.spells.wind.effects[1].amount, 2);
  assert.equal(cycle.gameplay.spells.fire.effects[0].amount, 45);
  assert.equal(cycle.gameplay.spells.lightning.effects[0].amount, 110);
  assert.equal(cycle.gameplay.spells.ice.effects[0].amount, 35);
  assert.equal(cycle.gameplay.spells.heal.effects[0].percentMaxHp, undefined);
  assert.equal(cycle.gameplay.spells.shield.effects[0].cap, 200);
});

test('lightning damages enemy tower and core at 35% without applying non-damage effects', () => {
  const deck = [...DEFAULT_ARENA_DECK.slice(0, 13), 'lightning'];
  const content = defaultContent();
  const b = arenaBattle(deck, content, 7, ENEMY_ARENA_DECK.slice());
  b.aiEnabled = false;
  b.mulligan(0, []);
  b.mulligan(1, []);
  b.start();

  const enemyTower = b.towers.find((t) => t.side === 1 && t.lane === 1)!;
  const startTowerHp = enemyTower.hp;
  b.mana[0] = 10;
  const l1 = holdCard(b, 0, 'lightning');
  assert.equal(b.cast(0, 'lightning', 1, enemyTower.x, l1.uid), null);
  for (let i = 0; i < 13; i++) b.step();
  // 330 * 0.35 = 115.5
  assert.ok(Math.abs(startTowerHp - enemyTower.hp - 115.5) < 1e-6);

  // Enemy core at +coreX (14)
  b.cooldowns[0].lightning = 0;
  b.mana[0] = 10;
  const startCore = b.cores[1];
  const l2 = holdCard(b, 0, 'lightning');
  assert.equal(b.cast(0, 'lightning', 1, b.gameplay.board.coreX, l2.uid), null);
  for (let i = 0; i < 13; i++) b.step();
  assert.ok(Math.abs(startCore - b.cores[1] - 115.5) < 1e-6);

  // Non-damage spell (heal) never affects structures
  b.mana[0] = 10;
  const h1 = holdCard(b, 0, 'heal');
  assert.equal(b.cast(0, 'heal', 1, enemyTower.x, h1.uid), null);
  for (let i = 0; i < 10; i++) b.step();
  assert.ok(Math.abs(startTowerHp - enemyTower.hp - 115.5) < 1e-6);
});

test('heal adds 60 + 30% maxHp and shield adds 60 + 25% maxHp capped at min(cap, 50% maxHp) on 3-star unit', () => {
  const b = setupArena();
  for (let i = 0; i < 9; i++) {
    b.mana[0] = 10;
    b.cooldowns[0].solan = 0;
    const sc = holdCard(b, 0, 'solan');
    assert.equal(b.play(0, 'solan', 1, -10, sc.uid), null);
  }
  const solan3 = b.units.find((u) => u.side === 0 && u.heroId === 'solan')!;
  assert.equal(solan3.star, 3);
  solan3.speed = 0;
  solan3.shield = 0;
  solan3.hp = 100;

  // Heal: 60 + 0.30 * maxHp
  b.mana[0] = 10;
  const healCard = holdCard(b, 0, 'heal');
  assert.equal(b.cast(0, 'heal', 1, solan3.x, healCard.uid), null);
  for (let i = 0; i < 6; i++) b.step();
  const expectedHeal = 60 + 0.3 * solan3.maxHp;
  assert.ok(Math.abs(solan3.hp - (100 + expectedHeal)) < 1e-4);

  // Shield: 60 + 0.25 * maxHp, capped at 0.5 * maxHp
  b.mana[0] = 10;
  const sh1 = holdCard(b, 0, 'shield');
  assert.equal(b.cast(0, 'shield', 1, solan3.x, sh1.uid), null);
  for (let i = 0; i < 5; i++) b.step();
  const firstShield = 60 + 0.25 * solan3.maxHp;
  assert.ok(Math.abs(solan3.shield - firstShield) < 1e-4);

  b.mana[0] = 10;
  b.cooldowns[0].shield = 0;
  const sh2 = holdCard(b, 0, 'shield');
  assert.equal(b.cast(0, 'shield', 1, solan3.x, sh2.uid), null);
  for (let i = 0; i < 5; i++) b.step();
  assert.ok(Math.abs(solan3.shield - 0.5 * solan3.maxHp) < 1e-4);

  // Explicit cap lower than 0.5 * maxHp wins: min(cap, 0.5 * maxHp)
  b.gameplay.spells.shield.effects[0].cap = 400;
  solan3.shield = 300;
  b.mana[0] = 10;
  b.cooldowns[0].shield = 0;
  const sh3 = holdCard(b, 0, 'shield');
  assert.equal(b.cast(0, 'shield', 1, solan3.x, sh3.uid), null);
  for (let i = 0; i < 5; i++) b.step();
  assert.ok(Math.abs(solan3.shield - 400) < 1e-4);
});

test('old arena config without pacing/spells/spellStructureMultiplier preserves legacy behavior and migrates via rule-modules', () => {
  const legacyArenaContent = defaultContent();
  delete legacyArenaContent.gameplay!.arena!.pacing;
  delete legacyArenaContent.gameplay!.arena!.spells;
  delete legacyArenaContent.gameplay!.arena!.spellStructureMultiplier;
  validateContent(legacyArenaContent);

  const deck = [...DEFAULT_ARENA_DECK.slice(0, 13), 'lightning'];
  const b = arenaBattle(deck, legacyArenaContent, 101, ENEMY_ARENA_DECK.slice());
  b.aiEnabled = false;
  b.mulligan(0, []);
  b.mulligan(1, []);
  b.start();
  assert.deepEqual(currentPhase(b.gameplay, 30), {});

  // Mana uses rules.manaPerSecond (1.05) and cooldown uses rules.cardCooldown (1.8)
  b.mana[0] = 0;
  for (let i = 0; i < 20; i++) b.step();
  assert.ok(Math.abs(b.mana[0] - b.content.rules.manaPerSecond) < 1e-6);

  b.mana[0] = 10;
  const sc = holdCard(b, 0, 'solan');
  assert.equal(b.play(0, 'solan', 1, -10, sc.uid), null);
  assert.ok(Math.abs(b.cooldowns[0].solan - (b.time + b.content.rules.cardCooldown)) < 1e-6);

  // Spells stay at base values and do not hit towers
  assert.equal(b.gameplay.spells.wind.effects[0].amount, 20);
  const enemyTower = b.towers.find((t) => t.side === 1 && t.lane === 1)!;
  const startHp = enemyTower.hp;
  b.mana[0] = 10;
  const lc = holdCard(b, 0, 'lightning');
  assert.equal(b.cast(0, 'lightning', 1, enemyTower.x, lc.uid), null);
  for (let i = 0; i < 15; i++) b.step();
  assert.equal(enemyTower.hp, startHp);

  // Rule module v1 -> v2 migration fills pacing, spellStructureMultiplier, and spells
  const modules = extractRuleModules(legacyArenaContent).map((m) =>
    m.id === 'arena' ? { ...m, schemaVersion: 1 } : m,
  );
  const migratedArena = migrateRuleModule(modules.find((m) => m.id === 'arena')!);
  assert.equal(migratedArena.schemaVersion, 2);
  const composed = composeRuleModules(legacyArenaContent, modules);
  assert.equal(composed.gameplay!.arena!.pacing!.phases.length, 3);
  assert.equal(composed.gameplay!.arena!.spellStructureMultiplier, 0.35);
  assert.equal(composed.gameplay!.arena!.spells!.lightning!.effects![0].amount, 330);
});
