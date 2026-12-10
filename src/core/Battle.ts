import { defaultContent, validateContent, type ContentConfig } from '../data/content';
import { DEFAULT_DECK, ENEMY_DECK, HERO_MAP, LANES, RULES, STEP, traits, type Hero } from '../data/index';
import { runAI } from './ai/heuristic';
import { castAbility } from './systems/cast-ability';
import { applyDamage, applyHealing } from './systems/damage';
import { deployUnit, validateDeployment } from './systems/deployment';
import { castPulse } from './systems/pulse';
import { updateSimulation } from './modules/pipeline';
import type { Difficulty, GameEvent, Phase, Side, Stats, Tower, Unit } from './types';
import { validateSpellDeck, type SpellId } from '../data/spells';
import { castSpell, validateSpell, type SpellZone } from './systems/spells';
import { DrawDeck, type HandCard, type DrawInfo } from './draw-deck';
import {
  COMPAT_GAMEPLAY,
  LEGACY_GAMEPLAY,
  gameplayOf,
  type ArenaConfig,
  type GameplayConfig,
  type BuffKind,
  type TraitId,
} from '../data/gameplay';
import { DEFAULT_ENGAGE } from '../data/abilities';
const freshStats = (): Stats => ({
  deployed: 0,
  kills: 0,
  damage: 0,
  healed: 0,
  skills: 0,
  towers: 0,
  spent: 0,
});
/** Deterministic combat for legacy, tactical-v1 and cycle-v1. Renderer never owns combat. */
export class Battle {
  phase: Phase = 'ready';
  time = 0;
  tick = 0;
  seed: number;
  rng: number;
  nextId = 1;
  eventId = 1;
  units: Unit[] = [];
  towers: Tower[] = [];
  events: GameEvent[] = [];
  mana: number[] = [RULES.startingMana, RULES.startingMana];
  cores: number[] = [RULES.coreHp, RULES.coreHp];
  maxCore: number = RULES.coreHp;
  resonance = [0, 0];
  decks: string[][];
  synergies: Record<string, number>[];
  cooldowns: Record<string, number>[] = [{}, {}];
  stats: Stats[] = [freshStats(), freshStats()];
  winner: Side | null = null;
  difficulty: Difficulty;
  aiEnabled = true;
  aiAt = 2.5;
  maxUnits: number = RULES.maxUnits;
  debugUsed = false;
  readonly content: ContentConfig;
  readonly heroes: Record<string, Hero>;
  readonly levels: Record<string, number>;
  readonly tactical: boolean;
  readonly cycling: boolean;
  readonly gameplay: GameplayConfig;
  readonly arena?: ArenaConfig;
  drawDecks?: DrawDeck[];
  hands: HandCard[][] = [[], []];
  cardDrawInfo: DrawInfo[] = [];
  mulliganDone = [false, false];
  spellDecks: SpellId[][] = [[], []];
  spellZones: SpellZone[] = [];
  constructor(
    deck = DEFAULT_DECK,
    difficulty: Difficulty = 'normal',
    seed = 20261013,
    enemyDeck = ENEMY_DECK,
    content = defaultContent(),
    levels: Record<string, number> = {},
    options?: { spells: [SpellId[], SpellId[]]; cardDecks?: [string[], string[]]; arena?: boolean },
  ) {
    validateContent(content);
    this.content = structuredClone(content);
    this.heroes = Object.fromEntries(this.content.heroes.map((h) => [h.id, h]));
    for (const [id, level] of Object.entries(levels))
      if (!this.heroes[id] || !Number.isInteger(level) || level < 1 || level > 10)
        throw new Error('Cấp tướng không hợp lệ.');
    this.tactical = !!options;
    this.cycling = !!options?.cardDecks;
    this.gameplay = structuredClone(this.cycling ? gameplayOf(this.content) : LEGACY_GAMEPLAY);
    if (options?.arena) {
      this.gameplay.arena ??= structuredClone(COMPAT_GAMEPLAY.arena!);
      this.arena = this.gameplay.arena;
      if (this.arena.spells) {
        for (const [id, override] of Object.entries(this.arena.spells)) {
          const base = this.gameplay.spells[id as SpellId];
          if (base && override) {
            this.gameplay.spells[id as SpellId] = structuredClone({ ...base, ...override });
          }
        }
      }
    }
    if (this.cycling && !this.content.gameplay)
      this.content.abilities.nyx.engage ??= structuredClone(DEFAULT_ENGAGE);
    this.aiAt = this.gameplay.ai.firstDecision;
    if (options) {
      if (!this.cycling) options.spells.forEach(validateSpellDeck);
      this.spellDecks = options.spells.map((d) => [...new Set(d)]);
      this.content.rules = {
        ...this.content.rules,
        startingMana: this.cycling ? this.gameplay.startingMana : 4,
      };
    }
    this.levels = options ? {} : { ...levels };
    this.mana = [content.rules.startingMana, content.rules.startingMana];
    if (options) this.mana = [this.content.rules.startingMana, this.content.rules.startingMana];
    this.cores = [content.rules.coreHp, content.rules.coreHp];
    this.maxCore = content.rules.coreHp;
    this.maxUnits = content.rules.maxUnits;
    for (const d of [deck, enemyDeck])
      if (
        (!this.cycling && d.length !== 4) ||
        new Set(d).size !== d.length ||
        d.some((id) => !Object.hasOwn(HERO_MAP, id))
      )
        throw new Error('Deck cần đúng 4 tướng khác nhau.');
    this.decks = [deck.slice(), enemyDeck.slice()];
    this.synergies = this.arena ? [{}, {}] : this.decks.map(traits);
    this.difficulty = difficulty;
    this.seed = seed >>> 0;
    this.rng = this.seed || 1;
    if (options?.cardDecks) {
      this.drawDecks = options.cardDecks.map(
        (cards) => new DrawDeck(cards, () => this.random(), this.gameplay, !!this.arena),
      );
      this.hands = this.drawDecks.map((deck) => deck.hand);
      this.refreshDrawInfo();
    }
    for (const side of [0, 1] as const)
      for (let lane = 0; lane < LANES.length; lane++)
        this.towers.push({
          id: `${side}-${lane}`,
          side,
          lane,
          x: (side === 0 ? -1 : 1) * this.gameplay.board.towerX,
          hp: this.content.rules.towerHp,
          maxHp: this.content.rules.towerHp,
          cooldown: 0,
        });
  }
  random() {
    let x = this.rng;
    x ^= x << 13;
    x ^= x >>> 17;
    x ^= x << 5;
    this.rng = x >>> 0;
    return this.rng / 4294967296;
  }
  start() {
    if (this.cycling && this.mulliganDone.some((done) => !done)) return;
    if (this.phase === 'ready') this.phase = 'playing';
  }
  mulligan(side: Side, cards: number[]) {
    if (!this.cycling || this.phase !== 'ready' || (side !== 0 && side !== 1))
      return 'Không thể đổi bài lúc này.';
    const error = this.drawDecks![side].mulligan(cards);
    if (!error) {
      this.mulliganDone[side] = true;
      this.refreshDrawInfo();
    }
    return error;
  }
  refreshDrawInfo() {
    this.cardDrawInfo = this.drawDecks?.map((deck) => deck.info()) ?? [];
  }
  held(side: Side, id: string, uid?: number) {
    return (
      !this.cycling ||
      !!this.hands[side]?.some((card) => card.id === id && (uid === undefined || card.uid === uid))
    );
  }
  consumeCard(side: Side, id: string, uid?: number) {
    if (this.cycling) {
      this.drawDecks![side].use(id, uid);
      this.refreshDrawInfo();
    }
  }
  emit(event: Omit<GameEvent, 'id' | 'time'>) {
    this.events.push({ ...event, id: this.eventId++, time: this.time });
    if (this.events.length > this.content.rules.eventLimit)
      this.events.splice(0, this.events.length - this.content.rules.eventLimit);
  }
  has(side: Side, trait: string) {
    if (this.arena) {
      const tiers = this.arena.tiers[trait as TraitId];
      return !!tiers?.length && (this.synergies[side][trait] || 0) >= tiers[0].required;
    }
    return (
      (this.synergies[side][trait] || 0) >= (this.gameplay.synergies[trait as TraitId]?.required ?? Infinity)
    );
  }
  activeBuffs(side: Side, heroId?: string) {
    const hero = heroId ? this.heroes[heroId] : undefined;
    if (this.arena) {
      const counts = this.synergies[side] || {};
      return (Object.entries(this.arena.tiers) as [TraitId, { required: number; effects: { kind: BuffKind; amount: number; duration?: number }[] }[]][]).flatMap(
        ([id, tiers]) => {
          const scope = this.gameplay.synergies[id].scope;
          if (scope !== 'team' && !(hero && (hero.origin === id || hero.role === id))) return [];
          const count = counts[id] || 0;
          let matched: (typeof tiers)[number] | undefined;
          for (const tier of tiers) if (count >= tier.required) matched = tier;
          return matched ? matched.effects : [];
        },
      );
    }
    return Object.entries(this.gameplay.synergies).flatMap(([id, rule]) =>
      this.has(side, id) && (rule.scope === 'team' || (hero && (hero.origin === id || hero.role === id)))
        ? rule.effects
        : [],
    );
  }
  buff(side: Side, heroId: string | undefined, kind: BuffKind, initial: number) {
    return this.activeBuffs(side, heroId)
      .filter((effect) => effect.kind === kind)
      .reduce(
        (value, effect) =>
          ['shield', 'regeneration'].includes(kind) ? value + effect.amount : value * effect.amount,
        initial,
      );
  }
  canPlay(
    side: Side,
    heroId: string,
    lane: number,
    x = (side === 0 ? -1 : 1) * this.gameplay.board.spawnX,
    uid?: number,
  ): string | null {
    return validateDeployment(this, side, heroId, lane, x, uid);
  }
  play(
    side: Side,
    heroId: string,
    lane: number,
    x = (side === 0 ? -1 : 1) * this.gameplay.board.spawnX,
    uid?: number,
  ): string | null {
    return deployUnit(this, side, heroId, lane, x, uid);
  }
  damage(target: Unit, amount: number, side: Side, source?: Unit) {
    return applyDamage(
      this,
      target,
      amount * (source && (source.weakenUntil ?? 0) > this.time ? (source.weakenFactor ?? 1) : 1),
      side,
      source,
    );
  }
  heal(u: Unit, amount: number) {
    return applyHealing(this, u, amount);
  }
  skill(u: Unit, h: Hero, enemies: Unit[]) {
    return castAbility(this, u, h, enemies);
  }
  pulse(side: Side, lane: number): string | null {
    return castPulse(this, side, lane);
  }
  canCast(side: Side, id: string, lane: number, x: number, uid?: number) {
    return validateSpell(this, side, id, lane, x, uid);
  }
  cast(side: Side, id: string, lane: number, x: number, uid?: number) {
    return castSpell(this, side, id, lane, x, uid);
  }
  ai(side: Side = 1) {
    return runAI(this, side);
  }
  step() {
    if (this.phase !== 'playing') return;
    this.tick++;
    this.time = this.tick * STEP;
    updateSimulation(this);
  }
  snapshot() {
    return {
      tick: this.tick,
      phase: this.phase,
      mana: this.mana.map((v) => +v.toFixed(4)),
      cores: this.cores.map((v) => +v.toFixed(4)),
      rng: this.rng,
      winner: this.winner,
      units: this.units.map((u) => ({ ...structuredClone(u), x: +u.x.toFixed(5), hp: +u.hp.toFixed(5) })),
      towers: this.towers.map((t) => ({ ...t })),
      stats: this.stats.map((stats) => ({ ...stats })),
      ...(this.tactical
        ? {
            ruleset: this.arena ? 'arena-v2' : this.cycling ? 'cycle-v1' : 'tactical-v1',
            spellDecks: structuredClone(this.spellDecks),
            spellZones: structuredClone(this.spellZones),
            cooldowns: structuredClone(this.cooldowns),
            resonance: [...this.resonance],
          }
        : {}),
      ...(this.cycling
        ? {
            hands: structuredClone(this.hands),
            piles: this.drawDecks!.map((deck) => deck.pile.slice()),
            discards: this.drawDecks!.map((deck) => deck.discard.slice()),
            cardDrawInfo: structuredClone(this.cardDrawInfo),
            mulliganDone: [...this.mulliganDone],
          }
        : {}),
    };
  }
}
