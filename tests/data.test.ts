import test from 'node:test';
import assert from 'node:assert/strict';
import { validateGameData } from '../src/data/validate.ts';
import { ABILITIES } from '../src/data/abilities.ts';
import { HEROES } from '../src/data/heroes.ts';
import { CHAPTER_ONE } from '../src/data/story.ts';
import { defaultContent, validateContent } from '../src/data/content.ts';
import { DEFAULT_ARENA_DECK, DEFAULT_CARD_DECK, ENEMY_ARENA_DECK } from '../src/data/card-decks.ts';
import { arenaDeckError } from '../src/data/gameplay/deck.ts';
import { cycleBattle } from '../src/core/cycle-battle.ts';
import { arenaBattle } from '../src/core/arena-battle.ts';

test('all twenty catalog heroes have valid reusable ability definitions',()=>{
  assert.doesNotThrow(validateGameData);
  assert.deepEqual(Object.keys(ABILITIES).sort(),HEROES.map(hero=>hero.id).sort());
});
test('twenty-hero catalog is balanced 4 per origin/role and arena starter decks are valid', () => {
  const originCounts = new Map<string, number>();
  const roleCounts = new Map<string, number>();
  for (const h of HEROES) {
    originCounts.set(h.origin, (originCounts.get(h.origin) ?? 0) + 1);
    roleCounts.set(h.role, (roleCounts.get(h.role) ?? 0) + 1);
  }
  assert.deepEqual([...originCounts.values()], [4, 4, 4, 4, 4]);
  assert.deepEqual([...roleCounts.values()], [4, 4, 4, 4, 4]);
  const g = defaultContent().gameplay!;
  assert.equal(arenaDeckError(DEFAULT_ARENA_DECK, g), null);
  assert.equal(arenaDeckError(ENEMY_ARENA_DECK, g), null);
});
test('historical 10-hero content snapshots remain valid for cycleBattle while arenaBattle rejects missing heroes', () => {
  const legacy10 = defaultContent();
  legacy10.heroes = legacy10.heroes.slice(0, 10);
  const keep = new Set(legacy10.heroes.map((h) => h.id));
  legacy10.abilities = Object.fromEntries(Object.entries(legacy10.abilities).filter(([id]) => keep.has(id)));
  legacy10.items = legacy10.items.filter((i) => keep.has(i.heroId));
  assert.doesNotThrow(() => validateContent(legacy10));
  assert.doesNotThrow(() => cycleBattle(DEFAULT_CARD_DECK, legacy10, 1));
  const arenaDeckWithSeren = ['seren', ...DEFAULT_CARD_DECK.slice(1)];
  assert.throws(() => arenaBattle(arenaDeckWithSeren, legacy10, 1), /catalog/);
});
test('invalid ability data is detected before the renderer boots',()=>{
  const old=ABILITIES.solan.effects[0].amount;
  try { ABILITIES.solan.effects[0].amount=NaN;assert.throws(validateGameData,/kỹ năng/); }
  finally { ABILITIES.solan.effects[0].amount=old; }
});
test('original Aetherfall lore remains separate from combat rules',()=>{
  assert.equal(CHAPTER_ONE.mission,'Thung lũng Khởi Nguyên');
  assert.ok(CHAPTER_ONE.paragraphs.join(' ').includes('Elyndra'));
  assert.ok(CHAPTER_ONE.paragraphs.join(' ').includes('lõi Aether'));
});
