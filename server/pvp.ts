import { randomBytes, randomInt } from 'node:crypto';
import type { ContentConfig } from '../src/data/content';
import { validateSpellDeck, isSpell, type SpellId } from '../src/data/spells';
import { tacticalBattle } from '../src/core/tactical';
import { onlineState } from '../src/core/online-state';
import type { Battle } from '../src/core/Battle';
import type { Side } from '../src/core/types';
import { cycleBattle } from '../src/core/cycle-battle';
import { arenaBattle } from '../src/core/arena-battle';
import { Draft } from '../src/core/draft';
import { COMPAT_GAMEPLAY, gameplayOf } from '../src/data/gameplay';
import { communicationOf, type ReactionPacket } from '../src/data/communication';
const WAITING_TTL = 600000;
const FINISHED_TTL = 300000;
const DEFAULT_DRAFT_SPELLS: SpellId[] = ['wind', 'fire', 'heal', 'shield'];
function seededRng(seed: number) {
  let state = seed >>> 0 || 1;
  return () => {
    state ^= state << 13;
    state ^= state >>> 17;
    state ^= state << 5;
    return (state >>> 0) / 4294967296;
  };
}
export interface Loadout {
  deck: string[];
  spells: SpellId[];
  cards?: string[];
  mode?: 'custom' | 'draft' | 'ranked';
  ruleset?: 'cycle-v1' | 'arena-v2';
}
export interface PvpCommand {
  id: string;
  type: 'play' | 'pulse' | 'spell' | 'mulligan';
  cardUid?: number;
  cards?: number[];
  card?: string;
  lane: number;
  x: number;
}
interface Room {
  code: string;
  mode: 'custom' | 'draft' | 'ranked';
  ruleset?: 'cycle-v1' | 'arena-v2';
  players: string[];
  loadouts: Loadout[];
  content: ContentConfig;
  seed: number;
  draft?: Draft;
  draftDeadline?: number;
  battle?: Battle;
  created: number;
  started: number;
  openingEnds?: number;
  seen: number[];
  finished?: number;
  endNotified?: boolean;
  replies: Map<string, string | null>[];
  version: number;
  reactions: { id: number; side: Side; reactionId: string; expires: number }[];
  nextReaction: number;
  reactionAt: number[];
  reactionReplies: Map<string, string | null>[];
}
/** Single-process authoritative server rooms supporting custom, draft, and ranked modes. */
export class PvpRooms {
  private rooms = new Map<string, Room>();
  // Room lifetimes use elapsed time, so changing the system clock cannot pause a match.
  constructor(
    private now = () => performance.now(),
    private onMatchEnd?: (info: {
      code: string;
      mode: Room['mode'];
      players: string[];
      winner: Side | null;
    }) => void,
  ) {}
  private validate(input: Loadout, content: ContentConfig): Loadout {
    if (!input || !Array.isArray(input.deck)) throw new Error('Đội hình không hợp lệ.');
    const mode = input.mode ?? 'custom';
    if (!['custom', 'draft', 'ranked'].includes(mode)) throw new Error('Chế độ phòng không hợp lệ.');
    if (mode === 'draft' || mode === 'ranked') {
      const preferred = [
        ...(Array.isArray(input.spells) ? input.spells : []),
        ...(Array.isArray(input.cards) ? input.cards.filter(isSpell) : []),
        ...DEFAULT_DRAFT_SPELLS,
      ].filter((id, i, arr) => isSpell(id) && arr.indexOf(id) === i) as SpellId[];
      return { deck: [], spells: preferred.slice(0, 4), mode, ruleset: 'arena-v2' };
    }
    if (input.cards !== undefined) {
      if (input.ruleset === 'arena-v2') {
        arenaBattle(input.cards, content, 1);
      } else {
        cycleBattle(input.cards, content, 1);
      }
      return {
        cards: input.cards.slice(),
        deck: [...new Set(input.cards.filter((id) => !isSpell(id)))],
        spells: [...new Set(input.cards.filter(isSpell))],
        ...(input.mode ? { mode } : {}),
        ...(input.ruleset ? { ruleset: input.ruleset === 'arena-v2' ? 'arena-v2' : 'cycle-v1' } : {}),
      };
    }
    validateSpellDeck(input.spells);
    tacticalBattle(input.deck, input.spells, content, 1);
    return {
      deck: input.deck.slice(),
      spells: input.spells.slice(),
      ...(input.mode ? { mode } : {}),
    };
  }
  private notifyEnd(r: Room) {
    if (r.endNotified || !r.battle || r.battle.phase !== 'ended') return;
    r.endNotified = true;
    this.onMatchEnd?.({
      code: r.code,
      mode: r.mode,
      players: r.players.slice(),
      winner: r.battle.winner,
    });
  }
  private startBattleFromDraft(r: Room, at: number) {
    const deck0 = r.draft!.deck(0, r.loadouts[0].spells);
    const deck1 = r.draft!.deck(1, r.loadouts[1].spells);
    r.loadouts[0].cards = deck0;
    r.loadouts[1].cards = deck1;
    r.battle = arenaBattle(deck0, r.content, r.seed, deck1);
    r.battle.aiEnabled = false;
    r.battle.start();
    r.openingEnds = at + r.battle.gameplay.match.openingSeconds * 1000;
    r.started = at;
  }
  private advance(r: Room, at = this.now()) {
    if (r.draft && r.draft.phase !== 'done') {
      const arena = gameplayOf(r.content).arena ?? COMPAT_GAMEPLAY.arena!;
      while ((r.draft.phase as string) !== 'done' && at >= r.draftDeadline!) {
        r.draft.timeout();
        if ((r.draft.phase as string) === 'pick') {
          r.draftDeadline = r.draftDeadline! + arena.draft.pickSeconds * 1000;
        } else if ((r.draft.phase as string) === 'done') {
          this.startBattleFromDraft(r, r.draftDeadline!);
        }
      }
    }
    const b = r.battle;
    if (!b) return;
    if (b.cycling && b.phase === 'ready' && at >= r.openingEnds!) {
      for (const side of [0, 1] as const) if (!b.mulliganDone[side]) b.mulligan(side, []);
      b.start();
      r.started = r.openingEnds!;
    }
    if (b.phase !== 'playing') {
      if (b.phase === 'ended') this.notifyEnd(r);
      return;
    }
    const disconnected = r.seen[0] <= r.seen[1] ? 0 : 1;
    const deadline = r.seen[disconnected] + b.gameplay.match.reconnectSeconds * 1000;
    const timedOut = at > deadline;
    // Resolve in chronological order: combat must not run past a disconnect deadline.
    const target = Math.min(
      Math.ceil(b.gameplay.match.maximumSeconds * b.content.rules.tickRate),
      Math.floor(((Math.min(at, deadline) - r.started) * b.content.rules.tickRate) / 1000),
    );
    while (b.tick < target && b.phase === 'playing') b.step();
    if (b.phase !== 'playing') {
      r.finished = r.started + (b.tick * 1000) / b.content.rules.tickRate;
      this.notifyEnd(r);
    } else if (timedOut) {
      b.winner = (1 - disconnected) as Side;
      b.phase = 'ended';
      r.finished = deadline;
      this.notifyEnd(r);
    }
  }
  private expired(r: Room, at: number) {
    return (
      (!r.battle && !r.draft && at - r.created > WAITING_TTL) ||
      (r.finished !== undefined && at - r.finished > FINISHED_TTL) ||
      at - Math.max(...r.seen) > WAITING_TTL
    );
  }
  private prune(at = this.now()) {
    for (const [code, r] of this.rooms) {
      // A room can finish while nobody polls it; reclaim it from its real deadline.
      if (
        r.battle?.phase === 'playing' &&
        at - Math.min(...r.seen) > r.battle.gameplay.match.reconnectSeconds * 1000 + FINISHED_TTL
      )
        this.advance(r, at);
      if (this.expired(r, at)) this.rooms.delete(code);
    }
  }
  create(player: string, input: Loadout, content: ContentConfig) {
    this.prune();
    input = this.validate(input, content);
    const current = this.current(player);
    if (current) return current;
    if (this.rooms.size >= 200) throw new Error('Máy chủ đầy phòng. Thử lại sau.');
    const code = randomBytes(6).toString('hex').toUpperCase();
    this.rooms.set(code, {
      code,
      mode: input.mode ?? 'custom',
      ruleset: input.ruleset,
      players: [player],
      loadouts: [structuredClone(input)],
      content: structuredClone(content),
      seed: randomInt(1, 0x7fffffff),
      created: this.now(),
      started: 0,
      seen: [this.now()],
      replies: [new Map(), new Map()],
      version: 0,
      reactions: [],
      nextReaction: 1,
      reactionAt: [-Infinity, -Infinity],
      reactionReplies: [new Map(), new Map()],
    });
    return this.state(player, code);
  }
  createRanked(
    p0: string,
    p1: string,
    content: ContentConfig,
    spells0: SpellId[] = DEFAULT_DRAFT_SPELLS,
    spells1: SpellId[] = DEFAULT_DRAFT_SPELLS,
  ) {
    const at = this.now();
    this.prune(at);
    if (p0 === p1) throw new Error('Không thể ghép trận với chính mình.');
    if (this.current(p0) || this.current(p1)) throw new Error('Người chơi đang có trận hoạt động.');
    if (this.rooms.size >= 200) throw new Error('Máy chủ đầy phòng. Thử lại sau.');
    const code = randomBytes(6).toString('hex').toUpperCase();
    const seed = randomInt(1, 0x7fffffff);
    const clonedContent = structuredClone(content);
    const arena = gameplayOf(clonedContent).arena ?? COMPAT_GAMEPLAY.arena!;
    const draft = new Draft(clonedContent, seededRng(seed));
    this.rooms.set(code, {
      code,
      mode: 'ranked',
      ruleset: 'arena-v2',
      players: [p0, p1],
      loadouts: [
        { deck: [], spells: spells0.slice(0, 4), mode: 'ranked', ruleset: 'arena-v2' },
        { deck: [], spells: spells1.slice(0, 4), mode: 'ranked', ruleset: 'arena-v2' },
      ],
      content: clonedContent,
      seed,
      draft,
      draftDeadline: at + (draft.phase === 'ban' ? arena.draft.banSeconds : arena.draft.pickSeconds) * 1000,
      created: at,
      started: 0,
      seen: [at, at],
      replies: [new Map(), new Map()],
      version: 0,
      reactions: [],
      nextReaction: 1,
      reactionAt: [-Infinity, -Infinity],
      reactionReplies: [new Map(), new Map()],
    });
    return { code };
  }
  current(player: string) {
    const at = this.now();
    this.prune(at);
    for (const r of this.rooms.values()) {
      if (!r.players.includes(player)) continue;
      this.advance(r, at);
      if (this.expired(r, at)) {
        this.rooms.delete(r.code);
        continue;
      }
      if (!r.battle || ['ready', 'playing'].includes(r.battle.phase)) return this.state(player, r.code);
    }
    return null;
  }
  join(player: string, code: string, input: Loadout) {
    const at = this.now();
    this.prune(at);
    const r = this.rooms.get(code);
    if (!r) throw new Error('Phòng không tồn tại hoặc đã hết hạn.');
    if (r.players.includes(player)) return this.state(player, code);
    if (r.players.length !== 1 || r.battle || r.draft) throw new Error('Phòng đã đủ người.');
    for (const other of this.rooms.values()) {
      if (other === r || !other.players.includes(player)) continue;
      this.advance(other, at);
      if (this.expired(other, at)) {
        this.rooms.delete(other.code);
        continue;
      }
      if (!other.battle || ['ready', 'playing'].includes(other.battle.phase))
        throw new Error('Bạn đang có phòng khác.');
    }
    input = this.validate(input, r.content);
    if (
      (input.mode ?? 'custom') !== r.mode ||
      input.ruleset !== r.ruleset ||
      !!input.cards !== !!r.loadouts[0].cards
    )
      throw new Error('Hai người cần cùng chế độ và phiên bản deck.');
    r.players.push(player);
    r.loadouts.push(structuredClone(input));
    if (r.mode === 'draft') {
      const arena = gameplayOf(r.content).arena ?? COMPAT_GAMEPLAY.arena!;
      r.draft = new Draft(r.content, seededRng(r.seed));
      r.draftDeadline =
        at + (r.draft.phase === 'ban' ? arena.draft.banSeconds : arena.draft.pickSeconds) * 1000;
      r.seen = [at, at];
      return this.state(player, code);
    }
    r.battle =
      r.ruleset === 'arena-v2'
        ? arenaBattle(r.loadouts[0].cards!, r.content, r.seed, input.cards!)
        : input.cards
          ? cycleBattle(r.loadouts[0].cards!, r.content, r.seed, input.cards)
          : tacticalBattle(r.loadouts[0].deck, r.loadouts[0].spells, r.content, r.seed, input.deck, input.spells);
    r.battle.aiEnabled = false;
    r.battle.start();
    if (input.cards) r.openingEnds = at + r.battle.gameplay.match.openingSeconds * 1000;
    r.started = at;
    r.seen = [at, at];
    return this.state(player, code);
  }
  private member(player: string, code: string, at = this.now()) {
    this.prune(at);
    const r = this.rooms.get(code),
      side = r?.players.indexOf(player);
    if (!r || side === undefined || side < 0) throw new Error('Không có quyền truy cập phòng.');
    this.advance(r, at);
    if (this.expired(r, at)) {
      this.rooms.delete(code);
      throw new Error('Không có quyền truy cập phòng.');
    }
    return { r, side: side as Side };
  }
  state(player: string, code: string, metadata = true) {
    const at = this.now();
    const { r, side } = this.member(player, code, at);
    r.seen[side] = at;
    let draftView;
    if (r.draft && r.draft.phase !== 'done') {
      const raw = r.draft.view(side);
      draftView =
        side === 0
          ? raw
          : {
              ...raw,
              bans: [raw.bans[1], raw.bans[0]] as [string[], string[]],
              banSubmitted: [raw.banSubmitted[1], raw.banSubmitted[0]] as [boolean, boolean],
              picks: [raw.picks[1], raw.picks[0]] as [string[], string[]],
              currentSide: raw.currentSide === null ? null : ((1 - raw.currentSide) as Side),
              order: raw.order.map((s) => 1 - s),
            };
    }
    return {
      code,
      mode: r.mode,
      version: ++r.version,
      waiting: !r.battle && !r.draft,
      seed: r.loadouts[0].cards || r.draft ? 0 : r.seed,
      ...(metadata ? { content: structuredClone(r.content) } : {}),
      loadout: structuredClone(r.loadouts[side]),
      opponent:
        r.loadouts[1 - side]?.cards || r.draft
          ? { deck: [], spells: [] }
          : structuredClone(r.loadouts[1 - side]),
      state: r.battle ? onlineState(r.battle, side) : undefined,
      ...(draftView
        ? {
            draft: draftView,
            draftSeconds: Math.max(0, Math.ceil((r.draftDeadline! - at) / 1000)),
          }
        : {}),
      reactions: r.reactions
        .filter((e) => e.expires > at)
        .map(
          (e) =>
            ({
              id: e.id,
              side: (side === 0 ? e.side : 1 - e.side) as Side,
              reactionId: e.reactionId,
              remainingSeconds: (e.expires - at) / 1000,
            }) satisfies ReactionPacket,
        ),
      ...(r.battle?.cycling ? { openingSeconds: Math.max(0, Math.ceil((r.openingEnds! - at) / 1000)) } : {}),
    };
  }
  draftAction(
    player: string,
    code: string,
    input: { action: 'ban' | 'pick'; heroes?: string[]; hero?: string },
  ) {
    const at = this.now();
    const { r, side } = this.member(player, code, at);
    r.seen[side] = at;
    if (!r.draft || r.draft.phase === 'done') throw new Error('Phòng không ở giai đoạn cấm/chọn.');
    const arena = gameplayOf(r.content).arena ?? COMPAT_GAMEPLAY.arena!;
    let error: string | null = null;
    if (input.action === 'ban') {
      error = r.draft.submitBans(side, input.heroes ?? []);
      if (!error && r.draft.phase === 'pick') {
        r.draftDeadline = at + arena.draft.pickSeconds * 1000;
      }
    } else if (input.action === 'pick') {
      error = r.draft.pick(side, input.hero ?? '');
      if (!error) {
        if ((r.draft.phase as string) === 'pick') {
          r.draftDeadline = at + arena.draft.pickSeconds * 1000;
        } else if ((r.draft.phase as string) === 'done') {
          this.startBattleFromDraft(r, at);
        }
      }
    } else {
      throw new Error('Hành động draft không hợp lệ.');
    }
    return { error, ...this.state(player, code) };
  }
  command(player: string, code: string, c: PvpCommand) {
    const at = this.now();
    const { r, side } = this.member(player, code, at);
    if (!c || typeof c.id !== 'string' || !/^[a-zA-Z0-9-]{8,64}$/.test(c.id))
      throw new Error('Mã lệnh không hợp lệ.');
    r.seen[side] = at;
    const replies = r.replies[side];
    if (replies.has(c.id)) return { error: replies.get(c.id), ...this.state(player, code) };
    if (replies.size >= 2048) throw new Error('Đã vượt giới hạn lệnh của trận.');
    if (r.battle?.cycling && c.type === 'mulligan') {
      const error = r.battle.mulligan(side, c.cards!);
      if (!error && r.battle.mulliganDone.every(Boolean)) {
        r.battle.start();
        r.started = at;
      }
      replies.set(c.id, error);
      return { error, ...this.state(player, code) };
    }
    if (!r.battle || r.battle.phase !== 'playing') throw new Error('Trận chưa sẵn sàng hoặc đã kết thúc.');
    if (r.battle.cycling && ['play', 'spell'].includes(c.type) && !Number.isSafeInteger(c.cardUid))
      throw new Error('Thiếu mã thẻ trên tay.');
    if (
      !['play', 'spell', 'pulse'].includes(c.type) ||
      !Number.isInteger(c.lane) ||
      c.lane < 0 ||
      c.lane > 2 ||
      !Number.isFinite(c.x) ||
      (c.type !== 'pulse' && typeof c.card !== 'string')
    )
      throw new Error('Lệnh không hợp lệ.');
    const x = side === 0 ? c.x : -c.x;
    const error =
      c.type === 'spell'
        ? r.battle.cast(side, c.card!, c.lane, x, c.cardUid)
        : c.type === 'play'
          ? r.battle.play(side, c.card!, c.lane, x, c.cardUid)
          : r.battle.pulse(side, c.lane);
    replies.set(c.id, error);
    return { error, ...this.state(player, code) };
  }
  reaction(player: string, code: string, command: { id: string; reactionId: string }) {
    const at = this.now(),
      { r, side } = this.member(player, code, at),
      config = communicationOf(r.content);
    if (!command || typeof command.id !== 'string' || !/^[a-zA-Z0-9-]{8,64}$/.test(command.id))
      throw new Error('Mã phản hồi không hợp lệ.');
    const replies = r.reactionReplies[side];
    if (replies.has(command.id)) return { error: replies.get(command.id), ...this.state(player, code) };
    if (!config.enabled) throw new Error('Chat nhanh đã tắt.');
    if (!r.battle || !['ready', 'playing'].includes(r.battle.phase))
      throw new Error('Chat nhanh chỉ dùng trong trận.');
    if (
      typeof command.reactionId !== 'string' ||
      !config.reactions.some((e) => e.id === command.reactionId && e.enabled)
    )
      throw new Error('Phản hồi không nằm trong danh sách.');
    if (replies.size >= config.maxPerMatch) throw new Error('Đã đạt giới hạn phản hồi trong trận.');
    if (at - r.reactionAt[side] < config.cooldownSeconds * 1000)
      return { error: 'Chờ một nhịp trước khi gửi tiếp.', ...this.state(player, code) };
    r.reactionAt[side] = at;
    r.reactions = r.reactions.filter((e) => e.expires > at);
    r.reactions.push({
      id: r.nextReaction++,
      side,
      reactionId: command.reactionId,
      expires: at + config.displaySeconds * 1000,
    });
    if (r.reactions.length > 32) r.reactions.splice(0, r.reactions.length - 32);
    replies.set(command.id, null);
    return { error: null, ...this.state(player, code) };
  }
  leave(player: string, code: string) {
    const at = this.now();
    const { r, side } = this.member(player, code, at);
    if (!r.battle && !r.draft) {
      this.rooms.delete(code);
    } else if (r.draft && r.draft.phase !== 'done') {
      while ((r.draft.phase as string) !== 'done') r.draft.timeout();
      this.startBattleFromDraft(r, at);
      r.battle!.winner = (1 - side) as Side;
      r.battle!.phase = 'ended';
      r.finished = at;
      this.notifyEnd(r);
    } else if (r.battle && ['ready', 'playing'].includes(r.battle.phase)) {
      r.battle.winner = (1 - side) as Side;
      r.battle.phase = 'ended';
      r.finished = at;
      this.notifyEnd(r);
    }
    return { ok: true };
  }
}
