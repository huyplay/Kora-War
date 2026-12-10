import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defaultContent } from '../src/data/content';
import {
  DEFAULT_ARENA_DECK,
  DEFAULT_CARD_DECK,
  ENEMY_ARENA_DECK,
  ENEMY_CARD_DECK,
} from '../src/data/card-decks';
import { arenaBattle } from '../src/core/arena-battle';
import { cycleBattle } from '../src/core/cycle-battle';
import { Draft, aiDraftBans, aiDraftChoice } from '../src/core/draft';
import { isSpell } from '../src/data/spells';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const outPath = resolve(root, 'godot/tests/fixtures/golden.json');
const content = defaultContent();

interface ActionRecord {
  tick: number;
  kind: 'play' | 'cast' | 'pulse';
  side: 0;
  cardId: string;
  lane: number;
  x: number;
  uid?: number;
}

function runScriptedBattle(
  mode: 'arena-v2' | 'cycle-v1',
  seed: number,
  ticks: number,
  mulliganPlayerUids: number[],
) {
  const playerCards = mode === 'arena-v2' ? DEFAULT_ARENA_DECK.slice() : DEFAULT_CARD_DECK.slice();
  const enemyCards = mode === 'arena-v2' ? ENEMY_ARENA_DECK.slice() : ENEMY_CARD_DECK.slice();
  const battle =
    mode === 'arena-v2'
      ? arenaBattle(playerCards, content, seed, enemyCards, 'normal')
      : cycleBattle(playerCards, content, seed, enemyCards, 'normal');

  battle.mulligan(0, mulliganPlayerUids);
  battle.mulligan(1, []);
  battle.start();

  const actions: ActionRecord[] = [];
  for (let t = 0; t < ticks && battle.phase === 'playing'; t++) {
    battle.step();
    // Scripted side-0 actions every 35 ticks to test player deploy, spells, merges & synergies
    if (battle.tick % 35 === 0) {
      const lane = (battle.tick / 35) % 3;
      const hand = battle.hands[0];
      const heroCard = hand.find((c) => !isSpell(c.id) && battle.canPlay(0, c.id, lane, -10.5, c.uid) === null);
      if (heroCard) {
        const err = battle.play(0, heroCard.id, lane, -10.5, heroCard.uid);
        if (!err) {
          actions.push({
            tick: battle.tick,
            kind: 'play',
            side: 0,
            cardId: heroCard.id,
            lane,
            x: -10.5,
            uid: heroCard.uid,
          });
        }
      } else {
        const spellCard = hand.find((c) => isSpell(c.id) && battle.canCast(0, c.id, lane, 2.0, c.uid) === null);
        if (spellCard) {
          const err = battle.cast(0, spellCard.id, lane, 2.0, spellCard.uid);
          if (!err) {
            actions.push({
              tick: battle.tick,
              kind: 'cast',
              side: 0,
              cardId: spellCard.id,
              lane,
              x: 2.0,
              uid: spellCard.uid,
            });
          }
        }
      }
    }
    if (battle.resonance[0] >= battle.gameplay.resonance.cap && battle.pulse(0, 1) === null) {
      actions.push({ tick: battle.tick, kind: 'pulse', side: 0, cardId: '', lane: 1, x: 0 });
    }
  }

  return {
    mode,
    seed,
    ticks,
    playerCards,
    enemyCards,
    difficulty: 'normal',
    mulliganPlayerUids,
    actions,
    expected: {
      snapshot: battle.snapshot(),
      eventsCount: battle.events.length,
      eventsTail: battle.events.slice(-20),
      mergeCount: battle.events.filter((e) => e.type === 'merge').length,
    },
  };
}

function makePrng(seed: number) {
  let rng = (seed >>> 0) || 1;
  return () => {
    let x = rng;
    x ^= x << 13;
    x ^= x >>> 17;
    x ^= x << 5;
    rng = x >>> 0;
    return rng / 4294967296;
  };
}

function runGoldenDraft(seed: number) {
  const rng = makePrng(seed);
  const draft = new Draft(content, rng);
  const pBans = aiDraftBans(content, 2, rng);
  const eBans = aiDraftBans(content, 2, rng);
  draft.submitBans(0, pBans);
  draft.submitBans(1, eBans);
  while (draft.phase === 'pick') {
    const side = draft.currentSide()!;
    const choice = aiDraftChoice(draft, side, content, rng);
    draft.pick(side, choice);
  }
  return {
    seed,
    pBans,
    eBans,
    picks: draft.picks,
    deck0: draft.deck(0, ['wind', 'fire', 'heal', 'shield']),
    deck1: draft.deck(1),
  };
}

const golden = {
  generatedAt: '2026-12-04',
  battles: [
    runScriptedBattle('arena-v2', 11, 1200, []),
    runScriptedBattle('arena-v2', 2026, 1200, [1]),
    runScriptedBattle('arena-v2', 77, 1200, [1, 2]),
    runScriptedBattle('arena-v2', 31337, 1200, []),
    runScriptedBattle('cycle-v1', 42, 1000, [1]),
    runScriptedBattle('cycle-v1', 9001, 1000, []),
  ],
  draft: runGoldenDraft(77),
};

mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, `${JSON.stringify(golden, null, 2)}\n`, 'utf8');
console.log(
  `Exported golden.json (${golden.battles.length} battles, draft seed 77) -> ${outPath}`,
);
for (const b of golden.battles) {
  console.log(
    `  ${b.mode} seed=${b.seed}: tick=${b.expected.snapshot.tick} phase=${b.expected.snapshot.phase} cores=${b.expected.snapshot.cores} rng=${b.expected.snapshot.rng} merges=${b.expected.mergeCount} events=${b.expected.eventsCount}`,
  );
}

