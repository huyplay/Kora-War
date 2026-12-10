import { DEFAULT_ARENA_DECK, ENEMY_ARENA_DECK } from './card-decks';
import { HERO_MAP } from './heroes';
import { arenaDeckError, defaultGameplay, type GameplayConfig } from './gameplay';
import { ORIGINS, ROLES } from './traits';
import type { Origin, Role } from './types';

export type OriginId = Origin;
export type RoleId = Role;

export type CampaignDifficulty = 'story' | 'normal' | 'hard';

export interface RewardBundle {
  gold: number;
  gems: number;
  xp: number;
}
export interface MatchRewardBundle extends RewardBundle {
  rankPoints: number;
}
export interface MetaDeckPreset {
  id: string;
  name: string;
  tag: string;
  color: string;
  cards: string[];
}
export type QuestCategory = 'daily' | 'achieve' | 'achievement';
export type QuestStatKey =
  | 'matchesPlayed'
  | 'wins'
  | 'towersDestroyed'
  | 'merges2Star'
  | 'merges3Star'
  | 'cardsForged'
  | 'chestsOpened'
  | 'sandboxTested';
export interface MetaQuestDef {
  id: string;
  category: QuestCategory;
  title: string;
  desc: string;
  iconGroup: string;
  iconKey: string;
  stat: QuestStatKey;
  target: number;
  gold: number;
  gems: number;
  xp: number;
}
export type BossPhaseKind = 'enrage' | 'summon' | 'shockwave';
export interface BossPhaseDef {
  atHpRatio: number;
  kind: BossPhaseKind;
  label: string;
}
export interface CampaignStageDef {
  id: string;
  index: number;
  chapter: string;
  name: string;
  bossHero: string;
  bossName: string;
  bossStar: number;
  isMajorBoss: boolean;
  bossHpMult: number;
  bossAtkMult: number;
  towerHpMult: number;
  difficulty: CampaignDifficulty;
  enemyDeck: string[];
  phases: BossPhaseDef[];
  rewards: RewardBundle;
}
export type DailyModifierId =
  | 'iron_towers'
  | 'berserk_boss'
  | 'swift_foes'
  | 'mana_surge'
  | 'fragile_core'
  | 'twin_boss';
export interface DailyModifierDef {
  id: DailyModifierId;
  label: string;
  desc: string;
  value: number;
}
export interface ForgeDealDef {
  heroId: string;
  goldCost: number;
  xpGain: number;
  copies?: number;
}
export interface LeaderboardBotDef {
  name: string;
  clan: string;
  points: number;
  color: string;
}
export interface RankTierDef {
  id: string;
  name: string;
  minPoints: number;
  color: string;
}
export interface EventMilestoneReward {
  gold: number;
  gems: number;
  xp: number;
  cardCopies: number;
}
export interface EventMilestoneDef {
  id: string;
  iconKey: string;
  label: string;
  highlight: boolean;
  requiredWins: number;
  reward: EventMilestoneReward;
}
export interface VaultBankReward {
  gold: number;
  xp: number;
  fillPoints: number;
}
export interface VaultConfig {
  enabled: boolean;
  title: string;
  maxTier: number;
  baseCapacityGold: number;
  goldCapacityPerTier: number;
  baseCapacityXp: number;
  xpCapacityPerTier: number;
  baseGemCost: number;
  gemCostPerTier: number;
  bonusCardCopies: number;
  minCrackRatio: number;
  bankPerWin: VaultBankReward;
  bankPerLoss: VaultBankReward;
}
export interface ClanSeedMessage {
  sender: string;
  role: string;
  text: string;
  color: string;
  timeLabel: string;
}
export interface ClanConfig {
  defaultName: string;
  tag: string;
  description: string;
  memberCount: number;
  maxMembers: number;
  minRankPoints: number;
  requestCooldownSec: number;
  requestCardCopies: number;
  requestXpBonus: number;
  donateGoldReward: number;
  donateXpReward: number;
  seedMessages: ClanSeedMessage[];
}
export interface NewsAnnouncementDef {
  title: string;
  body: string;
}
export interface MetaArenaDecks {
  defaultPlayerDeck: string[];
  defaultEnemyDeck: string[];
}
export interface MetaTraitDisplay {
  name: string;
  title: string;
  summary: string;
  color: string;
}
export interface MetaUiCopy {
  playerDefaultName: string;
  mulliganTitle: string;
  mulliganBanner: string;
  mulliganHint: string;
  mulliganReadyCta: string;
  doubleManaBanner: string;
  overtimeBanner: string;
}
export interface MetaConfig {
  starterProfile: {
    gold: number;
    gems: number;
    xp: number;
    rankPoints: number;
  };
  castleLevel: {
    baseLevel: number;
    xpPerLevel: number;
    maxLevel: number;
  };
  rankTiers: RankTierDef[];
  matchRewards: {
    win: MatchRewardBundle;
    loss: MatchRewardBundle;
  };
  chests: {
    initialUnlockSeconds: [number, number, number];
    resetUnlockSeconds: [number, number, number];
    readyOpenGems: number;
    victoryCrowns: number;
    cardBonusCopies: [number, number, number];
    speedup: {
      secondsPerGem: number;
      minGems: number;
      maxGems: number;
    };
    openReward: RewardBundle;
    tierRewards: {
      silver: RewardBundle;
      gold: RewardBundle;
      magic: RewardBundle;
    };
  };
  aiOpponentName: string;
  leaderboardBots: LeaderboardBotDef[];
  tutorial: {
    enabled: boolean;
    reward: RewardBundle;
    steps: [string, string, string, string];
  };
  vault: VaultConfig;
  clan: ClanConfig;
  events: {
    seasonId: string;
    title: string;
    subtitle: string;
    resetLabel: string;
    modeBadge: string;
    modeTitle: string;
    milestones: EventMilestoneDef[];
  };
  news: NewsAnnouncementDef[];
  forge: {
    maxLevel: number;
    levelStatGrowth: number;
    costPerMana: number;
    costPerLevel: number;
    xpPerMana: number;
    dailyDeals: ForgeDealDef[];
  };
  deckPresets: MetaDeckPreset[];
  arenaDecks: MetaArenaDecks;
  traits: {
    origins: Record<OriginId, MetaTraitDisplay>;
    roles: Record<RoleId, MetaTraitDisplay>;
  };
  copy: MetaUiCopy;
  quests: MetaQuestDef[];
  campaign: {
    chapterTitles: [string, string];
    stages: CampaignStageDef[];
    starThresholds: [number, number];
    repeatRewardRatio: number;
    nightmare: {
      bossHpMult: number;
      bossAtkMult: number;
      towerHpMult: number;
      difficulty: CampaignDifficulty;
      bossStar: number;
      extraPhase: BossPhaseDef;
      rewardMult: {
        gold: number;
        gems: number;
        xp: number;
      };
    };
    daily: {
      rewards: RewardBundle;
      modifiers: DailyModifierDef[];
    };
    boss: {
      spawnX: number;
      enrageAttackMult: number;
      enrageSpeedMult: number;
      summonCount: number;
      shockwaveRadius: number;
      shockwaveHpRatio: number;
      defeatCoreDamageRatio: number;
      twinHpRatio: number;
      visualScale: number;
    };
  };
}

export const DAILY_MODIFIER_IDS: readonly DailyModifierId[] = Object.freeze([
  'iron_towers',
  'berserk_boss',
  'swift_foes',
  'mana_surge',
  'fragile_core',
  'twin_boss',
]);

const QUEST_STAT_KEYS: readonly QuestStatKey[] = [
  'matchesPlayed',
  'wins',
  'towersDestroyed',
  'merges2Star',
  'merges3Star',
  'cardsForged',
  'chestsOpened',
  'sandboxTested',
];

export const ORIGIN_IDS: readonly OriginId[] = Object.freeze(Object.keys(ORIGINS) as OriginId[]);
export const ROLE_IDS: readonly RoleId[] = Object.freeze(Object.keys(ROLES) as RoleId[]);

const ORIGIN_DEFAULT_TITLES: Record<OriginId, string> = {
  dawn: 'Bình Minh · Thánh Quang',
  grove: 'Lâm Linh · Cổ Thụ',
  void: 'Hư Không · Tinh Vân',
  frost: 'Băng Thệ · Sương Giá',
  storm: 'Lôi Đình · Cuồng Phong',
};

const ROLE_DEFAULT_TITLES: Record<RoleId, string> = {
  vanguard: 'Cận Chiến · Tiên Phong',
  ranger: 'Đánh Xa · Du Hiệp',
  mage: 'Pháp Sư · Thuật Sư',
  guardian: 'Đỡ Đòn · Hộ Vệ',
  support: 'Hỗ Trợ · Dẫn Linh',
};

const ROLE_DEFAULT_COLORS: Record<RoleId, string> = {
  vanguard: '#FB923C',
  ranger: '#4ADE80',
  mage: '#C084FC',
  guardian: '#38BDF8',
  support: '#FDE047',
};

function toHexColor(raw: string | number | undefined, fallback: string): string {
  if (typeof raw === 'number' && Number.isFinite(raw)) {
    const clamped = Math.max(0, Math.min(0xffffff, Math.trunc(raw)));
    return `#${clamped.toString(16).padStart(6, '0').toUpperCase()}`;
  }
  if (typeof raw === 'string' && /^#[a-f\d]{6}$/i.test(raw)) {
    return raw.toUpperCase();
  }
  return fallback.toUpperCase();
}

export function defaultMetaTraits(): MetaConfig['traits'] {
  const origins = {} as Record<OriginId, MetaTraitDisplay>;
  for (const id of ORIGIN_IDS) {
    const base = ORIGINS[id];
    origins[id] = {
      name: base.name,
      title: ORIGIN_DEFAULT_TITLES[id],
      summary: base.effect,
      color: toHexColor((base as { color?: string | number }).color, '#38BDF8'),
    };
  }
  const roles = {} as Record<RoleId, MetaTraitDisplay>;
  for (const id of ROLE_IDS) {
    const base = ROLES[id];
    roles[id] = {
      name: base.name,
      title: ROLE_DEFAULT_TITLES[id],
      summary: base.effect,
      color: toHexColor((base as { color?: string | number }).color, ROLE_DEFAULT_COLORS[id]),
    };
  }
  return { origins, roles };
}

export function defaultMetaCopy(): MetaUiCopy {
  return {
    playerDefaultName: 'Chiến Tướng',
    mulliganTitle: 'CHUẨN BỊ XUẤT TRẬN',
    mulliganBanner: 'CHỌN BÀI KHỞI ĐẦU TRẬN ĐẤU',
    mulliganHint: 'Chạm thẻ chi phí cao để đổi bài · Giữ lì thẻ để xem chi tiết Kỹ năng',
    mulliganReadyCta: 'XUẤT TRẬN NGAY!',
    doubleManaBanner: '⚡ MANA X2!',
    overtimeBanner: '🔥 QUÁ TẢI LÕI AETHER!',
  };
}

export function defaultMeta(): MetaConfig {
  return {
    starterProfile: { gold: 7320, gems: 455, xp: 2040, rankPoints: 1212 },
    castleLevel: { baseLevel: 5, xpPerLevel: 3000, maxLevel: 15 },
    rankTiers: [
      { id: 'bronze', name: 'Đồng', minPoints: 0, color: '#B45309' },
      { id: 'silver', name: 'Bạc', minPoints: 200, color: '#94A3B8' },
      { id: 'gold', name: 'Vàng', minPoints: 400, color: '#FACC15' },
      { id: 'platinum', name: 'Bạch Kim', minPoints: 600, color: '#2DD4BF' },
      { id: 'diamond', name: 'Kim Cương', minPoints: 800, color: '#38BDF8' },
      { id: 'master', name: 'Tinh Anh', minPoints: 1000, color: '#C084FC' },
      { id: 'grandmaster', name: 'Cao Thủ', minPoints: 1200, color: '#A855F7' },
      { id: 'challenger', name: 'Thách Đấu', minPoints: 1500, color: '#F43F5E' },
    ],
    matchRewards: {
      win: { gold: 150, gems: 15, xp: 120, rankPoints: 28 },
      loss: { gold: 45, gems: 0, xp: 40, rankPoints: 16 },
    },
    chests: {
      initialUnlockSeconds: [6852, 10800, 14400],
      resetUnlockSeconds: [7200, 10800, 14400],
      readyOpenGems: 24,
      victoryCrowns: 8,
      cardBonusCopies: [2, 3, 1],
      speedup: {
        secondsPerGem: 600,
        minGems: 1,
        maxGems: 24,
      },
      openReward: { gold: 120, gems: 15, xp: 80 },
      tierRewards: {
        silver: { gold: 120, gems: 15, xp: 80 },
        gold: { gold: 220, gems: 25, xp: 140 },
        magic: { gold: 420, gems: 45, xp: 260 },
      },
    },
    aiOpponentName: 'Azael · AI Cao Thủ',
    leaderboardBots: [
      { name: 'DragonKing VN', clan: 'Viet Nam No.1', points: 1840, color: '#FACC15' },
      { name: 'AetherQueen', clan: 'Thánh Điện Elyndra', points: 1715, color: '#C084FC' },
      { name: 'ToBi MG', clan: 'Viet Nam No.1', points: 1590, color: '#38BDF8' },
      { name: 'KaelFrost99', clan: 'Băng Tộc Hội', points: 1420, color: '#60A5FA' },
      { name: 'LyraMain', clan: 'Viet Nam No.1', points: 1185, color: '#4ADE80' },
    ],
    tutorial: {
      enabled: true,
      reward: { gold: 200, gems: 10, xp: 100 },
      steps: [
        'Kéo thẻ tướng Đỡ Đòn (🛡) hoặc Cận Chiến (⚔) thả vào vùng sáng xanh bên trái để chắn đạn Trụ!',
        'Tuyệt vời! Giờ thả thêm tướng Đánh Xa (➤) hoặc Pháp Sư (✦) phía sau để bắn hạ Trụ địch!',
        'Mẹo Đấu Trường: Thả cùng 1 tướng lên cùng làn để Hợp Nhất 2★ → 3★ bùng nổ sức mạnh!',
        'Khi Lõi Cộng Hưởng góc phải đạt 100%, nhấn chồng bài xanh để phóng Sóng Xung Kích toàn làn!',
      ],
    },
    vault: {
      enabled: true,
      title: 'Kho Tinh Hoa',
      maxTier: 10,
      baseCapacityGold: 1500,
      goldCapacityPerTier: 500,
      baseCapacityXp: 400,
      xpCapacityPerTier: 150,
      baseGemCost: 120,
      gemCostPerTier: 30,
      bonusCardCopies: 3,
      minCrackRatio: 0.25,
      bankPerWin: { gold: 180, xp: 60, fillPoints: 25 },
      bankPerLoss: { gold: 60, xp: 20, fillPoints: 10 },
    },
    clan: {
      defaultName: 'Viet Nam No.1',
      tag: 'VN1',
      description: 'Bang hội Chiến Tướng Elyndra · Hỗ trợ mảnh tướng mỗi ngày!',
      memberCount: 38,
      maxMembers: 50,
      minRankPoints: 800,
      requestCooldownSec: 14400,
      requestCardCopies: 2,
      requestXpBonus: 35,
      donateGoldReward: 25,
      donateXpReward: 15,
      seedMessages: [
        {
          sender: 'Chiến Tướng',
          role: 'Trưởng Lão',
          text: 'Vừa ghép Solan 3★ chiến thắng hoàn hảo!',
          color: '#4ADE80',
          timeLabel: '2 phút',
        },
        {
          sender: 'ToBi MG',
          role: 'Phó Bang',
          text: 'Có anh em nào test đội hình Bình Minh 6 không?',
          color: '#FFFFFF',
          timeLabel: '15 phút',
        },
        {
          sender: 'LyraMain',
          role: 'Thành Viên',
          text: 'Đã hiến tặng 3 thẻ Lyra cho kho bang hội',
          color: '#FACC15',
          timeLabel: '1 giờ',
        },
        {
          sender: 'Nami369',
          role: 'Thành Viên',
          text: 'Đã gia nhập bang hội Viet Nam No.1',
          color: '#4ADE80',
          timeLabel: '3 giờ',
        },
      ],
    },
    events: {
      seasonId: 'elyndra-w1',
      title: 'PHẦN THƯỞNG TUẦN · ĐẤU TRƯỜNG ELYNDRA',
      subtitle: 'Cấm 2 tướng khắc chế · Chọn Snake 5 tướng chủ lực · Ghép sao 3★!',
      resetLabel: 'CHẾ ĐỘ HÔM NAY · Đổi mới sau: 04g 33p',
      modeBadge: '5★',
      modeTitle: 'Đấu Trường Cấm & Chọn',
      milestones: [
        {
          id: 'ev_m1',
          iconKey: 'silver',
          label: '1x',
          highlight: true,
          requiredWins: 1,
          reward: { gold: 150, gems: 10, xp: 80, cardCopies: 1 },
        },
        {
          id: 'ev_m2',
          iconKey: 'gold',
          label: '1x',
          highlight: false,
          requiredWins: 2,
          reward: { gold: 250, gems: 20, xp: 120, cardCopies: 2 },
        },
        {
          id: 'ev_m3',
          iconKey: 'card',
          label: '86x',
          highlight: false,
          requiredWins: 4,
          reward: { gold: 100, gems: 0, xp: 100, cardCopies: 3 },
        },
        {
          id: 'ev_m4',
          iconKey: 'card_gold',
          label: '11x',
          highlight: false,
          requiredWins: 6,
          reward: { gold: 200, gems: 10, xp: 140, cardCopies: 4 },
        },
        {
          id: 'ev_m5',
          iconKey: 'coin',
          label: '550x',
          highlight: false,
          requiredWins: 8,
          reward: { gold: 550, gems: 0, xp: 80, cardCopies: 0 },
        },
        {
          id: 'ev_m6',
          iconKey: 'card_epic',
          label: '2x',
          highlight: false,
          requiredWins: 10,
          reward: { gold: 300, gems: 25, xp: 180, cardCopies: 5 },
        },
        {
          id: 'ev_m7',
          iconKey: 'magic',
          label: 'Chọn',
          highlight: false,
          requiredWins: 14,
          reward: { gold: 500, gems: 50, xp: 250, cardCopies: 6 },
        },
      ],
    },
    news: [
      {
        title: 'ĐẤU ONLINE PvP & CẤM CHỌN 1v1',
        body: 'Tạo mã phòng trực tuyến 12 ký tự, hỗ trợ cả Bộ bài 14 lá & Cấm Chọn Snake 1v1!',
      },
      {
        title: 'RẠP PHÁT LẠI REPLAY 3D',
        body: 'Tự động lưu 8 trận gần nhất và phát lại chính xác 100% ở tốc độ 1×/2×/4×.',
      },
      {
        title: 'LÒ RÈN & LƯU TRỮ NGUYÊN TỬ',
        body: 'Rèn nâng cấp thẻ bằng Vàng thật, bảo vệ dữ liệu chống hỏng tệp lưu.',
      },
    ],
    forge: {
      maxLevel: 20,
      levelStatGrowth: 0.05,
      costPerMana: 300,
      costPerLevel: 150,
      xpPerMana: 50,
      dailyDeals: [
        { heroId: 'lyra', goldCost: 200, xpGain: 60, copies: 1 },
        { heroId: 'solan', goldCost: 600, xpGain: 60, copies: 2 },
        { heroId: 'vesper', goldCost: 1200, xpGain: 60, copies: 3 },
      ],
    },
    deckPresets: [
      {
        id: 'dawn_vanguard',
        name: 'Bình Minh Tiên Phong',
        tag: 'Bình Minh 4 · Tiên Phong 2',
        color: '#F59E0B',
        cards: [
          'solan',
          'solan',
          'solan',
          'seren',
          'seren',
          'ezran',
          'ezran',
          'aurelia',
          'aurelia',
          'kira',
          'wind',
          'fire',
          'heal',
          'shield',
        ],
      },
      {
        id: 'storm_ranger',
        name: 'Lôi Đình Du Hiệp',
        tag: 'Lôi Đình 4 · Du Hiệp 2',
        color: '#38BDF8',
        cards: [
          'raiko',
          'raiko',
          'raiko',
          'orin',
          'orin',
          'zephyr',
          'zephyr',
          'lumi',
          'lyra',
          'lyra',
          'lightning',
          'haste',
          'wind',
          'shield',
        ],
      },
      {
        id: 'void_mage',
        name: 'Hư Không Thuật Sư',
        tag: 'Hư Không 4 · Thuật Sư 2',
        color: '#C084FC',
        cards: [
          'vesper',
          'vesper',
          'nyx',
          'nyx',
          'nyx',
          'zhar',
          'zhar',
          'vael',
          'vael',
          'isolde',
          'weaken',
          'ice',
          'fire',
          'wind',
        ],
      },
    ],
    arenaDecks: {
      defaultPlayerDeck: [...DEFAULT_ARENA_DECK],
      defaultEnemyDeck: [...ENEMY_ARENA_DECK],
    },
    traits: defaultMetaTraits(),
    copy: defaultMetaCopy(),
    quests: [
      {
        id: 'dq_play_1',
        category: 'daily',
        title: 'Ra Quân Đầu Ngày',
        desc: 'Hoàn thành 1 trận chiến tại Đấu Trường Elyndra',
        iconGroup: 'stat',
        iconKey: 'sword',
        stat: 'matchesPlayed',
        target: 1,
        gold: 250,
        gems: 10,
        xp: 60,
      },
      {
        id: 'dq_chest_1',
        category: 'daily',
        title: 'Thợ Săn Kho Báu',
        desc: 'Mở 1 Rương Báu Vật tại Sảnh Chính',
        iconGroup: 'stat',
        iconKey: 'star',
        stat: 'chestsOpened',
        target: 1,
        gold: 200,
        gems: 15,
        xp: 50,
      },
      {
        id: 'dq_towers_3',
        category: 'daily',
        title: 'Công Thành Đại Pháo',
        desc: 'Bắn sập 3 Trụ phòng thủ của đối phương',
        iconGroup: 'role',
        iconKey: 'ranger',
        stat: 'towersDestroyed',
        target: 3,
        gold: 350,
        gems: 15,
        xp: 80,
      },
      {
        id: 'dq_forge_2',
        category: 'daily',
        title: 'Bậc Thầy Lò Rèn',
        desc: 'Rèn thăng cấp hoặc chiêu mộ 2 thẻ tướng',
        iconGroup: 'role',
        iconKey: 'guardian',
        stat: 'cardsForged',
        target: 2,
        gold: 400,
        gems: 20,
        xp: 100,
      },
      {
        id: 'dq_sandbox_1',
        category: 'daily',
        title: 'Thử Nghiệm Tuyệt Kỹ 3★',
        desc: 'Triển khai tướng trong Chế độ Tập Luyện Sandbox 3D',
        iconGroup: 'origin',
        iconKey: 'storm',
        stat: 'sandboxTested',
        target: 1,
        gold: 300,
        gems: 20,
        xp: 75,
      },
      {
        id: 'ac_wins_3',
        category: 'achieve',
        title: 'Chiến Tướng Bất Bại I',
        desc: 'Giành 3 chiến thắng tại Đấu Trường',
        iconGroup: 'origin',
        iconKey: 'dawn',
        stat: 'wins',
        target: 3,
        gold: 600,
        gems: 35,
        xp: 180,
      },
      {
        id: 'ac_merge2_3',
        category: 'achieve',
        title: 'Cộng Hưởng Tinh Anh',
        desc: 'Đạt Hợp Nhất 2★ trong 3 trận đấu',
        iconGroup: 'stat',
        iconKey: 'star',
        stat: 'merges2Star',
        target: 3,
        gold: 550,
        gems: 30,
        xp: 150,
      },
      {
        id: 'ac_merge3_1',
        category: 'achieve',
        title: 'Thánh Hoá Hoàng Kim 3★',
        desc: 'Hợp nhất thành công tướng 3★ tối thượng',
        iconGroup: 'role',
        iconKey: 'vanguard',
        stat: 'merges3Star',
        target: 1,
        gold: 1000,
        gems: 60,
        xp: 300,
      },
      {
        id: 'ac_towers_10',
        category: 'achieve',
        title: 'Kẻ Huỷ Diệt Thành Trì',
        desc: 'Phá huỷ tổng cộng 10 Trụ bảo vệ địch',
        iconGroup: 'origin',
        iconKey: 'void',
        stat: 'towersDestroyed',
        target: 10,
        gold: 850,
        gems: 50,
        xp: 240,
      },
      {
        id: 'ac_forge_5',
        category: 'achieve',
        title: 'Thần Thợ Rèn Elyndra',
        desc: 'Rèn nâng cấp tổng cộng 5 cấp thẻ tướng',
        iconGroup: 'role',
        iconKey: 'support',
        stat: 'cardsForged',
        target: 5,
        gold: 900,
        gems: 55,
        xp: 250,
      },
    ],
    campaign: {
      chapterTitles: ['CHƯƠNG 1 · RỪNG THÌ THẦM', 'CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG'],
      stages: [
        {
          id: 'c1',
          index: 0,
          chapter: 'Chương 1 · Rừng Thì Thầm',
          name: 'Cửa Ngõ Rừng Thì Thầm',
          bossHero: 'lyra',
          bossName: 'Nữ Xạ Thủ Tán Rừng',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 2.5,
          bossAtkMult: 1.2,
          towerHpMult: 1.0,
          difficulty: 'story',
          enemyDeck: [
            'lyra',
            'lyra',
            'lyra',
            'brann',
            'brann',
            'kira',
            'kira',
            'solan',
            'solan',
            'aurelia',
            'wind',
            'heal',
            'shield',
            'haste',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'summon', label: 'Gọi Bầy Thợ Săn' }],
          rewards: { gold: 250, gems: 15, xp: 100 },
        },
        {
          id: 'c2',
          index: 1,
          chapter: 'Chương 1 · Rừng Thì Thầm',
          name: 'Hẻm Núi Tuyết Lở',
          bossHero: 'bjorn',
          bossName: 'Kỵ Sĩ Băng Tuyết',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 2.8,
          bossAtkMult: 1.28,
          towerHpMult: 1.06,
          difficulty: 'story',
          enemyDeck: [
            'bjorn',
            'bjorn',
            'bjorn',
            'kael',
            'kael',
            'mira',
            'mira',
            'lyra',
            'lyra',
            'solan',
            'ice',
            'wind',
            'shield',
            'heal',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'shockwave', label: 'Sóng Băng Chấn Động' }],
          rewards: { gold: 300, gems: 18, xp: 120 },
        },
        {
          id: 'c3',
          index: 2,
          chapter: 'Chương 1 · Rừng Thì Thầm',
          name: 'Vườn Hoa Mộng Ảo',
          bossHero: 'faelynn',
          bossName: 'Pháp Sư Hoa Rừng',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 3.1,
          bossAtkMult: 1.36,
          towerHpMult: 1.12,
          difficulty: 'story',
          enemyDeck: [
            'faelynn',
            'faelynn',
            'faelynn',
            'brann',
            'brann',
            'lyra',
            'lyra',
            'kira',
            'kira',
            'mira',
            'ice',
            'heal',
            'haste',
            'wind',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'enrage', label: 'Phấn Hoa Cuồng Nộ' }],
          rewards: { gold: 350, gems: 20, xp: 140 },
        },
        {
          id: 'c4',
          index: 3,
          chapter: 'Chương 1 · Rừng Thì Thầm',
          name: 'Tiền Đồn Sương Giá',
          bossHero: 'kael',
          bossName: 'Vệ Binh Sương Giá',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 3.5,
          bossAtkMult: 1.44,
          towerHpMult: 1.18,
          difficulty: 'normal',
          enemyDeck: [
            'kael',
            'kael',
            'kael',
            'isolde',
            'isolde',
            'bjorn',
            'bjorn',
            'mira',
            'mira',
            'raiko',
            'ice',
            'shield',
            'weaken',
            'wind',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'shockwave', label: 'Bão Tuyết Ngưng Đọng' }],
          rewards: { gold: 420, gems: 25, xp: 170 },
        },
        {
          id: 'c5',
          index: 4,
          chapter: 'Chương 1 · Rừng Thì Thầm',
          name: 'Đền Cổ Thụ Ngàn Năm',
          bossHero: 'brann',
          bossName: 'Đại Cổ Thụ Thức Tỉnh',
          bossStar: 3,
          isMajorBoss: true,
          bossHpMult: 4.2,
          bossAtkMult: 1.58,
          towerHpMult: 1.28,
          difficulty: 'normal',
          enemyDeck: [
            'brann',
            'brann',
            'brann',
            'faelynn',
            'faelynn',
            'lyra',
            'lyra',
            'kira',
            'kira',
            'aurelia',
            'heal',
            'shield',
            'haste',
            'fire',
          ],
          phases: [
            { atHpRatio: 0.75, kind: 'summon', label: 'Triệu Hồi Tinh Linh Rừng' },
            { atHpRatio: 0.5, kind: 'shockwave', label: 'Rễ Cổ Thụ Chấn Động' },
            { atHpRatio: 0.25, kind: 'enrage', label: 'Cuồng Nộ Thiên Nhiên' },
          ],
          rewards: { gold: 750, gems: 50, xp: 280 },
        },
        {
          id: 'c6',
          index: 5,
          chapter: 'Chương 2 · Pháo Đài Hư Không',
          name: 'Bóng Đêm Hư Ảnh',
          bossHero: 'nyx',
          bossName: 'Sát Thủ Hư Ảnh',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 4.4,
          bossAtkMult: 1.64,
          towerHpMult: 1.34,
          difficulty: 'normal',
          enemyDeck: [
            'nyx',
            'nyx',
            'nyx',
            'vael',
            'vael',
            'vesper',
            'vesper',
            'kira',
            'kira',
            'bjorn',
            'weaken',
            'ice',
            'wind',
            'fire',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'summon', label: 'Phân Thân Hư Ảnh' }],
          rewards: { gold: 550, gems: 30, xp: 220 },
        },
        {
          id: 'c7',
          index: 6,
          chapter: 'Chương 2 · Pháo Đài Hư Không',
          name: 'Tháp Sấm Cuồng Phong',
          bossHero: 'orin',
          bossName: 'Thần Sấm Cuồng Nộ',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 4.7,
          bossAtkMult: 1.72,
          towerHpMult: 1.4,
          difficulty: 'normal',
          enemyDeck: [
            'orin',
            'orin',
            'orin',
            'raiko',
            'raiko',
            'zephyr',
            'zephyr',
            'lumi',
            'lumi',
            'kael',
            'lightning',
            'haste',
            'wind',
            'shield',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'shockwave', label: 'Thiên Lôi Giáng Thế' }],
          rewards: { gold: 620, gems: 35, xp: 250 },
        },
        {
          id: 'c8',
          index: 7,
          chapter: 'Chương 2 · Pháo Đài Hư Không',
          name: 'Cổng Vàng Thánh Điện',
          bossHero: 'seren',
          bossName: 'Thánh Nữ Khiên Thái Dương',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 5.1,
          bossAtkMult: 1.8,
          towerHpMult: 1.46,
          difficulty: 'hard',
          enemyDeck: [
            'seren',
            'seren',
            'seren',
            'solan',
            'solan',
            'ezran',
            'ezran',
            'aurelia',
            'aurelia',
            'brann',
            'heal',
            'shield',
            'fire',
            'lightning',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'enrage', label: 'Ánh Sáng Phán Quyết' }],
          rewards: { gold: 720, gems: 40, xp: 290 },
        },
        {
          id: 'c9',
          index: 8,
          chapter: 'Chương 2 · Pháo Đài Hư Không',
          name: 'Hầm Ngục Nuốt Chửng',
          bossHero: 'zhar',
          bossName: 'Ác Quỷ Nuốt Chửng',
          bossStar: 2,
          isMajorBoss: false,
          bossHpMult: 5.5,
          bossAtkMult: 1.9,
          towerHpMult: 1.52,
          difficulty: 'hard',
          enemyDeck: [
            'zhar',
            'zhar',
            'zhar',
            'nyx',
            'nyx',
            'vael',
            'vael',
            'vesper',
            'vesper',
            'kael',
            'weaken',
            'fire',
            'ice',
            'wind',
          ],
          phases: [{ atHpRatio: 0.5, kind: 'enrage', label: 'Cơn Đói Hư Không' }],
          rewards: { gold: 840, gems: 45, xp: 330 },
        },
        {
          id: 'c10',
          index: 9,
          chapter: 'Chương 2 · Pháo Đài Hư Không',
          name: 'Ngai Vàng Tinh Vân',
          bossHero: 'vesper',
          bossName: 'Chúa Tể Tinh Vân Hư Không',
          bossStar: 3,
          isMajorBoss: true,
          bossHpMult: 6.0,
          bossAtkMult: 2.0,
          towerHpMult: 1.6,
          difficulty: 'hard',
          enemyDeck: [
            'vesper',
            'vesper',
            'vesper',
            'zhar',
            'zhar',
            'nyx',
            'nyx',
            'vael',
            'vael',
            'orin',
            'weaken',
            'fire',
            'lightning',
            'ice',
          ],
          phases: [
            { atHpRatio: 0.75, kind: 'shockwave', label: 'Hư Không Bùng Nổ' },
            { atHpRatio: 0.5, kind: 'summon', label: 'Khe Nứt Hư Ảnh' },
            { atHpRatio: 0.25, kind: 'enrage', label: 'Tinh Vân Tận Diệt' },
          ],
          rewards: { gold: 1500, gems: 100, xp: 550 },
        },
      ],
      starThresholds: [0.5, 0.9],
      repeatRewardRatio: 0.3,
      nightmare: {
        bossHpMult: 1.6,
        bossAtkMult: 1.35,
        towerHpMult: 1.25,
        difficulty: 'hard',
        bossStar: 3,
        extraPhase: { atHpRatio: 0.15, kind: 'shockwave', label: 'Ác Mộng Bùng Phát' },
        rewardMult: { gold: 1.0, gems: 1.5, xp: 1.2 },
      },
      daily: {
        rewards: { gold: 300, gems: 40, xp: 150 },
        modifiers: [
          { id: 'iron_towers', label: 'Tháp Sắt', desc: 'Máu trụ địch tăng 35%', value: 1.35 },
          { id: 'berserk_boss', label: 'Trùm Cuồng Nộ', desc: 'Công Boss tăng 30% từ đầu trận', value: 1.3 },
          { id: 'swift_foes', label: 'Tốc Hành Địch', desc: 'Tốc chạy quân địch tăng 15%', value: 1.15 },
          { id: 'mana_surge', label: 'Trào Dâng Mana', desc: 'Hai bên khởi đầu tối đa 10 Mana', value: 1 },
          { id: 'fragile_core', label: 'Lõi Mong Manh', desc: 'Lõi chính phe ta khởi đầu với 85% máu', value: 0.85 },
          { id: 'twin_boss', label: 'Song Trùng Boss', desc: 'Xuất hiện thêm bản sao Boss ở làn trên', value: 1 },
        ],
      },
      boss: {
        spawnX: 9.2,
        enrageAttackMult: 1.5,
        enrageSpeedMult: 1.2,
        summonCount: 2,
        shockwaveRadius: 4.0,
        shockwaveHpRatio: 0.18,
        defeatCoreDamageRatio: 0.15,
        twinHpRatio: 0.5,
        visualScale: 1.45,
      },
    },
  };
}

/** Non-destructively backfill missing v17/v18/v20/v21 fields onto older MetaConfig objects. */
export function upgradeMeta(raw: unknown): MetaConfig {
  const def = defaultMeta();
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return def;
  const r = structuredClone(raw) as Partial<MetaConfig>;
  const rChests = (r.chests && typeof r.chests === 'object' ? r.chests : {}) as Partial<MetaConfig['chests']>;
  const rTierRewards = (
    rChests.tierRewards && typeof rChests.tierRewards === 'object' ? rChests.tierRewards : {}
  ) as Partial<MetaConfig['chests']['tierRewards']>;
  const rStarter =
    r.starterProfile && typeof r.starterProfile === 'object' ? r.starterProfile : undefined;
  const rCastle = r.castleLevel && typeof r.castleLevel === 'object' ? r.castleLevel : undefined;
  const rVault = (r.vault && typeof r.vault === 'object' ? r.vault : undefined) as Partial<VaultConfig> | undefined;
  const rClan = (r.clan && typeof r.clan === 'object' ? r.clan : undefined) as Partial<ClanConfig> | undefined;
  const rEvents = (r.events && typeof r.events === 'object' ? r.events : undefined) as
    | Partial<MetaConfig['events']>
    | undefined;
  const rForge = (r.forge && typeof r.forge === 'object' ? r.forge : undefined) as
    | Partial<MetaConfig['forge']>
    | undefined;
  const rTutorial = (r.tutorial && typeof r.tutorial === 'object' ? r.tutorial : undefined) as
    | Partial<MetaConfig['tutorial']>
    | undefined;
  const rArenaDecks =
    r.arenaDecks && typeof r.arenaDecks === 'object' && !Array.isArray(r.arenaDecks)
      ? (r.arenaDecks as Partial<MetaArenaDecks>)
      : undefined;
  const rTraits =
    r.traits && typeof r.traits === 'object' && !Array.isArray(r.traits)
      ? (r.traits as {
          origins?: Partial<Record<OriginId, Partial<MetaTraitDisplay>>>;
          roles?: Partial<Record<RoleId, Partial<MetaTraitDisplay>>>;
        })
      : undefined;
  const upgradedTraits = defaultMetaTraits();
  if (rTraits?.origins && typeof rTraits.origins === 'object' && !Array.isArray(rTraits.origins)) {
    for (const id of ORIGIN_IDS) {
      const ov = rTraits.origins[id];
      if (ov && typeof ov === 'object' && !Array.isArray(ov)) {
        upgradedTraits.origins[id] = { ...upgradedTraits.origins[id], ...ov };
      }
    }
  }
  if (rTraits?.roles && typeof rTraits.roles === 'object' && !Array.isArray(rTraits.roles)) {
    for (const id of ROLE_IDS) {
      const ov = rTraits.roles[id];
      if (ov && typeof ov === 'object' && !Array.isArray(ov)) {
        upgradedTraits.roles[id] = { ...upgradedTraits.roles[id], ...ov };
      }
    }
  }
  const rCopy =
    r.copy && typeof r.copy === 'object' && !Array.isArray(r.copy)
      ? (r.copy as Partial<MetaUiCopy>)
      : undefined;
  const rCampaign =
    r.campaign && typeof r.campaign === 'object' && !Array.isArray(r.campaign)
      ? (r.campaign as Partial<MetaConfig['campaign']>)
      : undefined;
  const upgradedMilestones: EventMilestoneDef[] = Array.isArray(rEvents?.milestones)
    ? rEvents.milestones.map((ms, idx) => {
        const fb = def.events.milestones[idx] ?? {
          id: `ev_m${idx + 1}`,
          iconKey: 'silver',
          label: '1x',
          highlight: false,
          requiredWins: (idx + 1) * 2,
          reward: { gold: 150, gems: 10, xp: 80, cardCopies: 1 },
        };
        const mObj = (ms && typeof ms === 'object' ? ms : {}) as Partial<EventMilestoneDef>;
        return {
          id: mObj.id ?? fb.id,
          iconKey: mObj.iconKey ?? fb.iconKey,
          label: mObj.label ?? fb.label,
          highlight: typeof mObj.highlight === 'boolean' ? mObj.highlight : fb.highlight,
          requiredWins: mObj.requiredWins ?? fb.requiredWins,
          reward:
            mObj.reward && typeof mObj.reward === 'object'
              ? { ...fb.reward, ...mObj.reward }
              : fb.reward,
        };
      })
    : def.events.milestones;
  const upgradedDeals: ForgeDealDef[] = Array.isArray(rForge?.dailyDeals)
    ? rForge.dailyDeals.map((deal, idx) => {
        const dObj = (deal && typeof deal === 'object' ? deal : {}) as Partial<ForgeDealDef>;
        const defaultCopies = def.forge.dailyDeals[idx]?.copies ?? 1;
        return {
          heroId: dObj.heroId ?? def.forge.dailyDeals[0].heroId,
          goldCost: dObj.goldCost ?? 300,
          xpGain: dObj.xpGain ?? 60,
          copies: dObj.copies ?? defaultCopies,
        };
      })
    : def.forge.dailyDeals;
  return {
    ...def,
    ...r,
    starterProfile: rStarter ? { ...def.starterProfile, ...rStarter } : def.starterProfile,
    castleLevel: rCastle ? { ...def.castleLevel, ...rCastle } : def.castleLevel,
    rankTiers: r.rankTiers ?? def.rankTiers,
    chests: {
      ...def.chests,
      ...rChests,
      victoryCrowns: rChests.victoryCrowns ?? def.chests.victoryCrowns,
      cardBonusCopies: rChests.cardBonusCopies ?? def.chests.cardBonusCopies,
      tierRewards: {
        silver:
          rTierRewards.silver && typeof rTierRewards.silver === 'object'
            ? { ...def.chests.tierRewards.silver, ...rTierRewards.silver }
            : def.chests.tierRewards.silver,
        gold:
          rTierRewards.gold && typeof rTierRewards.gold === 'object'
            ? { ...def.chests.tierRewards.gold, ...rTierRewards.gold }
            : def.chests.tierRewards.gold,
        magic:
          rTierRewards.magic && typeof rTierRewards.magic === 'object'
            ? { ...def.chests.tierRewards.magic, ...rTierRewards.magic }
            : def.chests.tierRewards.magic,
      },
    },
    aiOpponentName: r.aiOpponentName ?? def.aiOpponentName,
    leaderboardBots: r.leaderboardBots ?? def.leaderboardBots,
    tutorial: rTutorial
      ? {
          enabled: typeof rTutorial.enabled === 'boolean' ? rTutorial.enabled : def.tutorial.enabled,
          reward:
            rTutorial.reward && typeof rTutorial.reward === 'object'
              ? { ...def.tutorial.reward, ...rTutorial.reward }
              : def.tutorial.reward,
          steps: rTutorial.steps ?? def.tutorial.steps,
        }
      : def.tutorial,
    forge: rForge
      ? {
          ...def.forge,
          ...rForge,
          dailyDeals: upgradedDeals,
        }
      : def.forge,
    vault: rVault
      ? {
          ...def.vault,
          ...rVault,
          bankPerWin: rVault.bankPerWin ? { ...def.vault.bankPerWin, ...rVault.bankPerWin } : def.vault.bankPerWin,
          bankPerLoss: rVault.bankPerLoss
            ? { ...def.vault.bankPerLoss, ...rVault.bankPerLoss }
            : def.vault.bankPerLoss,
        }
      : def.vault,
    clan: rClan
      ? {
          ...def.clan,
          ...rClan,
          seedMessages: rClan.seedMessages ?? def.clan.seedMessages,
        }
      : def.clan,
    events: rEvents
      ? {
          ...def.events,
          ...rEvents,
          seasonId: rEvents.seasonId ?? def.events.seasonId,
          modeBadge: rEvents.modeBadge ?? def.events.modeBadge,
          modeTitle: rEvents.modeTitle ?? def.events.modeTitle,
          milestones: upgradedMilestones,
        }
      : def.events,
    news: r.news ?? def.news,
    arenaDecks: rArenaDecks
      ? {
          defaultPlayerDeck: rArenaDecks.defaultPlayerDeck ?? def.arenaDecks.defaultPlayerDeck,
          defaultEnemyDeck: rArenaDecks.defaultEnemyDeck ?? def.arenaDecks.defaultEnemyDeck,
        }
      : def.arenaDecks,
    traits: upgradedTraits,
    copy: rCopy ? { ...def.copy, ...rCopy } : def.copy,
    campaign: rCampaign
      ? {
          ...def.campaign,
          ...rCampaign,
          chapterTitles: rCampaign.chapterTitles ?? def.campaign.chapterTitles,
          stages: rCampaign.stages ?? def.campaign.stages,
          starThresholds: rCampaign.starThresholds ?? def.campaign.starThresholds,
          nightmare:
            rCampaign.nightmare && typeof rCampaign.nightmare === 'object' && !Array.isArray(rCampaign.nightmare)
              ? { ...def.campaign.nightmare, ...rCampaign.nightmare }
              : def.campaign.nightmare,
          daily:
            rCampaign.daily && typeof rCampaign.daily === 'object' && !Array.isArray(rCampaign.daily)
              ? { ...def.campaign.daily, ...rCampaign.daily }
              : def.campaign.daily,
          boss:
            rCampaign.boss && typeof rCampaign.boss === 'object' && !Array.isArray(rCampaign.boss)
              ? { ...def.campaign.boss, ...rCampaign.boss }
              : def.campaign.boss,
        }
      : def.campaign,
  };
}

export const normalizeMeta = upgradeMeta;

export function metaOf(content: { meta?: MetaConfig }): MetaConfig {
  return content.meta ? upgradeMeta(content.meta) : defaultMeta();
}

export function validateMeta(m: MetaConfig, gameplay: GameplayConfig) {
  const fail = (path: string): never => {
    throw new Error(`Meta ${path} không hợp lệ.`);
  };
  const num = (v: unknown, path: string, min = 0, max = 1000000, integer = false) => {
    if (
      typeof v !== 'number' ||
      !Number.isFinite(v) ||
      v < min ||
      v > max ||
      (integer && !Number.isInteger(v))
    )
      fail(path);
  };
  const str = (v: unknown, path: string, max = 300) => {
    if (typeof v !== 'string' || !v.trim().length || v.length > max) fail(path);
  };
  const obj = (v: unknown, path: string, keys: string[]) => {
    if (
      !v ||
      typeof v !== 'object' ||
      Array.isArray(v) ||
      Object.keys(v).some((k) => !keys.includes(k)) ||
      keys.some((k) => !Object.hasOwn(v, k))
    )
      fail(path);
  };
  const checkRewards = (r: RewardBundle, path: string) => {
    obj(r, path, ['gold', 'gems', 'xp']);
    num(r.gold, `${path}.gold`, 0, 1000000, true);
    num(r.gems, `${path}.gems`, 0, 1000000, true);
    num(r.xp, `${path}.xp`, 0, 1000000, true);
  };
  const checkPhase = (p: BossPhaseDef, path: string) => {
    obj(p, path, ['atHpRatio', 'kind', 'label']);
    if (typeof p.atHpRatio !== 'number' || !Number.isFinite(p.atHpRatio) || p.atHpRatio <= 0 || p.atHpRatio >= 1)
      fail(`${path}.atHpRatio`);
    if (!['enrage', 'summon', 'shockwave'].includes(p.kind)) fail(`${path}.kind`);
    str(p.label, `${path}.label`, 120);
  };

  const defGameplay = defaultGameplay();
  const arenaGameplay: GameplayConfig = {
    ...gameplay,
    deck: defGameplay.deck,
    arena: gameplay.arena ?? defGameplay.arena,
  };

  obj(m, '', [
    'starterProfile',
    'castleLevel',
    'rankTiers',
    'matchRewards',
    'chests',
    'aiOpponentName',
    'leaderboardBots',
    'tutorial',
    'vault',
    'clan',
    'events',
    'news',
    'forge',
    'deckPresets',
    'arenaDecks',
    'traits',
    'copy',
    'quests',
    'campaign',
  ]);

  // starterProfile
  obj(m.starterProfile, 'starterProfile', ['gold', 'gems', 'xp', 'rankPoints']);
  num(m.starterProfile.gold, 'starterProfile.gold', 0, 10000000, true);
  num(m.starterProfile.gems, 'starterProfile.gems', 0, 10000000, true);
  num(m.starterProfile.xp, 'starterProfile.xp', 0, 10000000, true);
  num(m.starterProfile.rankPoints, 'starterProfile.rankPoints', 0, 100000, true);

  // castleLevel
  obj(m.castleLevel, 'castleLevel', ['baseLevel', 'xpPerLevel', 'maxLevel']);
  num(m.castleLevel.baseLevel, 'castleLevel.baseLevel', 1, 100, true);
  num(m.castleLevel.xpPerLevel, 'castleLevel.xpPerLevel', 1, 1000000, true);
  num(m.castleLevel.maxLevel, 'castleLevel.maxLevel', m.castleLevel.baseLevel, 100, true);

  // rankTiers
  if (!Array.isArray(m.rankTiers) || m.rankTiers.length < 2 || m.rankTiers.length > 16) fail('rankTiers');
  const tierIds = new Set<string>();
  let prevMin = -1;
  for (let i = 0; i < m.rankTiers.length; i++) {
    const rt = m.rankTiers[i];
    obj(rt, `rankTiers[${i}]`, ['id', 'name', 'minPoints', 'color']);
    str(rt.id, `rankTiers[${i}].id`, 64);
    if (tierIds.has(rt.id)) fail(`rankTiers[${i}].id`);
    tierIds.add(rt.id);
    str(rt.name, `rankTiers[${i}].name`, 80);
    num(rt.minPoints, `rankTiers[${i}].minPoints`, 0, 100000, true);
    if (i === 0 && rt.minPoints !== 0) fail('rankTiers[0].minPoints');
    if (rt.minPoints <= prevMin) fail(`rankTiers[${i}].minPoints`);
    prevMin = rt.minPoints;
    if (typeof rt.color !== 'string' || !/^#[a-f\d]{6}$/i.test(rt.color)) fail(`rankTiers[${i}].color`);
  }

  // matchRewards
  obj(m.matchRewards, 'matchRewards', ['win', 'loss']);
  for (const k of ['win', 'loss'] as const) {
    const b = m.matchRewards[k];
    obj(b, `matchRewards.${k}`, ['gold', 'gems', 'xp', 'rankPoints']);
    num(b.gold, `matchRewards.${k}.gold`, 0, 1000000, true);
    num(b.gems, `matchRewards.${k}.gems`, 0, 1000000, true);
    num(b.xp, `matchRewards.${k}.xp`, 0, 1000000, true);
    num(b.rankPoints, `matchRewards.${k}.rankPoints`, 0, 10000, true);
  }

  // chests
  obj(m.chests, 'chests', [
    'initialUnlockSeconds',
    'resetUnlockSeconds',
    'readyOpenGems',
    'victoryCrowns',
    'cardBonusCopies',
    'speedup',
    'openReward',
    'tierRewards',
  ]);
  for (const key of ['initialUnlockSeconds', 'resetUnlockSeconds'] as const) {
    const arr = m.chests[key];
    if (!Array.isArray(arr) || arr.length !== 3) fail(`chests.${key}`);
    for (let i = 0; i < 3; i++) num(arr[i], `chests.${key}[${i}]`, 0, 86400 * 7, true);
  }
  num(m.chests.readyOpenGems, 'chests.readyOpenGems', 0, 10000, true);
  num(m.chests.victoryCrowns, 'chests.victoryCrowns', 1, 50, true);
  if (!Array.isArray(m.chests.cardBonusCopies) || m.chests.cardBonusCopies.length !== 3)
    fail('chests.cardBonusCopies');
  for (let i = 0; i < 3; i++) num(m.chests.cardBonusCopies[i], `chests.cardBonusCopies[${i}]`, 1, 100, true);
  obj(m.chests.speedup, 'chests.speedup', ['secondsPerGem', 'minGems', 'maxGems']);
  num(m.chests.speedup.secondsPerGem, 'chests.speedup.secondsPerGem', 1, 86400);
  num(m.chests.speedup.minGems, 'chests.speedup.minGems', 0, 10000, true);
  num(m.chests.speedup.maxGems, 'chests.speedup.maxGems', m.chests.speedup.minGems, 10000, true);
  checkRewards(m.chests.openReward, 'chests.openReward');
  obj(m.chests.tierRewards, 'chests.tierRewards', ['silver', 'gold', 'magic']);
  for (const tier of ['silver', 'gold', 'magic'] as const) {
    checkRewards(m.chests.tierRewards[tier], `chests.tierRewards.${tier}`);
  }

  // aiOpponentName, leaderboardBots & tutorial
  str(m.aiOpponentName, 'aiOpponentName', 48);
  if (!Array.isArray(m.leaderboardBots) || m.leaderboardBots.length < 1 || m.leaderboardBots.length > 20)
    fail('leaderboardBots');
  for (let i = 0; i < m.leaderboardBots.length; i++) {
    const bot = m.leaderboardBots[i];
    obj(bot, `leaderboardBots[${i}]`, ['name', 'clan', 'points', 'color']);
    str(bot.name, `leaderboardBots[${i}].name`, 48);
    str(bot.clan, `leaderboardBots[${i}].clan`, 64);
    num(bot.points, `leaderboardBots[${i}].points`, 0, 100000, true);
    if (typeof bot.color !== 'string' || !/^#[a-f\d]{6}$/i.test(bot.color))
      fail(`leaderboardBots[${i}].color`);
  }
  obj(m.tutorial, 'tutorial', ['enabled', 'reward', 'steps']);
  if (typeof m.tutorial.enabled !== 'boolean') fail('tutorial.enabled');
  checkRewards(m.tutorial.reward, 'tutorial.reward');
  if (!Array.isArray(m.tutorial.steps) || m.tutorial.steps.length !== 4) fail('tutorial.steps');
  for (let i = 0; i < 4; i++) str(m.tutorial.steps[i], `tutorial.steps[${i}]`, 300);

  // vault
  const v = m.vault;
  obj(v, 'vault', [
    'enabled',
    'title',
    'maxTier',
    'baseCapacityGold',
    'goldCapacityPerTier',
    'baseCapacityXp',
    'xpCapacityPerTier',
    'baseGemCost',
    'gemCostPerTier',
    'bonusCardCopies',
    'minCrackRatio',
    'bankPerWin',
    'bankPerLoss',
  ]);
  if (typeof v.enabled !== 'boolean') fail('vault.enabled');
  str(v.title, 'vault.title', 100);
  num(v.maxTier, 'vault.maxTier', 1, 50, true);
  num(v.baseCapacityGold, 'vault.baseCapacityGold', 0, 1000000, true);
  num(v.goldCapacityPerTier, 'vault.goldCapacityPerTier', 0, 1000000, true);
  num(v.baseCapacityXp, 'vault.baseCapacityXp', 0, 1000000, true);
  num(v.xpCapacityPerTier, 'vault.xpCapacityPerTier', 0, 1000000, true);
  num(v.baseGemCost, 'vault.baseGemCost', 0, 100000, true);
  num(v.gemCostPerTier, 'vault.gemCostPerTier', 0, 100000, true);
  num(v.bonusCardCopies, 'vault.bonusCardCopies', 0, 50, true);
  num(v.minCrackRatio, 'vault.minCrackRatio', 0, 1);
  for (const bk of ['bankPerWin', 'bankPerLoss'] as const) {
    const br = v[bk];
    obj(br, `vault.${bk}`, ['gold', 'xp', 'fillPoints']);
    num(br.gold, `vault.${bk}.gold`, 0, 1000000, true);
    num(br.xp, `vault.${bk}.xp`, 0, 1000000, true);
    num(br.fillPoints, `vault.${bk}.fillPoints`, 0, 10000, true);
  }

  // clan
  const cl = m.clan;
  obj(cl, 'clan', [
    'defaultName',
    'tag',
    'description',
    'memberCount',
    'maxMembers',
    'minRankPoints',
    'requestCooldownSec',
    'requestCardCopies',
    'requestXpBonus',
    'donateGoldReward',
    'donateXpReward',
    'seedMessages',
  ]);
  str(cl.defaultName, 'clan.defaultName', 64);
  str(cl.tag, 'clan.tag', 16);
  str(cl.description, 'clan.description', 200);
  num(cl.memberCount, 'clan.memberCount', 1, 100, true);
  num(cl.maxMembers, 'clan.maxMembers', cl.memberCount, 100, true);
  num(cl.minRankPoints, 'clan.minRankPoints', 0, 10000, true);
  num(cl.requestCooldownSec, 'clan.requestCooldownSec', 60, 86400, true);
  num(cl.requestCardCopies, 'clan.requestCardCopies', 1, 50, true);
  num(cl.requestXpBonus, 'clan.requestXpBonus', 0, 5000, true);
  num(cl.donateGoldReward, 'clan.donateGoldReward', 0, 5000, true);
  num(cl.donateXpReward, 'clan.donateXpReward', 0, 5000, true);
  if (!Array.isArray(cl.seedMessages) || cl.seedMessages.length < 1 || cl.seedMessages.length > 20)
    fail('clan.seedMessages');
  for (let i = 0; i < cl.seedMessages.length; i++) {
    const msg = cl.seedMessages[i];
    obj(msg, `clan.seedMessages[${i}]`, ['sender', 'role', 'text', 'color', 'timeLabel']);
    str(msg.sender, `clan.seedMessages[${i}].sender`, 64);
    str(msg.role, `clan.seedMessages[${i}].role`, 40);
    str(msg.text, `clan.seedMessages[${i}].text`, 300);
    if (typeof msg.color !== 'string' || !/^#[a-f\d]{6}$/i.test(msg.color))
      fail(`clan.seedMessages[${i}].color`);
    str(msg.timeLabel, `clan.seedMessages[${i}].timeLabel`, 40);
  }

  // events
  obj(m.events, 'events', ['seasonId', 'title', 'subtitle', 'resetLabel', 'modeBadge', 'modeTitle', 'milestones']);
  str(m.events.seasonId, 'events.seasonId', 64);
  str(m.events.title, 'events.title', 200);
  str(m.events.subtitle, 'events.subtitle', 200);
  str(m.events.resetLabel, 'events.resetLabel', 200);
  str(m.events.modeBadge, 'events.modeBadge', 32);
  str(m.events.modeTitle, 'events.modeTitle', 120);
  if (!Array.isArray(m.events.milestones) || m.events.milestones.length < 1 || m.events.milestones.length > 12)
    fail('events.milestones');
  const milestoneIds = new Set<string>();
  for (let i = 0; i < m.events.milestones.length; i++) {
    const ms = m.events.milestones[i];
    obj(ms, `events.milestones[${i}]`, ['id', 'iconKey', 'label', 'highlight', 'requiredWins', 'reward']);
    str(ms.id, `events.milestones[${i}].id`, 64);
    if (milestoneIds.has(ms.id)) fail(`events.milestones[${i}].id`);
    milestoneIds.add(ms.id);
    str(ms.iconKey, `events.milestones[${i}].iconKey`, 32);
    str(ms.label, `events.milestones[${i}].label`, 64);
    if (typeof ms.highlight !== 'boolean') fail(`events.milestones[${i}].highlight`);
    num(ms.requiredWins, `events.milestones[${i}].requiredWins`, 1, 200, true);
    obj(ms.reward, `events.milestones[${i}].reward`, ['gold', 'gems', 'xp', 'cardCopies']);
    num(ms.reward.gold, `events.milestones[${i}].reward.gold`, 0, 1000000, true);
    num(ms.reward.gems, `events.milestones[${i}].reward.gems`, 0, 1000000, true);
    num(ms.reward.xp, `events.milestones[${i}].reward.xp`, 0, 1000000, true);
    num(ms.reward.cardCopies, `events.milestones[${i}].reward.cardCopies`, 0, 100, true);
  }

  // news
  if (!Array.isArray(m.news) || m.news.length < 1 || m.news.length > 12) fail('news');
  for (let i = 0; i < m.news.length; i++) {
    const item = m.news[i];
    obj(item, `news[${i}]`, ['title', 'body']);
    str(item.title, `news[${i}].title`, 120);
    str(item.body, `news[${i}].body`, 400);
  }

  // forge
  obj(m.forge, 'forge', ['maxLevel', 'levelStatGrowth', 'costPerMana', 'costPerLevel', 'xpPerMana', 'dailyDeals']);
  num(m.forge.maxLevel, 'forge.maxLevel', 1, 50, true);
  num(m.forge.levelStatGrowth, 'forge.levelStatGrowth', 0, 1);
  num(m.forge.costPerMana, 'forge.costPerMana', 0, 100000, true);
  num(m.forge.costPerLevel, 'forge.costPerLevel', 0, 100000, true);
  num(m.forge.xpPerMana, 'forge.xpPerMana', 0, 100000, true);
  if (!Array.isArray(m.forge.dailyDeals) || !m.forge.dailyDeals.length || m.forge.dailyDeals.length > 10)
    fail('forge.dailyDeals');
  for (let i = 0; i < m.forge.dailyDeals.length; i++) {
    const deal = m.forge.dailyDeals[i];
    if (
      !deal ||
      typeof deal !== 'object' ||
      Array.isArray(deal) ||
      Object.keys(deal).some((k) => !['heroId', 'goldCost', 'xpGain', 'copies'].includes(k)) ||
      ['heroId', 'goldCost', 'xpGain'].some((k) => !Object.hasOwn(deal, k))
    )
      fail(`forge.dailyDeals[${i}]`);
    if (typeof deal.heroId !== 'string' || !Object.hasOwn(HERO_MAP, deal.heroId))
      fail(`forge.dailyDeals[${i}].heroId`);
    num(deal.goldCost, `forge.dailyDeals[${i}].goldCost`, 0, 1000000, true);
    num(deal.xpGain, `forge.dailyDeals[${i}].xpGain`, 0, 1000000, true);
    if (deal.copies !== undefined) num(deal.copies, `forge.dailyDeals[${i}].copies`, 1, 50, true);
  }

  // deckPresets
  if (!Array.isArray(m.deckPresets) || !m.deckPresets.length || m.deckPresets.length > 10)
    fail('deckPresets');
  const presetIds = new Set<string>();
  for (let i = 0; i < m.deckPresets.length; i++) {
    const p = m.deckPresets[i];
    obj(p, `deckPresets[${i}]`, ['id', 'name', 'tag', 'color', 'cards']);
    str(p.id, `deckPresets[${i}].id`, 64);
    if (presetIds.has(p.id)) fail(`deckPresets[${i}].id`);
    presetIds.add(p.id);
    str(p.name, `deckPresets[${i}].name`, 100);
    str(p.tag, `deckPresets[${i}].tag`, 120);
    if (typeof p.color !== 'string' || !/^#[a-f\d]{6}$/i.test(p.color)) fail(`deckPresets[${i}].color`);
    if (arenaDeckError(p.cards, arenaGameplay) !== null) fail(`deckPresets[${i}].cards`);
  }

  // arenaDecks
  obj(m.arenaDecks, 'arenaDecks', ['defaultPlayerDeck', 'defaultEnemyDeck']);
  if (arenaDeckError(m.arenaDecks.defaultPlayerDeck, arenaGameplay) !== null)
    fail('arenaDecks.defaultPlayerDeck');
  if (arenaDeckError(m.arenaDecks.defaultEnemyDeck, arenaGameplay) !== null)
    fail('arenaDecks.defaultEnemyDeck');

  // traits
  obj(m.traits, 'traits', ['origins', 'roles']);
  obj(m.traits.origins, 'traits.origins', [...ORIGIN_IDS]);
  for (const oid of ORIGIN_IDS) {
    const td = m.traits.origins[oid];
    obj(td, `traits.origins.${oid}`, ['name', 'title', 'summary', 'color']);
    str(td.name, `traits.origins.${oid}.name`, 32);
    str(td.title, `traits.origins.${oid}.title`, 48);
    str(td.summary, `traits.origins.${oid}.summary`, 160);
    if (typeof td.color !== 'string' || !/^#[a-f\d]{6}$/i.test(td.color))
      fail(`traits.origins.${oid}.color`);
  }
  obj(m.traits.roles, 'traits.roles', [...ROLE_IDS]);
  for (const rid of ROLE_IDS) {
    const td = m.traits.roles[rid];
    obj(td, `traits.roles.${rid}`, ['name', 'title', 'summary', 'color']);
    str(td.name, `traits.roles.${rid}.name`, 32);
    str(td.title, `traits.roles.${rid}.title`, 48);
    str(td.summary, `traits.roles.${rid}.summary`, 160);
    if (typeof td.color !== 'string' || !/^#[a-f\d]{6}$/i.test(td.color))
      fail(`traits.roles.${rid}.color`);
  }

  // copy
  obj(m.copy, 'copy', [
    'playerDefaultName',
    'mulliganTitle',
    'mulliganBanner',
    'mulliganHint',
    'mulliganReadyCta',
    'doubleManaBanner',
    'overtimeBanner',
  ]);
  str(m.copy.playerDefaultName, 'copy.playerDefaultName', 24);
  str(m.copy.mulliganTitle, 'copy.mulliganTitle', 48);
  str(m.copy.mulliganBanner, 'copy.mulliganBanner', 64);
  str(m.copy.mulliganHint, 'copy.mulliganHint', 120);
  str(m.copy.mulliganReadyCta, 'copy.mulliganReadyCta', 36);
  str(m.copy.doubleManaBanner, 'copy.doubleManaBanner', 48);
  str(m.copy.overtimeBanner, 'copy.overtimeBanner', 64);

  // quests
  if (!Array.isArray(m.quests) || !m.quests.length || m.quests.length > 50) fail('quests');
  const questIds = new Set<string>();
  for (let i = 0; i < m.quests.length; i++) {
    const q = m.quests[i];
    obj(q, `quests[${i}]`, [
      'id',
      'category',
      'title',
      'desc',
      'iconGroup',
      'iconKey',
      'stat',
      'target',
      'gold',
      'gems',
      'xp',
    ]);
    str(q.id, `quests[${i}].id`, 64);
    if (questIds.has(q.id)) fail(`quests[${i}].id`);
    questIds.add(q.id);
    if (!['daily', 'achieve', 'achievement'].includes(q.category)) fail(`quests[${i}].category`);
    str(q.title, `quests[${i}].title`, 120);
    str(q.desc, `quests[${i}].desc`, 300);
    str(q.iconGroup, `quests[${i}].iconGroup`, 32);
    str(q.iconKey, `quests[${i}].iconKey`, 32);
    if (!QUEST_STAT_KEYS.includes(q.stat)) fail(`quests[${i}].stat`);
    num(q.target, `quests[${i}].target`, 1, 100000, true);
    num(q.gold, `quests[${i}].gold`, 0, 1000000, true);
    num(q.gems, `quests[${i}].gems`, 0, 1000000, true);
    num(q.xp, `quests[${i}].xp`, 0, 1000000, true);
  }

  // campaign
  const c = m.campaign;
  obj(c, 'campaign', [
    'chapterTitles',
    'stages',
    'starThresholds',
    'repeatRewardRatio',
    'nightmare',
    'daily',
    'boss',
  ]);
  if (!Array.isArray(c.chapterTitles) || c.chapterTitles.length !== 2) fail('campaign.chapterTitles');
  str(c.chapterTitles[0], 'campaign.chapterTitles[0]', 60);
  str(c.chapterTitles[1], 'campaign.chapterTitles[1]', 60);
  if (!Array.isArray(c.stages) || c.stages.length !== 10) fail('campaign.stages');
  const stageIds = new Set<string>();
  for (let i = 0; i < 10; i++) {
    const s = c.stages[i];
    obj(s, `campaign.stages[${i}]`, [
      'id',
      'index',
      'chapter',
      'name',
      'bossHero',
      'bossName',
      'bossStar',
      'isMajorBoss',
      'bossHpMult',
      'bossAtkMult',
      'towerHpMult',
      'difficulty',
      'enemyDeck',
      'phases',
      'rewards',
    ]);
    str(s.id, `campaign.stages[${i}].id`, 32);
    if (stageIds.has(s.id)) fail(`campaign.stages[${i}].id`);
    stageIds.add(s.id);
    if (s.index !== i) fail(`campaign.stages[${i}].index`);
    str(s.chapter, `campaign.stages[${i}].chapter`, 120);
    str(s.name, `campaign.stages[${i}].name`, 120);
    if (typeof s.bossHero !== 'string' || !Object.hasOwn(HERO_MAP, s.bossHero))
      fail(`campaign.stages[${i}].bossHero`);
    str(s.bossName, `campaign.stages[${i}].bossName`, 120);
    num(s.bossStar, `campaign.stages[${i}].bossStar`, 1, 3, true);
    if (typeof s.isMajorBoss !== 'boolean') fail(`campaign.stages[${i}].isMajorBoss`);
    num(s.bossHpMult, `campaign.stages[${i}].bossHpMult`, 0.05, 100);
    num(s.bossAtkMult, `campaign.stages[${i}].bossAtkMult`, 0.05, 100);
    num(s.towerHpMult, `campaign.stages[${i}].towerHpMult`, 0.05, 100);
    if (!['story', 'normal', 'hard'].includes(s.difficulty)) fail(`campaign.stages[${i}].difficulty`);
    if (arenaDeckError(s.enemyDeck, arenaGameplay) !== null) fail(`campaign.stages[${i}].enemyDeck`);
    if (!Array.isArray(s.phases) || s.phases.length > 10) fail(`campaign.stages[${i}].phases`);
    for (let pi = 0; pi < s.phases.length; pi++)
      checkPhase(s.phases[pi], `campaign.stages[${i}].phases[${pi}]`);
    checkRewards(s.rewards, `campaign.stages[${i}].rewards`);
  }

  if (
    !Array.isArray(c.starThresholds) ||
    c.starThresholds.length !== 2 ||
    typeof c.starThresholds[0] !== 'number' ||
    typeof c.starThresholds[1] !== 'number' ||
    !Number.isFinite(c.starThresholds[0]) ||
    !Number.isFinite(c.starThresholds[1]) ||
    c.starThresholds[0] <= 0 ||
    c.starThresholds[0] >= c.starThresholds[1] ||
    c.starThresholds[1] > 1
  )
    fail('campaign.starThresholds');
  num(c.repeatRewardRatio, 'campaign.repeatRewardRatio', 0, 1);

  // nightmare
  const n = c.nightmare;
  obj(n, 'campaign.nightmare', [
    'bossHpMult',
    'bossAtkMult',
    'towerHpMult',
    'difficulty',
    'bossStar',
    'extraPhase',
    'rewardMult',
  ]);
  num(n.bossHpMult, 'campaign.nightmare.bossHpMult', 0.05, 100);
  num(n.bossAtkMult, 'campaign.nightmare.bossAtkMult', 0.05, 100);
  num(n.towerHpMult, 'campaign.nightmare.towerHpMult', 0.05, 100);
  if (!['story', 'normal', 'hard'].includes(n.difficulty)) fail('campaign.nightmare.difficulty');
  num(n.bossStar, 'campaign.nightmare.bossStar', 1, 3, true);
  checkPhase(n.extraPhase, 'campaign.nightmare.extraPhase');
  obj(n.rewardMult, 'campaign.nightmare.rewardMult', ['gold', 'gems', 'xp']);
  num(n.rewardMult.gold, 'campaign.nightmare.rewardMult.gold', 0, 100);
  num(n.rewardMult.gems, 'campaign.nightmare.rewardMult.gems', 0, 100);
  num(n.rewardMult.xp, 'campaign.nightmare.rewardMult.xp', 0, 100);

  // daily
  const d = c.daily;
  obj(d, 'campaign.daily', ['rewards', 'modifiers']);
  checkRewards(d.rewards, 'campaign.daily.rewards');
  if (!Array.isArray(d.modifiers) || d.modifiers.length !== DAILY_MODIFIER_IDS.length)
    fail('campaign.daily.modifiers');
  const seenMods = new Set<string>();
  for (let i = 0; i < d.modifiers.length; i++) {
    const mod = d.modifiers[i];
    obj(mod, `campaign.daily.modifiers[${i}]`, ['id', 'label', 'desc', 'value']);
    if (!DAILY_MODIFIER_IDS.includes(mod.id) || seenMods.has(mod.id))
      fail(`campaign.daily.modifiers[${i}].id`);
    seenMods.add(mod.id);
    str(mod.label, `campaign.daily.modifiers[${i}].label`, 100);
    str(mod.desc, `campaign.daily.modifiers[${i}].desc`, 300);
    num(mod.value, `campaign.daily.modifiers[${i}].value`, 0, 100);
  }

  // boss
  const b = c.boss;
  obj(b, 'campaign.boss', [
    'spawnX',
    'enrageAttackMult',
    'enrageSpeedMult',
    'summonCount',
    'shockwaveRadius',
    'shockwaveHpRatio',
    'defeatCoreDamageRatio',
    'twinHpRatio',
    'visualScale',
  ]);
  num(b.spawnX, 'campaign.boss.spawnX', 0, 14);
  num(b.enrageAttackMult, 'campaign.boss.enrageAttackMult', 0.05, 100);
  num(b.enrageSpeedMult, 'campaign.boss.enrageSpeedMult', 0.05, 100);
  num(b.summonCount, 'campaign.boss.summonCount', 1, 10, true);
  num(b.shockwaveRadius, 'campaign.boss.shockwaveRadius', 0.1, 28);
  if (typeof b.shockwaveHpRatio !== 'number' || !Number.isFinite(b.shockwaveHpRatio) || b.shockwaveHpRatio <= 0 || b.shockwaveHpRatio > 1)
    fail('campaign.boss.shockwaveHpRatio');
  num(b.defeatCoreDamageRatio, 'campaign.boss.defeatCoreDamageRatio', 0, 1);
  if (typeof b.twinHpRatio !== 'number' || !Number.isFinite(b.twinHpRatio) || b.twinHpRatio <= 0 || b.twinHpRatio > 1)
    fail('campaign.boss.twinHpRatio');
  num(b.visualScale, 'campaign.boss.visualScale', 0.5, 5);
}
