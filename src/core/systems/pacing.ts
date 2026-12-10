import type { ArenaPacingPhase, GameplayConfig } from '../../data/gameplay';

/** Returns the active pacing phase for `time`, or `{}` when pacing is absent or empty. */
export function currentPhase(
  gameplay: GameplayConfig | undefined,
  time: number,
): ArenaPacingPhase | Record<string, never> {
  const phases = gameplay?.arena?.pacing?.phases;
  if (!phases || phases.length === 0) return {};
  let best: ArenaPacingPhase | undefined;
  for (const phase of phases) {
    if (phase.fromSec <= time && (!best || phase.fromSec >= best.fromSec)) {
      best = phase;
    }
  }
  return best ?? {};
}

