import { STEP } from '../../data/index';
import type { Battle } from '../Battle';
import { currentPhase } from './pacing';
export function updateMana(battle: Battle) {
  const phase = battle.arena ? currentPhase(battle.gameplay, battle.time) : {};
  const manaPerSecond =
    'manaPerSecond' in phase ? phase.manaPerSecond : battle.content.rules.manaPerSecond;
  for (const side of [0, 1] as const) {
    battle.mana[side] = Math.min(
      battle.content.rules.maxMana,
      battle.mana[side] + STEP * manaPerSecond * battle.buff(side, undefined, 'mana', 1),
    );
    battle.resonance[side] = Math.min(
      battle.gameplay.resonance.cap,
      battle.resonance[side] + STEP * battle.gameplay.resonance.passive,
    );
  }
}
