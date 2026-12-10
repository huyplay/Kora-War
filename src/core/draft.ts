import { validateCardDeck } from '../data/card-decks';
import type { ContentConfig } from '../data/content';
import { COMPAT_GAMEPLAY, gameplayOf, type ArenaConfig, type GameplayConfig } from '../data/gameplay';
import { isSpell } from '../data/spells';
import type { Hero } from '../data/types';
import type { Side } from './types';

const FALLBACK_SPELLS = ['wind', 'fire', 'heal', 'shield', 'lightning', 'ice', 'weaken', 'haste'] as const;

export type DraftPhase = 'ban' | 'pick' | 'done';

export interface DraftView {
  phase: DraftPhase;
  turn: number;
  currentSide: Side | null;
  bans: [string[], string[]];
  banSubmitted: [boolean, boolean];
  picks: [string[], string[]];
  order: number[];
}

export function aiDraftBans(content: ContentConfig, count: number, rng: () => number): string[] {
  return content.heroes
    .map((h) => ({ id: h.id, score: h.cost + rng() * 0.5 }))
    .sort((a, b) => b.score - a.score)
    .slice(0, count)
    .map((x) => x.id);
}

export function aiDraftChoice(
  draft: Draft,
  side: Side,
  content: ContentConfig,
  rng: () => number,
): string {
  const unavailable = new Set([
    ...draft.bans[0],
    ...draft.bans[1],
    ...draft.picks[0],
    ...draft.picks[1],
  ]);
  const owned = draft.picks[side]
    .map((id) => content.heroes.find((h) => h.id === id))
    .filter((h): h is Hero => !!h);
  const ownedRoles = new Set(owned.map((h) => h.role));
  const candidates = content.heroes.filter((h) => !unavailable.has(h.id));
  if (!candidates.length) throw new Error('Không còn tướng khả dụng để chọn.');
  return candidates
    .map((h) => {
      const sameOrigin = owned.filter((o) => o.origin === h.origin).length;
      const sameRole = owned.filter((o) => o.role === h.role).length;
      const newRoleBonus = ownedRoles.has(h.role) ? 0 : 1;
      return {
        id: h.id,
        score: 2 * sameOrigin + 2 * sameRole + newRoleBonus + rng() * 0.5,
      };
    })
    .sort((a, b) => b.score - a.score)[0].id;
}

/** Deterministic Ban/Pick draft state machine. No DOM, system clock, or Math.random. */
export class Draft {
  phase: DraftPhase;
  bans: [string[], string[]] = [[], []];
  banSubmitted: [boolean, boolean] = [false, false];
  picks: [string[], string[]] = [[], []];
  turn = 0;
  readonly gameplay: GameplayConfig;
  readonly arena: ArenaConfig;

  constructor(
    readonly content: ContentConfig,
    private rng: () => number,
  ) {
    this.gameplay = gameplayOf(content);
    this.arena = this.gameplay.arena ?? COMPAT_GAMEPLAY.arena!;
    this.phase = this.arena.draft.bans > 0 ? 'ban' : 'pick';
  }

  currentSide(): Side | null {
    if (this.phase !== 'pick') return null;
    const s = this.arena.draft.order[this.turn];
    return s === 0 || s === 1 ? s : null;
  }

  submitBans(side: Side, heroIds: string[]): string | null {
    if (this.phase !== 'ban') return 'Không phải pha cấm tướng.';
    if (side !== 0 && side !== 1) return 'Phe không hợp lệ.';
    if (this.banSubmitted[side]) return 'Bạn đã khóa lượt cấm.';
    if (!Array.isArray(heroIds) || heroIds.length > this.arena.draft.bans)
      return `Chỉ được cấm tối đa ${this.arena.draft.bans} tướng.`;
    if (new Set(heroIds).size !== heroIds.length) return 'Không được cấm trùng tướng trong cùng lượt.';
    for (const id of heroIds) {
      if (!this.content.heroes.some((h) => h.id === id)) return 'Tướng cấm không hợp lệ.';
    }
    this.bans[side] = heroIds.slice();
    this.banSubmitted[side] = true;
    if (this.banSubmitted[0] && this.banSubmitted[1]) {
      this.phase = 'pick';
      this.turn = 0;
    }
    return null;
  }

  pick(side: Side, heroId: string): string | null {
    if (this.phase !== 'pick') return 'Không phải pha chọn tướng.';
    if (this.currentSide() !== side) return 'Chưa tới lượt chọn của bạn.';
    if (!this.content.heroes.some((h) => h.id === heroId)) return 'Tướng không tồn tại.';
    if (this.bans[0].includes(heroId) || this.bans[1].includes(heroId)) return 'Tướng này đã bị cấm.';
    if (this.picks[0].includes(heroId) || this.picks[1].includes(heroId)) return 'Tướng này đã được chọn.';
    this.picks[side].push(heroId);
    this.turn++;
    if (this.turn >= this.arena.draft.order.length) this.phase = 'done';
    return null;
  }

  timeout() {
    if (this.phase === 'ban') {
      for (const side of [0, 1] as const) {
        if (!this.banSubmitted[side]) this.submitBans(side, []);
      }
      return;
    }
    if (this.phase === 'pick') {
      const side = this.currentSide();
      if (side !== null) {
        const choice = aiDraftChoice(this, side, this.content, this.rng);
        this.pick(side, choice);
      }
    }
  }

  deck(side: Side, preferredSpells: string[] = []): string[] {
    if (this.phase !== 'done') throw new Error('Draft chưa hoàn tất.');
    const heroCards = this.picks[side].flatMap((id) =>
      Array.from({ length: this.arena.draft.copiesPerPick }, () => id),
    );
    const neededSpells = this.gameplay.deck.size - heroCards.length;
    const chosenSpells: string[] = [];
    for (const id of [...preferredSpells, ...FALLBACK_SPELLS]) {
      if (chosenSpells.length >= neededSpells) break;
      if (isSpell(id) && this.gameplay.spells[id].enabled && !chosenSpells.includes(id))
        chosenSpells.push(id);
    }
    const cards = [...heroCards, ...chosenSpells];
    validateCardDeck(cards, this.gameplay, true);
    return cards;
  }

  view(side: Side): DraftView {
    return {
      phase: this.phase,
      turn: this.turn,
      currentSide: this.currentSide(),
      bans:
        this.phase === 'ban'
          ? [side === 0 ? this.bans[0].slice() : [], side === 1 ? this.bans[1].slice() : []]
          : [this.bans[0].slice(), this.bans[1].slice()],
      banSubmitted: [...this.banSubmitted],
      picks: [this.picks[0].slice(), this.picks[1].slice()],
      order: this.arena.draft.order.slice(),
    };
  }
}

