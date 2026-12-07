import { SPELLS, type SpellId } from '../spells';
import { defaultGameplay } from './defaults';
import { deckError } from './deck';
import type { GameplayConfig, SpellConfig, SpellEffect, TraitId } from './types';

export function validateGameplay(value: unknown, maxMana: number) {
  const g = value as GameplayConfig;
  const fail = (path: string): never => {
    throw new Error(`Gameplay ${path} không hợp lệ.`);
  };
  if (!g || g.version !== 1) fail('version');
  const n = (v: unknown, path: string, min = 0, max = 10000, integer = false) => {
    if (
      typeof v !== 'number' ||
      !Number.isFinite(v) ||
      v < min ||
      v > max ||
      (integer && !Number.isInteger(v))
    )
      fail(path);
  };
  const object = (v: unknown, path: string, keys: string[]) => {
    if (!v || typeof v !== 'object' || Array.isArray(v) || Object.keys(v).some((k) => !keys.includes(k)))
      fail(path);
  };
  const template = defaultGameplay();
  object(g, '', Object.keys(template));
  n(g.startingMana, 'startingMana', 0, maxMana);
  for (const group of ['deck', 'board', 'combat', 'resonance', 'ai', 'match', 'collection'] as const) {
    object(g[group], group, Object.keys(template[group]));
    for (const [key, expected] of Object.entries(template[group])) {
      const actual = (g[group] as unknown as Record<string, unknown>)[key];
      if (typeof expected === 'number')
        n(actual, `${group}.${key}`, group === 'board' && key === 'minX' ? -14 : 0);
      if (typeof expected === 'boolean' && typeof actual !== 'boolean') fail(`${group}.${key}`);
    }
  }
  const d = g.deck;
  for (const k of ['size', 'handSize', 'minHeroes', 'minSpells', 'maxCopies', 'mulligan'] as const)
    n(d[k], `deck.${k}`, 0, 54, true);
  if (
    d.maxCopies < 1 ||
    d.maxCopies > 3 ||
    d.size < 2 ||
    d.handSize < 2 ||
    d.handSize > 10 ||
    d.handSize > d.size ||
    d.minHeroes + d.minSpells > d.handSize ||
    d.mulligan > d.handSize ||
    d.mulligan > d.size - d.handSize
  )
    fail('deck composition');
  if (d.minHeroes < 1 || d.minSpells < 1) fail('deck opening minimum');
  const b = g.board;
  if (
    b.minX !== -b.maxX ||
    b.maxX < 7 ||
    b.maxX > 14 ||
    b.spawnMin <= 0 ||
    b.spawnMax > b.maxX ||
    b.spawnMin >= b.spawnMax ||
    b.spawnX < b.spawnMin ||
    b.spawnX > b.spawnMax ||
    b.quickSpawnX < b.spawnMin ||
    b.quickSpawnX > b.spawnMax ||
    b.towerX < b.spawnMin ||
    b.towerX > b.spawnMax ||
    b.coreX < b.towerX ||
    b.coreX > b.maxX ||
    b.halfWidth <= 0 ||
    b.halfWidth > 1.7
  )
    fail('board');
  if (
    !g.resonance.cap ||
    g.match.openingSeconds > 120 ||
    g.match.reconnectSeconds < 1 ||
    g.match.reconnectSeconds > 300 ||
    g.match.maximumSeconds < 30 ||
    g.match.maximumSeconds > 1800 ||
    !['damage-seeded', 'damage-player0'].includes(g.match.tieBreak)
  )
    fail('match/resonance');
  n(g.collection.initialGold, 'collection.initialGold', 0, 1000000, true);
  n(g.collection.maxLevel, 'collection.maxLevel', 1, 10, true);
  n(g.collection.copiesPerLevel, 'collection.copiesPerLevel', 1, 100, true);
  n(g.collection.chestDraws, 'collection.chestDraws', 1, 20, true);
  for (const k of ['firstDecision', 'storyInterval', 'normalInterval', 'hardInterval'] as const)
    n(g.ai[k], `ai.${k}`, 0.05, 60);
  n(g.ai.threatDistance, 'ai.threatDistance', 1, 100);
  const validateSpellEffect = (e: SpellEffect, path: string) => {
    object(e, path, ['kind', 'amount', 'duration', 'cap', 'percentMaxHp', 'capPercentMaxHp', 'stacking']);
    if (!['damage', 'heal', 'shield', 'slow', 'stun', 'freeze', 'push', 'weaken', 'haste'].includes(e.kind))
      fail(`${path}.kind`);
    n(
      e.amount,
      `${path}.amount`,
      ['haste'].includes(e.kind) ? 0.05 : 0,
      ['slow', 'weaken'].includes(e.kind) ? 1 : e.kind === 'haste' ? 5 : 10000,
    );
    if (['slow', 'stun', 'freeze', 'weaken', 'haste'].includes(e.kind))
      n(e.duration, `${path}.duration`, 0.05, 60);
    else if (e.duration !== undefined) n(e.duration, `${path}.duration`, 0, 60);
    if (e.cap !== undefined) n(e.cap, `${path}.cap`);
    if (e.percentMaxHp !== undefined) n(e.percentMaxHp, `${path}.percentMaxHp`, 0, 10);
    if (e.capPercentMaxHp !== undefined) n(e.capPercentMaxHp, `${path}.capPercentMaxHp`, 0, 10);
    if (e.stacking !== undefined && !['refresh', 'ignore-active'].includes(e.stacking))
      fail(`${path}.stacking`);
  };
  const validateSpellFields = (s: Partial<SpellConfig>, id: SpellId, path: string, requireAll: boolean) => {
    object(s, path, Object.keys(template.spells[id]));
    if (requireAll || s.id !== undefined) {
      if (s.id !== id) fail(path);
    }
    if ((requireAll || s.enabled !== undefined) && typeof s.enabled !== 'boolean') fail(path);
    if ((requireAll || s.target !== undefined) && !['enemy', 'ally', 'all'].includes(s.target as string))
      fail(path);
    if ((requireAll || s.color !== undefined) && !/^#[a-f\d]{6}$/i.test(s.color as string)) fail(path);
    for (const k of ['name', 'description', 'icon'] as const)
      if (
        (requireAll || s[k] !== undefined) &&
        (typeof s[k] !== 'string' || !s[k]!.length || s[k]!.length > 1000)
      )
        fail(`${path}.${k}`);
    if (requireAll || s.cost !== undefined) n(s.cost, `${path}.cost`, 0, maxMana, true);
    if (requireAll || s.cooldown !== undefined) n(s.cooldown, `${path}.cooldown`, 0, 120);
    if (requireAll || s.radius !== undefined) n(s.radius, `${path}.radius`, 0.05, 28);
    if (requireAll || s.warning !== undefined) n(s.warning, `${path}.warning`, 0, 10);
    if (requireAll || s.duration !== undefined) n(s.duration, `${path}.duration`, 0, 60);
    if (requireAll || s.effects !== undefined) {
      if (!Array.isArray(s.effects) || !s.effects.length || s.effects.length > 10) fail(`${path}.effects`);
      for (const e of s.effects!) validateSpellEffect(e, `${path}.effect`);
    }
  };
  object(g.spells, 'spells', Object.keys(SPELLS));
  for (const id of Object.keys(SPELLS) as SpellId[]) {
    validateSpellFields(g.spells[id], id, `spells.${id}`, true);
  }
  const validateSynergyEffects = (effects: unknown, path: string) => {
    if (!Array.isArray(effects) || effects.length > 10) fail(path);
    for (const e of effects as { kind: string; amount: number; duration?: number }[]) {
      object(e, `${path}.effect`, ['kind', 'amount', 'duration']);
      if (
        ![
          'shield',
          'health',
          'attack',
          'attackSpeed',
          'skillCooldown',
          'mana',
          'regeneration',
          'slowOnHit',
        ].includes(e.kind)
      )
        fail(`${path}.effect.kind`);
      n(e.amount, `${path}.effect.amount`, 0, e.kind === 'slowOnHit' ? 1 : 10000);
      if (['health', 'attackSpeed', 'skillCooldown', 'mana'].includes(e.kind) && e.amount <= 0)
        fail(`${path}.effect.amount`);
      if (e.kind === 'slowOnHit') n(e.duration, `${path}.effect.duration`, 0.05, 60);
    }
  };
  object(g.synergies, 'synergies', Object.keys(template.synergies));
  for (const id of Object.keys(template.synergies) as TraitId[]) {
    const s = g.synergies[id];
    object(s, `synergies.${id}`, ['required', 'scope', 'effects']);
    n(s.required, `synergies.${id}.required`, 1, 54, true);
    if (!['team', 'members'].includes(s.scope)) fail(`synergies.${id}`);
    validateSynergyEffects(s.effects, `synergies.${id}`);
  }
  if (g.arena !== undefined) {
    const a = g.arena;
    const at = template.arena!;
    object(a, 'arena', Object.keys(at));
    n(a.heroCopies, 'arena.heroCopies', 1, 10, true);
    n(a.spellCopies, 'arena.spellCopies', 1, 10, true);
    object(a.stars, 'arena.stars', Object.keys(at.stars));
    if (typeof a.stars.enabled !== 'boolean') fail('arena.stars.enabled');
    n(a.stars.mergeCount, 'arena.stars.mergeCount', 2, 5, true);
    n(a.stars.maxStar, 'arena.stars.maxStar', 2, 3, true);
    for (const k of ['health', 'attack', 'ability'] as const) {
      const arr = a.stars[k];
      if (!Array.isArray(arr) || arr.length !== 3) fail(`arena.stars.${k}`);
      for (const v of arr) n(v, `arena.stars.${k}`, 0.01, 100);
    }
    if (a.synergyMode !== 'field') fail('arena.synergyMode');
    object(a.tiers, 'arena.tiers', Object.keys(template.synergies));
    for (const id of Object.keys(template.synergies) as TraitId[]) {
      const list = a.tiers[id];
      if (!Array.isArray(list) || list.length < 1 || list.length > 5) fail(`arena.tiers.${id}`);
      let prev = 0;
      for (const tier of list) {
        object(tier, `arena.tiers.${id}`, ['required', 'effects']);
        n(tier.required, `arena.tiers.${id}.required`, 1, 54, true);
        if (tier.required <= prev) fail(`arena.tiers.${id}.required`);
        prev = tier.required;
        validateSynergyEffects(tier.effects, `arena.tiers.${id}`);
      }
    }
    object(a.draft, 'arena.draft', Object.keys(at.draft));
    n(a.draft.bans, 'arena.draft.bans', 0, 10, true);
    n(a.draft.picks, 'arena.draft.picks', 1, 10, true);
    n(a.draft.copiesPerPick, 'arena.draft.copiesPerPick', 1, a.heroCopies, true);
    n(a.draft.banSeconds, 'arena.draft.banSeconds', 5, 120);
    n(a.draft.pickSeconds, 'arena.draft.pickSeconds', 5, 120);
    if (a.draft.aiThinkSeconds !== undefined)
      n(a.draft.aiThinkSeconds, 'arena.draft.aiThinkSeconds', 0.05, 5.0);
    if (
      !Array.isArray(a.draft.order) ||
      a.draft.order.length !== a.draft.picks * 2 ||
      a.draft.order.some((side) => side !== 0 && side !== 1)
    )
      fail('arena.draft.order');
    object(a.ai, 'arena.ai', Object.keys(at.ai));
    n(a.ai.mergeBonus, 'arena.ai.mergeBonus', 0, 100);
    if (a.pacing !== undefined) {
      object(a.pacing, 'arena.pacing', ['phases']);
      if (!Array.isArray(a.pacing.phases) || !a.pacing.phases.length || a.pacing.phases.length > 10)
        fail('arena.pacing.phases');
      let prevFrom = -1;
      for (const p of a.pacing.phases) {
        object(p, 'arena.pacing.phase', ['fromSec', 'manaPerSecond', 'cardCooldown', 'id', 'label']);
        n(p.fromSec, 'arena.pacing.phase.fromSec', 0, 1800);
        if (p.fromSec <= prevFrom) fail('arena.pacing.phase.fromSec');
        prevFrom = p.fromSec;
        n(p.manaPerSecond, 'arena.pacing.phase.manaPerSecond', 0, 100);
        n(p.cardCooldown, 'arena.pacing.phase.cardCooldown', 0, 60);
        if (typeof p.id !== 'string' || !p.id.length || p.id.length > 64) fail('arena.pacing.phase.id');
        if (typeof p.label !== 'string' || !p.label.length || p.label.length > 100)
          fail('arena.pacing.phase.label');
      }
    }
    if (a.spellStructureMultiplier !== undefined)
      n(a.spellStructureMultiplier, 'arena.spellStructureMultiplier', 0, 10);
    if (a.spells !== undefined) {
      object(a.spells, 'arena.spells', Object.keys(SPELLS));
      for (const [id, override] of Object.entries(a.spells)) {
        if (!override) fail(`arena.spells.${id}`);
        validateSpellFields(override, id as SpellId, `arena.spells.${id}`, false);
      }
    }
  }
  for (const key of ['defaultCards', 'aiCards'] as const) {
    const error = deckError(d[key], g);
    if (error) throw new Error(`Gameplay deck.${key}: ${error}`);
  }
}
