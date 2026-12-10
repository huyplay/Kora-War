import type { ContentConfig } from '../data/content';
import { gameplayOf, type ArenaPacingPhase } from '../data/gameplay';
import { metaOf } from '../data/meta';
import type { RuleModuleStatus } from '../data/rule-modules';
import type { SpellId } from '../data/spells';
import { ORIGINS, ROLES } from '../data/traits';
import { deckCardsEditor } from './deck-editor';
import { esc, input, rangeInput, resetButton } from './html';
import type { PacingPresetId } from './studio-tools';

const labels: Record<string, string> = {
  startingMana: 'Mana đầu trận',
  size: 'Số thẻ trong deck',
  handSize: 'Số ô trên tay',
  minHeroes: 'Tướng tối thiểu đầu trận',
  minSpells: 'Phép tối thiểu đầu trận',
  maxCopies: 'Bản sao tối đa mỗi thẻ',
  mulligan: 'Số thẻ được đổi',
  minX: 'Biên trái',
  maxX: 'Biên phải',
  spawnMin: 'Đầu vùng triển khai',
  spawnMax: 'Cuối vùng triển khai',
  spawnX: 'Vị trí gọi quân AI',
  quickSpawnX: 'Vị trí gọi quân nhanh',
  towerX: 'Vị trí trụ',
  coreX: 'Vị trí lõi',
  halfWidth: 'Nửa chiều rộng lane',
  initialAttackDelay: 'Chờ đánh khi xuất trận (s)',
  initialSkillDelay: 'Chờ kỹ năng khi xuất trận (s)',
  nearEnemyBonus: 'Tầm tìm địch bổ sung (m)',
  allyRadius: 'Tầm tìm đồng minh (m)',
  structureReach: 'Tầm đánh công trình bổ sung',
  levelGrowth: 'Tăng trưởng chỉ số/cấp',
  cap: 'Năng lượng tối đa',
  passive: 'Năng lượng/giây',
  damageGain: 'Năng lượng/sát thương HP',
  killGain: 'Năng lượng/hạ gục',
  structureGain: 'Năng lượng/đánh trụ',
  damage: 'Sát thương',
  heal: 'Hồi máu',
  stun: 'Thời gian choáng (s)',
  firstDecision: 'AI quyết định đầu (s)',
  storyInterval: 'Nhịp Khám phá (s)',
  normalInterval: 'Nhịp Tiêu chuẩn (s)',
  hardInterval: 'Nhịp Thử thách (s)',
  jitter: 'Dao động nhịp AI (s)',
  threatDistance: 'Chuẩn hóa khoảng cách đe dọa',
  threatWeight: 'Trọng số đe dọa',
  friendlyWeight: 'Trọng số đồng minh',
  destroyedTowerBonus: 'Ưu tiên trụ đã phá',
  laneRandom: 'Dao động chọn lane',
  cardRandom: 'Dao động chọn thẻ',
  meleeRange: 'Ngưỡng tầm cận chiến',
  formationHp: 'HP chọn quân tuyến trước',
  formationBonus: 'Ưu tiên đội hình',
  healMissingHp: 'HP thiếu để AI hồi máu',
  pulseEnemies: 'Số địch để AI cộng hưởng',
  spellClusterRadius: 'Bán kính nhóm địch',
  spellClusterSize: 'Số địch trong nhóm',
  openingSeconds: 'Thời gian chốt bài PvP (s)',
  reconnectSeconds: 'Thời gian kết nối lại (s)',
  maximumSeconds: 'Giới hạn trận (s)',
  initialGold: 'Vàng người chơi mới',
  maxLevel: 'Cấp sưu tập tối đa',
  copiesPerLevel: 'Mảnh nâng cấp × cấp',
  chestDraws: 'Số thẻ mỗi rương',
  coreHp: 'Máu lõi',
  towerHp: 'Máu trụ',
  towerDamage: 'Sát thương trụ',
  towerRange: 'Tầm trụ',
  towerCooldown: 'Nhịp trụ (s)',
  maxMana: 'Mana tối đa',
  manaPerSecond: 'Mana/giây',
  cardCooldown: 'Hồi thẻ tướng (s)',
  maxUnits: 'Quân tối đa',
  overtimeAt: 'Quá tải sau (s)',
  overtimeBaseDamage: 'Sát thương quá tải/giây',
  overtimeAcceleration: 'Gia tốc quá tải',
  eventLimit: 'Sự kiện giữ lại',
};

const PACING_PRESET_META: { id: PacingPresetId; label: string; desc: string }[] = [
  {
    id: 'castle_crush',
    label: '🏰 Castle Crush (0.7 → 1.05 → 2.1)',
    desc: '0s Khai cuộc · 60s Giao tranh · 120s Mana ×2',
  },
  {
    id: 'classic',
    label: '⚖️ Cổ Điển (0.85 → 1.0 → 1.5)',
    desc: 'Nhịp chiến thuật ổn định, tăng tốc cuối trận',
  },
  {
    id: 'blitz',
    label: '⚡ Blitz Tốc Chiến (1.2 → 1.8 → 2.8)',
    desc: 'Dồn mana nhanh, hồi thẻ cực ngắn từ đầu trận',
  },
];

export const selectField = (path: string, label: string, value: string, options: Record<string, string>) =>
  `<label>${esc(label)}<select data-path="${esc(path)}">${Object.entries(options)
    .map(([v, l]) => `<option value="${esc(v)}" ${v === value ? 'selected' : ''}>${esc(l)}</option>`)
    .join('')}</select></label>`;

const check = (path: string, label: string, value: boolean) =>
  `<label class="checkbox"><input type="checkbox" data-bool="${path}" ${value ? 'checked' : ''}>${label}</label>`;

const spellKinds = {
  damage: 'Sát thương',
  heal: 'Hồi máu',
  shield: 'Lá chắn',
  slow: 'Làm chậm',
  stun: 'Choáng',
  freeze: 'Đóng băng',
  push: 'Đẩy lùi',
  weaken: 'Suy yếu',
  haste: 'Gia tốc',
};

const buffKinds = {
  shield: 'Khiên xuất trận (+)',
  health: 'Máu (×)',
  attack: 'Sát thương (×)',
  attackSpeed: 'Tốc đánh (×)',
  skillCooldown: 'Hồi kỹ năng (×)',
  mana: 'Hồi mana (×)',
  regeneration: 'Hồi HP/giây (+)',
  slowOnHit: 'Hệ số đi khi trúng đòn',
};

const targetLabels: Record<string, string> = {
  enemy: 'Kẻ địch',
  ally: 'Đồng minh',
  all: 'Cả hai phe',
};

/** Computes cumulative mana generated from 0s up to `atSec` (including `startingMana`). */
export function computeCumulativeMana(
  startingMana: number,
  phases: ArenaPacingPhase[],
  atSec: number,
): number {
  if (atSec <= 0 || !phases.length) return startingMana;
  const sorted = [...phases].sort((a, b) => a.fromSec - b.fromSec);
  let total = startingMana;
  let cursor = 0;
  let activeRate = sorted[0].manaPerSecond;
  for (let i = 0; i < sorted.length && cursor < atSec; i++) {
    const p = sorted[i];
    if (p.fromSec > cursor) {
      const segEnd = Math.min(atSec, p.fromSec);
      total += (segEnd - cursor) * activeRate;
      cursor = segEnd;
    }
    if (p.fromSec <= atSec) {
      activeRate = p.manaPerSecond;
    }
  }
  if (cursor < atSec) {
    total += (atSec - cursor) * activeRate;
  }
  return total;
}

function rateAtSec(phases: ArenaPacingPhase[], sec: number): number {
  if (!phases.length) return 0;
  const sorted = [...phases].sort((a, b) => a.fromSec - b.fromSec);
  let rate = sorted[0].manaPerSecond;
  for (const p of sorted) {
    if (sec >= p.fromSec) rate = p.manaPerSecond;
  }
  return rate;
}

/** Renders the interactive Pacing Mana-over-Time SVG chart + cumulative mana readout at 0s/60s/120s/180s. */
export function renderPacingChartHtml(c: ContentConfig): string {
  const g = gameplayOf(c);
  const rawPhases = g.arena?.pacing?.phases;
  const phases: ArenaPacingPhase[] =
    rawPhases && rawPhases.length
      ? [...rawPhases].sort((a, b) => a.fromSec - b.fromSec)
      : [
          {
            fromSec: 0,
            manaPerSecond: c.rules.manaPerSecond,
            cardCooldown: c.rules.cardCooldown,
            id: 'default',
            label: 'MẶC ĐỊNH',
          },
        ];

  const horizon = Math.max(180, (phases.at(-1)?.fromSec ?? 120) + 60);
  const maxRate = Math.max(3.0, ...phases.map((p) => p.manaPerSecond * 1.15));
  const xL = 46;
  const xR = 542;
  const yT = 18;
  const yB = 134;
  const plotW = xR - xL;
  const plotH = yB - yT;
  const toX = (sec: number) => Number((xL + (Math.max(0, Math.min(horizon, sec)) / horizon) * plotW).toFixed(1));
  const toY = (rate: number) => Number((yB - (Math.max(0, Math.min(maxRate, rate)) / maxRate) * plotH).toFixed(1));

  const stepPts: [number, number][] = [];
  let curRate = phases[0].manaPerSecond;
  stepPts.push([toX(0), toY(curRate)]);
  for (const p of phases) {
    if (p.fromSec > 0 && p.fromSec <= horizon) {
      const px = toX(p.fromSec);
      stepPts.push([px, toY(curRate)]);
      curRate = p.manaPerSecond;
      stepPts.push([px, toY(curRate)]);
    } else if (p.fromSec <= 0) {
      curRate = p.manaPerSecond;
      stepPts[0] = [toX(0), toY(curRate)];
    }
  }
  stepPts.push([toX(horizon), toY(curRate)]);

  const linePath = stepPts.map(([x, y], idx) => `${idx === 0 ? 'M' : 'L'}${x},${y}`).join(' ');
  const areaPath = `${linePath} L${toX(horizon)},${yB} L${toX(0)},${yB} Z`;
  const ticks = [0, 60, 120, 180];

  return `<div class="pacing-chart-card">
    <svg class="pacing-svg-chart" id="arena-pacing-svg" viewBox="0 0 560 165" role="img" aria-label="Biểu đồ nhịp độ Mana theo thời gian 0s đến 180s">
      <line x1="${xL}" y1="${yB}" x2="${xR}" y2="${yB}" stroke="#334155" stroke-width="1" />
      <line x1="${xL}" y1="${yT}" x2="${xL}" y2="${yB}" stroke="#334155" stroke-width="1" />
      ${[1, 2, 3]
        .filter((r) => r <= maxRate)
        .map(
          (r) =>
            `<line x1="${xL}" y1="${toY(r)}" x2="${xR}" y2="${toY(r)}" stroke="#1e293b" stroke-dasharray="3 3" /><text x="${xL - 6}" y="${toY(r) + 3}" text-anchor="end" fill="#94a3b8" font-size="9">${r}/s</text>`,
        )
        .join('')}
      ${ticks
        .map(
          (t) =>
            `<line x1="${toX(t)}" y1="${yT}" x2="${toX(t)}" y2="${yB}" stroke="#1e293b" stroke-dasharray="4 3" /><text x="${toX(t)}" y="${yB + 16}" text-anchor="middle" fill="#cbd5e1" font-size="10">${t}s</text>`,
        )
        .join('')}
      <path d="${areaPath}" fill="#38bdf826" />
      <path d="${linePath}" fill="none" stroke="#38bdf8" stroke-width="2.5" />
      ${phases
        .filter((p) => p.fromSec <= horizon)
        .map((p) => {
          const px = toX(p.fromSec);
          const py = toY(p.manaPerSecond);
          return `<circle cx="${px}" cy="${py}" r="4" fill="#facc15" /><text x="${Math.min(xR - 55, px + 6)}" y="${Math.max(yT + 10, py - 6)}" fill="#fde047" font-size="9.5" font-weight="600">${esc(p.label)} (${p.manaPerSecond}/s)</text>`;
        })
        .join('')}
    </svg>
    <div class="pacing-readout-strip">
      ${ticks
        .map((t) => {
          const cum = computeCumulativeMana(g.startingMana, phases, t);
          const rate = rateAtSec(phases, t);
          return `<div class="pacing-readout-pill" data-pacing-at="${t}"><b>${t}s</b><span>${Number(rate.toFixed(2))} mana/s</span><small>Tổng ${cum.toFixed(1)} mana</small></div>`;
        })
        .join('')}
    </div>
  </div>`;
}

/** Renders the Live Spell Output Calculator badge for an Arena spell override card. */
export function renderArenaSpellCalcHtml(c: ContentConfig, id: SpellId): string {
  const g = gameplayOf(c);
  const base = g.spells[id];
  const ov = g.arena?.spells?.[id];
  const duration =
    typeof ov?.duration === 'number' && Number.isFinite(ov.duration) ? ov.duration : base.duration;
  const mult = duration > 0 ? duration : 1;
  const effs = ov?.effects ?? base.effects;
  const structMult = g.arena?.spellStructureMultiplier ?? 0.35;
  const fmt = (n: number) => Number(n.toFixed(1));

  const targets: [string, number][] = [
    ['1★ (1000 HP)', 1000],
    ['2★ (1800 HP)', 1800],
    ['3★ (3240 HP)', 3240],
  ];

  const totalDamage = effs
    .filter((e) => e.kind === 'damage')
    .reduce((sum, e) => sum + e.amount * mult, 0);
  const hasHeal = effs.some((e) => e.kind === 'heal');
  const hasShield = effs.some((e) => e.kind === 'shield');

  const calcHeal = (maxHp: number) =>
    effs
      .filter((e) => e.kind === 'heal')
      .reduce((sum, e) => sum + (e.amount + (e.percentMaxHp ?? 0) * maxHp) * mult, 0);

  const calcShield = (maxHp: number) =>
    effs
      .filter((e) => e.kind === 'shield')
      .reduce((sum, e) => {
        const raw = (e.amount + (e.percentMaxHp ?? 0) * maxHp) * mult;
        const cap = Math.min(
          e.cap ?? Infinity,
          e.capPercentMaxHp !== undefined ? e.capPercentMaxHp * maxHp : Infinity,
        );
        return sum + Math.min(cap, raw);
      }, 0);

  const chips: string[] = [];
  if (totalDamage > 0) {
    for (const [lbl, hp] of targets) {
      const pct = Math.round((totalDamage / hp) * 100);
      chips.push(`<span><b>${lbl}:</b> ⚔ ${fmt(totalDamage)} ST (${pct}%)</span>`);
    }
    chips.push(
      `<span class="struct-chip"><b>Trụ/Lõi (×${fmt(structMult)}):</b> 🏰 ${fmt(totalDamage * structMult)} ST</span>`,
    );
  } else if (hasHeal) {
    for (const [lbl, hp] of targets) {
      chips.push(`<span><b>${lbl}:</b> ✚ +${fmt(calcHeal(hp))} HP</span>`);
    }
    chips.push(`<span class="struct-chip"><b>Trụ/Lõi (×${fmt(structMult)}):</b> 0 ST</span>`);
  } else if (hasShield) {
    for (const [lbl, hp] of targets) {
      chips.push(`<span><b>${lbl}:</b> ⬡ +${fmt(calcShield(hp))} Khiên</span>`);
    }
    chips.push(`<span class="struct-chip"><b>Trụ/Lõi (×${fmt(structMult)}):</b> 0 ST</span>`);
  } else {
    const utilSummary =
      effs
        .map((e) => `${spellKinds[e.kind] ?? e.kind} ×${fmt(e.amount)}${e.duration ? ` (${e.duration}s)` : ''}`)
        .join(', ') || 'Không gây sát thương';
    for (const [lbl] of targets) {
      chips.push(`<span><b>${lbl}:</b> ${esc(utilSummary)}</span>`);
    }
    chips.push(`<span class="struct-chip"><b>Trụ/Lõi (×${fmt(structMult)}):</b> 0 ST</span>`);
  }

  return `<div class="spell-calc-badge" data-spell-calc="${esc(id)}"><strong class="calc-title">🧮 Máy tính đầu ra Arena:</strong>${chips.join('')}</div>`;
}

/** Renders clickable Team 0 (Xanh) / Team 1 (Đỏ) turn order toggle chips for Snake Draft. */
export function renderDraftOrderChipsHtml(order: number[]): string {
  return order
    .map(
      (side, idx) =>
        `<button type="button" class="draft-turn-chip ${side === 0 ? 'team-blue' : 'team-red'}" data-draft-turn-toggle="${idx}" title="Nhấn để đổi phe lượt ${idx + 1} (0 ↔ 1)"><span>#${idx + 1}</span><b>${side === 0 ? 'Team 0 (Xanh)' : 'Team 1 (Đỏ)'}</b></button>`,
    )
    .join('');
}

export function ruleModulesManifest(modules: RuleModuleStatus[] = []): string {
  return modules.length
    ? `<details class="panel config-card" id="config-modules"><summary>${modules.length} module rule · phiên bản và trạng thái</summary><p class="muted">Mỗi module có schema và phiên bản dữ liệu riêng trong database. Chỉ module thay đổi mới tăng phiên bản. Phát hành khóa toàn bộ bộ luật thành một revision để giữ tính nhất quán.</p><div class="module-table-scroll"><table><thead><tr><th>Module</th><th>Schema</th><th>Nháp</th><th>Live</th><th>Trạng thái</th></tr></thead><tbody>${modules.map((m) => `<tr><td><code>${esc(m.id)}</code><small>${esc(m.name)}</small></td><td>${m.schemaVersion}</td><td>${m.draftVersion}</td><td>${m.publishedVersion}</td><td>${m.changed ? 'Có thay đổi' : 'Đồng bộ'}</td></tr>`).join('')}</tbody></table></div></details>`
    : '';
}

export function gameplayEditor(c: ContentConfig, modules: RuleModuleStatus[] = []) {
  const g = gameplayOf(c);
  const mTraits = metaOf(c).traits;
  const traitDisplayName = (id: string) =>
    (mTraits.origins as Record<string, { name?: string }>)[id]?.name ||
    (mTraits.roles as Record<string, { name?: string }>)[id]?.name ||
    ({ ...ORIGINS, ...ROLES } as Record<string, { name: string }>)[id]?.name ||
    id;

  const manifest = ruleModulesManifest(modules);
  const numeric = (prefix: string, obj: object) =>
    `<div class="form-grid rules-grid">${Object.entries(obj)
      .filter(([, v]) => typeof v === 'number')
      .map(([k, v]) => input(`${prefix}.${k}`, labels[k] ?? k, v))
      .join('')}</div>`;
  const effects = (
    prefix: string,
    items: {
      kind: string;
      amount: number;
      duration?: number;
      cap?: number;
      percentMaxHp?: number;
      capPercentMaxHp?: number;
      stacking?: string;
    }[],
    spell: boolean,
  ) =>
    `${items
      .map((e, i) => {
        const p = `${prefix}.${i}`;
        return `<div class="effect-editor"><div class="form-grid rules-grid">${selectField(`${p}.kind`, 'Hiệu ứng', e.kind, spell ? spellKinds : buffKinds)}${input(`${p}.amount`, 'Giá trị / hệ số', e.amount)}${input(`${p}.duration`, 'Thời lượng (s)', e.duration ?? '')}${spell ? input(`${p}.cap`, 'Giới hạn khiên', e.cap ?? '') + input(`${p}.percentMaxHp`, '% máu tối đa (0–1, VD 0.3 = 30%)', e.percentMaxHp ?? '') + input(`${p}.capPercentMaxHp`, 'Giới hạn % máu tối đa (0–1)', e.capPercentMaxHp ?? '') + selectField(`${p}.stacking`, 'Tái áp dụng', e.stacking ?? 'refresh', { refresh: 'Cập nhật thời hạn', 'ignore-active': 'Bỏ qua khi còn hiệu lực' }) : ''}</div><button type="button" data-config-remove="${prefix}" data-index="${i}">Bỏ hiệu ứng ${i + 1}</button></div>`;
      })
      .join(
        '',
      )}<button type="button" data-config-add="${prefix}" data-effect-type="${spell ? 'spell' : 'buff'}">+ Hiệu ứng</button>`;
  return `<article class="panel gameplay-intro"><div class="section-title"><div><span class="eyebrow">DATABASE · CONTENT REVISION</span><h2>Cấu hình gameplay</h2></div>${resetButton('gameplay')}</div><p>Luật hiện hành lấy từ bản phát hành trong database. Lưu nháp để chuẩn bị; phát hành áp dụng cho trận mới. Trận đang chạy và replay giữ cấu hình đã chụp đầu trận.</p><p class="muted">Ba lane, tick 20 Hz và giới hạn GPU 100 quân là ranh giới engine. Mana đầu trận dùng trường ở đây; startingMana trong rules cũ chỉ phục vụ replay legacy.</p><nav class="gameplay-nav"><a href="#config-deck">Deck</a><a href="#config-spells">Phép</a><a href="#config-synergies">Hệ/tộc</a><a href="#config-arena">Arena v2</a><a href="#config-ai">AI</a><a href="#config-match">PvP</a></nav></article>
  ${manifest}<article class="panel" id="config-deck"><h3>Deck, tay bài & đổi bài</h3>${numeric('gameplay.deck', g.deck)}${check('gameplay.deck.shuffle', 'Xáo trước trận theo seed', g.deck.shuffle)}${check('gameplay.deck.recycle', 'Xáo các thẻ đã dùng khi hết chồng rút', g.deck.recycle)}<div class="columns">${(['defaultCards', 'aiCards'] as const).map((k) => deckCardsEditor(`gameplay.deck.${k}`, k === 'defaultCards' ? 'Deck mặc định người chơi' : 'Deck AI', g.deck[k], c, false)).join('')}</div></article>
  <article class="panel"><h3>Mana, trụ, lõi & quá tải</h3>${input('gameplay.startingMana', labels.startingMana, g.startingMana)}${numeric('rules', Object.fromEntries(Object.entries(c.rules).filter(([k]) => !['tickRate', 'startingMana'].includes(k))))}</article>
  <article class="panel" id="config-spells"><h3>Phép thuật · mục tiêu và chuỗi hiệu ứng</h3><p class="muted">Vùng có thời lượng &gt; 0: damage/heal/shield/push tính theo giây. Slow/weaken là hệ số 0–1; haste là hệ số tốc độ. Khiên không đặt cap sẽ không có giới hạn.</p>${Object.entries(
    g.spells,
  )
    .map(
      ([id, s]) =>
        `<details class="config-card"><summary>${esc(s.name)} · ${s.cost} mana · ${s.cooldown}s</summary><div class="form-grid rules-grid">${input(`gameplay.spells.${id}.name`, 'Tên', s.name, 'text')}${input(`gameplay.spells.${id}.description`, 'Mô tả', s.description, 'text')}${input(`gameplay.spells.${id}.icon`, 'Biểu tượng', s.icon, 'text')}${input(`gameplay.spells.${id}.color`, 'Màu', s.color, 'color')}${['cost', 'cooldown', 'radius', 'warning', 'duration'].map((k) => input(`gameplay.spells.${id}.${k}`, { cost: 'Mana', cooldown: 'Hồi chiêu (s)', radius: 'Bán kính (m)', warning: 'Cảnh báo (s)', duration: 'Thời lượng vùng (s)' }[k]!, s[k as keyof typeof s])).join('')}${selectField(`gameplay.spells.${id}.target`, 'Phe tác động', s.target, { enemy: 'Kẻ địch', ally: 'Đồng minh', all: 'Cả hai phe' })}</div>${check(`gameplay.spells.${id}.enabled`, 'Cho phép đưa vào deck', s.enabled)}${effects(`gameplay.spells.${id}.effects`, s.effects, true)}</details>`,
    )
    .join('')}</article>
  <article class="panel" id="config-synergies"><h3>Hệ/tộc · ngưỡng và hiệu ứng</h3>${Object.entries(
    g.synergies,
  )
    .map(
      ([id, s]) =>
        `<details class="config-card"><summary>${esc(traitDisplayName(id))} · ${s.required} tướng</summary><div class="form-grid">${input(`gameplay.synergies.${id}.required`, 'Tướng khác nhau cần có', s.required)}${selectField(`gameplay.synergies.${id}.scope`, 'Áp dụng cho', s.scope, { team: 'Toàn đội', members: 'Chỉ tướng thuộc hệ/tộc này' })}</div>${effects(`gameplay.synergies.${id}.effects`, s.effects, false)}</details>`,
    )
    .join('')}</article>
  <article class="panel"><h3>Cộng hưởng lõi</h3>${check('gameplay.resonance.enabled', 'Bật cộng hưởng lõi', g.resonance.enabled)}${numeric('gameplay.resonance', g.resonance)}</article>
  <article class="panel" id="config-ai"><h3>AI · nhịp quyết định và chiến thuật</h3>${numeric('gameplay.ai', g.ai)}${check('gameplay.ai.cycleEmptySpells', 'Dùng phép vùng trống khi tay toàn phép', g.ai.cycleEmptySpells)}</article>
  <article class="panel" id="config-match"><h3>Trận đấu & PvP</h3>${numeric('gameplay.match', g.match)}${selectField('gameplay.match.tieBreak', 'Khi lõi/sát thương bằng nhau', g.match.tieBreak, { 'damage-seeded': 'Sát thương, sau đó PRNG theo seed', 'damage-player0': 'Sát thương, sau đó phe 0' })}</article>
  <article class="panel"><h3>Vùng triển khai & combat</h3>${numeric('gameplay.board', g.board)}${numeric('gameplay.combat', g.combat)}</article>
  <article class="panel"><h3>Bộ sưu tập & rương</h3>${numeric('gameplay.collection', g.collection)}<p class="muted">Trận cycle/PvP vẫn chuẩn hóa cấp tướng. Giá vàng/phần thưởng ở Vật phẩm & tiền.</p></article>${
    g.arena
      ? `<article class="panel" id="config-arena"><h3>Arena v2 · Nâng sao, liên kết 2/4/6, nhịp độ & Ban/Pick</h3><div class="form-grid rules-grid">${input('gameplay.arena.heroCopies', 'Bản sao tối đa/tướng', g.arena.heroCopies)}${input('gameplay.arena.spellCopies', 'Bản sao tối đa/phép', g.arena.spellCopies)}${input('gameplay.arena.ai.mergeBonus', 'Điểm AI ưu tiên gộp sao', g.arena.ai.mergeBonus)}${input('gameplay.arena.spellStructureMultiplier', 'Hệ số sát thương phép lên trụ/lõi', g.arena.spellStructureMultiplier ?? '')}</div><p class="muted">Chế độ hệ/tộc Arena: <code>${esc(g.arena.synergyMode)}</code> (cố định theo tướng trên sân).</p><h4>Nâng sao</h4>${check('gameplay.arena.stars.enabled', 'Bật nâng sao khi đủ 3 bản trên sân', g.arena.stars.enabled)}<div class="form-grid rules-grid">${input('gameplay.arena.stars.mergeCount', 'Số bản cần gộp', g.arena.stars.mergeCount)}${input('gameplay.arena.stars.maxStar', 'Sao tối đa', g.arena.stars.maxStar)}${[0, 1, 2].map((i) => input(`gameplay.arena.stars.health.${i}`, `Hệ số HP ${i + 1}★`, g.arena!.stars.health[i])).join('')}${[0, 1, 2].map((i) => input(`gameplay.arena.stars.attack.${i}`, `Hệ số ATK ${i + 1}★`, g.arena!.stars.attack[i])).join('')}${[0, 1, 2].map((i) => input(`gameplay.arena.stars.ability.${i}`, `Hệ số kỹ năng ${i + 1}★`, g.arena!.stars.ability[i])).join('')}</div><h4>Nhịp độ trận Arena (Pacing)</h4><div class="preset-bar pacing-preset-bar">${PACING_PRESET_META.map((pr) => `<button type="button" class="preset-btn" data-pacing-preset="${pr.id}"><span>${esc(pr.label)}</span><small class="muted">${esc(pr.desc)}</small></button>`).join('')}</div><div id="arena-pacing-chart-wrap">${renderPacingChartHtml(c)}</div>${
          g.arena.pacing?.phases
            ? `${g.arena.pacing.phases
                .map(
                  (phase, pi) =>
                    `<div class="effect-editor"><div class="section-title"><strong>Giai đoạn ${pi + 1} · ${esc(phase.label)}</strong><button type="button" data-arena-phase-remove="${pi}" ${g.arena!.pacing!.phases.length <= 1 ? 'disabled' : ''}>Xoá giai đoạn</button></div><div class="form-grid rules-grid">${input(`gameplay.arena.pacing.phases.${pi}.id`, 'ID giai đoạn', phase.id, 'text')}${input(`gameplay.arena.pacing.phases.${pi}.label`, 'Nhãn hiển thị', phase.label, 'text')}${input(`gameplay.arena.pacing.phases.${pi}.fromSec`, 'Bắt đầu từ (s)', phase.fromSec)}${input(`gameplay.arena.pacing.phases.${pi}.manaPerSecond`, 'Mana/giây', phase.manaPerSecond)}${input(`gameplay.arena.pacing.phases.${pi}.cardCooldown`, 'Hồi thẻ tướng (s)', phase.cardCooldown)}</div></div>`,
                )
                .join(
                  '',
                )}<button type="button" data-arena-phase-add ${g.arena.pacing.phases.length >= 10 ? 'disabled' : ''}>+ Thêm giai đoạn nhịp độ</button>`
            : '<p class="muted">Chưa bật nhịp độ riêng cho Arena.</p><button type="button" data-arena-init-pacing>+ Khởi tạo nhịp độ Arena</button>'
        }<h4>Phép thuật Arena (Overrides)</h4><p class="muted">Để trống ô để kế thừa từ phép gốc. Có thể ghi đè chi phí, bán kính, hồi chiêu, sát thương/hồi máu/% máu tối đa.</p>${Object.entries(
          g.spells,
        )
          .map(([id, base]) => {
            const spellId = id as SpellId;
            const ov = g.arena!.spells?.[spellId];
            const swatchColor = /^#[a-f\d]{6}$/i.test(ov?.color ?? '') ? ov!.color! : base.color;
            return `<details class="config-card"><summary>${esc(base.name)} (${esc(id)}) · ${ov?.effects ? `${ov.effects.length} hiệu ứng riêng` : 'kế thừa hiệu ứng'} · ${ov?.cost ?? base.cost} mana</summary>${renderArenaSpellCalcHtml(c, spellId)}<div class="form-grid rules-grid">${input(`gameplay.arena.spells.${id}.name`, 'Tên', ov?.name ?? '', 'text', `placeholder="${esc(base.name)}"`)}${input(`gameplay.arena.spells.${id}.description`, 'Mô tả', ov?.description ?? '', 'text', `placeholder="${esc(base.description)}"`)}${input(`gameplay.arena.spells.${id}.icon`, 'Biểu tượng', ov?.icon ?? '', 'text', `placeholder="${esc(base.icon)}"`)}<label>Màu (#hex)<div class="opt-color-field"><input data-path="gameplay.arena.spells.${id}.color" type="text" value="${esc(ov?.color ?? '')}" placeholder="${esc(base.color)}"><input type="color" class="opt-color-input" data-color-picker-for="gameplay.arena.spells.${id}.color" value="${esc(swatchColor)}" aria-label="Chọn màu ${esc(base.name)}"><button type="button" class="color-pick-btn" data-color-pick-btn="gameplay.arena.spells.${id}.color" title="Chọn màu">🎨</button></div></label>${(['cost', 'cooldown', 'radius', 'warning', 'duration'] as const).map((k) => input(`gameplay.arena.spells.${id}.${k}`, { cost: 'Mana', cooldown: 'Hồi chiêu (s)', radius: 'Bán kính (m)', warning: 'Cảnh báo (s)', duration: 'Thời lượng vùng (s)' }[k], ov?.[k] ?? '', 'number', `placeholder="${esc(base[k])}"`)).join('')}<label>Phe tác động<select data-path="gameplay.arena.spells.${id}.target"><option value="" ${ov?.target === undefined ? 'selected' : ''}>Kế thừa (${esc(targetLabels[base.target])})</option>${Object.entries(
              targetLabels,
            )
              .map(([v, l]) => `<option value="${v}" ${ov?.target === v ? 'selected' : ''}>${esc(l)}</option>`)
              .join('')}</select></label><label>Trạng thái mở khoá<select data-opt-bool="gameplay.arena.spells.${id}.enabled"><option value="" ${ov?.enabled === undefined ? 'selected' : ''}>Kế thừa (${base.enabled ? 'Bật' : 'Tắt'})</option><option value="true" ${ov?.enabled === true ? 'selected' : ''}>Bật trong Arena</option><option value="false" ${ov?.enabled === false ? 'selected' : ''}>Tắt trong Arena</option></select></label></div>${
              ov?.effects
                ? `${effects(`gameplay.arena.spells.${id}.effects`, ov.effects, true)} <button type="button" data-arena-spell-reset-effects="${id}">Khôi phục hiệu ứng phép gốc</button>`
                : `<p class="muted">Đang kế thừa hiệu ứng từ phép gốc.</p><button type="button" data-arena-spell-init-effects="${id}">+ Tùy chỉnh hiệu ứng cho Arena</button>`
            }</details>`;
          })
          .join('')}<h4>Ban/Pick Draft</h4><div class="form-grid rules-grid">${input('gameplay.arena.draft.bans', 'Số lượt cấm/phe', g.arena.draft.bans)}${input('gameplay.arena.draft.picks', 'Số tướng chọn/phe', g.arena.draft.picks)}${input('gameplay.arena.draft.copiesPerPick', 'Bản sao mỗi tướng pick', g.arena.draft.copiesPerPick)}${input('gameplay.arena.draft.banSeconds', 'Thời gian cấm (s)', g.arena.draft.banSeconds)}${input('gameplay.arena.draft.pickSeconds', 'Thời gian chọn (s)', g.arena.draft.pickSeconds)}${rangeInput('gameplay.arena.draft.aiThinkSeconds', 'Thời gian AI suy nghĩ', g.arena.draft.aiThinkSeconds ?? 0.6, 0.05, 5, 0.05, 's')}</div><div class="draft-order-chips" id="draft-order-chips">${renderDraftOrderChipsHtml(g.arena.draft.order)}</div><label>Thứ tự lượt chọn (0 hoặc 1)<input type="text" data-num-list="gameplay.arena.draft.order" value="${esc(g.arena.draft.order.join(', '))}"></label><h4>Mốc tộc/hệ 2 / 4 / 6</h4>${Object.entries(
          g.arena.tiers,
        )
          .map(
            ([id, list]) =>
              `<details class="config-card"><summary>${esc(traitDisplayName(id))} · ${list.map((t) => t.required).join('/')}</summary>${list.map((t, ti) => `<div class="config-card"><strong>Mốc ${ti + 1}</strong>${input(`gameplay.arena.tiers.${id}.${ti}.required`, 'Số tướng trên sân', t.required)}${effects(`gameplay.arena.tiers.${id}.${ti}.effects`, t.effects, false)}</div>`).join('')}</details>`,
          )
          .join('')}</article>`
      : ''
  }`;
}
