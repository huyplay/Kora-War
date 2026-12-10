import type { ContentConfig } from '../src/data/content';
import type { SpellId } from '../src/data/spells';
import type { PvpRooms } from './pvp';

interface QueueEntry {
  player: string;
  mmr: number;
  joinedAt: number;
  spells?: SpellId[];
}

export class MatchmakingQueue {
  private queue: QueueEntry[] = [];
  private matched = new Map<string, string>();

  constructor(
    private pvp: PvpRooms,
    private getContent: () => ContentConfig,
    private getRating: (player: string) => number,
    private now = () => performance.now(),
  ) {}

  private windowFor(waitedSeconds: number) {
    return Math.min(500, 100 + 50 * Math.floor(Math.max(0, waitedSeconds) / 10));
  }

  private match(at = this.now()) {
    while (this.queue.length >= 2) {
      let bestPair: [number, number] | undefined;
      let bestDiff = Infinity;
      for (let i = 0; i < this.queue.length; i++) {
        for (let j = i + 1; j < this.queue.length; j++) {
          const a = this.queue[i];
          const b = this.queue[j];
          const winA = this.windowFor((at - a.joinedAt) / 1000);
          const winB = this.windowFor((at - b.joinedAt) / 1000);
          const diff = Math.abs(a.mmr - b.mmr);
          if (diff <= Math.max(winA, winB) && diff < bestDiff) {
            bestDiff = diff;
            bestPair = [i, j];
          }
        }
      }
      if (!bestPair) break;
      const [i, j] = bestPair;
      const b = this.queue.splice(j, 1)[0];
      const a = this.queue.splice(i, 1)[0];
      const { code } = this.pvp.createRanked(
        a.player,
        b.player,
        this.getContent(),
        a.spells,
        b.spells,
      );
      this.matched.set(a.player, code);
      this.matched.set(b.player, code);
    }
  }

  enqueue(player: string, spells?: SpellId[]) {
    const at = this.now();
    const active = this.pvp.current(player);
    if (active) {
      this.queue = this.queue.filter((q) => q.player !== player);
      return { state: 'matched' as const, code: active.code, waited: 0 };
    }
    if (!this.queue.some((q) => q.player === player)) {
      this.matched.delete(player);
      this.queue.push({
        player,
        mmr: this.getRating(player),
        joinedAt: at,
        spells: spells?.slice(),
      });
    }
    this.match(at);
    return this.status(player);
  }

  status(player: string) {
    const at = this.now();
    this.match(at);
    const active = this.pvp.current(player);
    if (active) {
      this.matched.delete(player);
      return { state: 'matched' as const, code: active.code, waited: 0 };
    }
    const pendingCode = this.matched.get(player);
    if (pendingCode) {
      try {
        this.pvp.state(player, pendingCode, false);
        return { state: 'matched' as const, code: pendingCode, waited: 0 };
      } catch {
        this.matched.delete(player);
      }
    }
    const entry = this.queue.find((q) => q.player === player);
    if (entry) {
      return {
        state: 'searching' as const,
        waited: Math.max(0, Math.floor((at - entry.joinedAt) / 1000)),
      };
    }
    return { state: 'idle' as const, waited: 0 };
  }

  cancel(player: string) {
    this.queue = this.queue.filter((q) => q.player !== player);
    return { state: 'idle' as const, waited: 0 };
  }
}
