export const RANKED_SEASON = 1;

export interface RankTierDef {
  name: string;
  minMmr: number;
  icon: string;
}

export const RANK_TIERS: readonly RankTierDef[] = Object.freeze([
  { name: 'Cao Thủ', minMmr: 1800, icon: '👑' },
  { name: 'Tinh Anh', minMmr: 1650, icon: '💠' },
  { name: 'Kim Cương', minMmr: 1500, icon: '💎' },
  { name: 'Bạch Kim', minMmr: 1350, icon: '◈' },
  { name: 'Vàng', minMmr: 1200, icon: '★' },
  { name: 'Bạc', minMmr: 1100, icon: '✦' },
  { name: 'Đồng', minMmr: -Infinity, icon: '🛡' },
]);

export function rankTier(mmr: number): string {
  return (RANK_TIERS.find((t) => mmr >= t.minMmr) ?? RANK_TIERS[RANK_TIERS.length - 1]).name;
}

export function rankBadge(mmr: number): RankTierDef {
  return RANK_TIERS.find((t) => mmr >= t.minMmr) ?? RANK_TIERS[RANK_TIERS.length - 1];
}

export function calculateElo(
  mmrA: number,
  mmrB: number,
  gamesA: number,
  gamesB: number,
  winner: 0 | 1 | null,
) {
  const kA = gamesA < 10 ? 40 : 32;
  const kB = gamesB < 10 ? 40 : 32;
  const expectedA = 1 / (1 + Math.pow(10, (mmrB - mmrA) / 400));
  const scoreA = winner === 0 ? 1 : winner === 1 ? 0 : 0.5;
  const delta0 = Math.round(kA * (scoreA - expectedA));
  const delta1 = Math.round(kB * (1 - scoreA - (1 - expectedA)));
  return {
    delta0,
    delta1,
    next0: Math.max(0, mmrA + delta0),
    next1: Math.max(0, mmrB + delta1),
  };
}
