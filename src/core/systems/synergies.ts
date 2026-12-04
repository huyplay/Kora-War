import type { TraitId } from '../../data/gameplay';
import type { Battle } from '../Battle';
import type { Side } from '../types';

export interface ActiveTierInfo {
  id: TraitId;
  count: number;
  tier: number;
  required: number;
}

/** Arena v2: count living units on the field per origin/role and rescale affected stats. */
export function updateFieldSynergies(battle: Battle) {
  if (!battle.arena) return;
  for (const side of [0, 1] as const) {
    const counts: Record<string, number> = {};
    for (const u of battle.units) {
      if (u.side !== side || u.hp <= 0) continue;
      const h = battle.heroes[u.heroId];
      if (!h) continue;
      counts[h.origin] = (counts[h.origin] || 0) + 1;
      counts[h.role] = (counts[h.role] || 0) + 1;
    }
    battle.synergies[side] = counts;
  }
  for (const u of battle.units) {
    if (u.hp <= 0) continue;
    const baseHp = u.baseMaxHp ?? battle.heroes[u.heroId].hp;
    const baseAtk = u.baseAttack ?? battle.heroes[u.heroId].attack;
    const newMaxHp = battle.buff(u.side, u.heroId, 'health', baseHp);
    if (Math.abs(newMaxHp - u.maxHp) > 1e-6) {
      u.hp = Math.min(newMaxHp, Math.max(1, u.hp * (newMaxHp / u.maxHp)));
      u.maxHp = newMaxHp;
    }
    u.attack = battle.buff(u.side, u.heroId, 'attack', baseAtk);
  }
}

export function activeArenaTiers(battle: Battle, side: Side): ActiveTierInfo[] {
  if (!battle.arena) return [];
  const counts = battle.synergies[side] || {};
  const list: ActiveTierInfo[] = [];
  for (const [id, tiers] of Object.entries(battle.arena.tiers) as [
    TraitId,
    { required: number }[],
  ][]) {
    const count = counts[id] || 0;
    let tier = 0;
    let required = tiers[0]?.required ?? 0;
    for (let i = 0; i < tiers.length; i++) {
      if (count >= tiers[i].required) {
        tier = i + 1;
        required = tiers[i].required;
      }
    }
    if (tier > 0) list.push({ id, count, tier, required });
  }
  return list;
}

