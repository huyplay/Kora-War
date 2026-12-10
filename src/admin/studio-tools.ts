import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../data/content';
import { defaultArena, defaultGameplay, type ArenaPacingPhase } from '../data/gameplay';
import { defaultAudio } from '../data/media';
import {
  ENVIRONMENT_PRESETS,
  JUICE_PRESETS,
  presentationOf,
  type EnvironmentPresetId,
  type JuicePresetId,
} from '../data/presentation';
import { metaOf } from '../data/meta';
import { esc } from './html';

export type PacingPresetId = 'castle_crush' | 'classic' | 'blitz';

export const PACING_PRESETS: Record<PacingPresetId, ArenaPacingPhase[]> = {
  castle_crush: [
    { fromSec: 0, manaPerSecond: 0.7, cardCooldown: 2.6, id: 'opening', label: 'KHAI CUỘC' },
    { fromSec: 60, manaPerSecond: 1.05, cardCooldown: 2.0, id: 'clash', label: 'GIAO TRANH' },
    { fromSec: 120, manaPerSecond: 2.1, cardCooldown: 1.4, id: 'double', label: 'MANA X2' },
  ],
  classic: [
    { fromSec: 0, manaPerSecond: 0.85, cardCooldown: 2.4, id: 'opening', label: 'CỔ ĐIỂN' },
    { fromSec: 60, manaPerSecond: 1.0, cardCooldown: 2.1, id: 'midgame', label: 'GIỮA TRẬN' },
    { fromSec: 120, manaPerSecond: 1.5, cardCooldown: 1.7, id: 'endgame', label: 'TĂNG TỐC' },
  ],
  blitz: [
    { fromSec: 0, manaPerSecond: 1.2, cardCooldown: 1.8, id: 'blitz_open', label: 'TỐC CHIẾN' },
    { fromSec: 60, manaPerSecond: 1.8, cardCooldown: 1.3, id: 'blitz_clash', label: 'BÙNG NỔ' },
    { fromSec: 120, manaPerSecond: 2.8, cardCooldown: 0.9, id: 'blitz_hyper', label: 'SIÊU TỐC' },
  ],
};

export interface DiffEntry {
  path: string;
  before: string;
  after: string;
}

const CONTENT_KEYS: readonly (keyof ContentConfig)[] = [
  'schema',
  'heroes',
  'abilities',
  'rules',
  'gameplay',
  'communication',
  'presentation',
  'meta',
  'models',
  'audio',
  'map',
  'vfx',
  'economy',
  'items',
];

function formatValue(value: unknown): string {
  if (value === undefined) return '(trống)';
  if (value === null) return 'null';
  if (typeof value === 'string') return value.length > 72 ? `${value.slice(0, 69)}…` : value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  if (Array.isArray(value)) return `[${value.length} mục]`;
  return '{…}';
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return Boolean(value) && typeof value === 'object' && !Array.isArray(value);
}

/** Computes structural differences between two config snapshots. */
export function computeDraftDiff(
  published: unknown,
  draft: unknown,
  maxEntries = 500,
): DiffEntry[] {
  const diffs: DiffEntry[] = [];

  const walk = (a: unknown, b: unknown, path: string) => {
    if (diffs.length >= maxEntries) return;
    if (Object.is(a, b)) return;

    if (a === undefined || b === undefined) {
      diffs.push({
        path: path || '(root)',
        before: formatValue(a),
        after: formatValue(b),
      });
      return;
    }

    if (Array.isArray(a) && Array.isArray(b)) {
      const len = Math.max(a.length, b.length);
      for (let i = 0; i < len && diffs.length < maxEntries; i++) {
        const nextPath = `${path}[${i}]`;
        if (i >= a.length) {
          diffs.push({ path: nextPath, before: '(không có)', after: formatValue(b[i]) });
        } else if (i >= b.length) {
          diffs.push({ path: nextPath, before: formatValue(a[i]), after: '(đã xoá)' });
        } else {
          walk(a[i], b[i], nextPath);
        }
      }
      return;
    }

    if (isPlainObject(a) && isPlainObject(b)) {
      const keys = new Set([...Object.keys(a), ...Object.keys(b)]);
      for (const key of keys) {
        if (diffs.length >= maxEntries) break;
        const av = a[key];
        const bv = b[key];
        if (av === undefined && bv === undefined) continue;
        walk(av, bv, path ? `${path}.${key}` : key);
      }
      return;
    }

    diffs.push({
      path: path || '(root)',
      before: formatValue(a),
      after: formatValue(b),
    });
  };

  walk(published, draft, '');
  return diffs;
}

/** Extracts, upgrades, and validates an imported ContentConfig or Godot content.json snapshot. */
export function extractImportedContent(raw: unknown, fallback: ContentConfig): ContentConfig {
  if (!isPlainObject(raw)) {
    throw new Error('File JSON không hợp lệ: dữ liệu gốc phải là một object.');
  }
  const candidate: Record<string, unknown> = {};
  for (const key of CONTENT_KEYS) {
    if (raw[key] !== undefined) {
      candidate[key] = structuredClone(raw[key]);
    }
  }
  if (candidate.models === undefined) {
    candidate.models = structuredClone(fallback.models ?? {});
  }
  if (candidate.audio === undefined) {
    candidate.audio = structuredClone(fallback.audio ?? defaultAudio());
  }
  const upgraded = upgradeContent(candidate as unknown as ContentConfig);
  validateContent(upgraded);
  return upgraded;
}

/** Applies a 3D environment theme preset onto `draft.presentation.environment`. */
export function applyEnvironmentPreset(
  draft: ContentConfig,
  presetId: Exclude<EnvironmentPresetId, 'custom'>,
) {
  const pres = (draft.presentation = presentationOf(draft));
  Object.assign(pres.environment, structuredClone(ENVIRONMENT_PRESETS[presetId]));
  pres.environment.themePreset = presetId;
}

/** Applies a camera & combat juice preset onto `draft.presentation`. */
export function applyJuicePreset(draft: ContentConfig, presetId: JuicePresetId) {
  const pres = (draft.presentation = presentationOf(draft));
  const preset = JUICE_PRESETS[presetId];
  Object.assign(pres.camera, structuredClone(preset.camera));
  Object.assign(pres.juice, structuredClone(preset.juice));
}

/** Applies an Arena mana-over-time pacing preset onto `draft.gameplay.arena.pacing`. */
export function applyPacingPreset(draft: ContentConfig, presetId: PacingPresetId): boolean {
  const preset = PACING_PRESETS[presetId];
  if (!preset) return false;
  const gp = (draft.gameplay ??= structuredClone(defaultGameplay()));
  gp.arena ??= defaultArena();
  gp.arena.pacing = { phases: structuredClone(preset) };
  return true;
}

/** Copies the first 3 shop items into `meta.forge.dailyDeals`. */
export function syncItemsToDailyDeals(draft: ContentConfig): number {
  const meta = (draft.meta = metaOf(draft));
  const nextDeals = draft.items.slice(0, 3).map((item) => ({
    heroId: item.heroId,
    goldCost: item.price,
    xpGain: item.copies * 30,
    copies: item.copies,
  }));
  if (!nextDeals.length) return 0;
  meta.forge.dailyDeals = nextDeals;
  return nextDeals.length;
}

/** Resets a studio section (or single hero + ability) back to `defaultContent()`. */
export function applySectionReset(draft: ContentConfig, target: string): boolean {
  const def = defaultContent();
  if (target.startsWith('heroes:')) {
    const heroId = target.slice('heroes:'.length);
    const defHero = def.heroes.find((h) => h.id === heroId);
    const idx = draft.heroes.findIndex((h) => h.id === heroId);
    if (!defHero || idx < 0 || !def.abilities[heroId]) return false;
    draft.heroes[idx] = structuredClone(defHero);
    draft.abilities[heroId] = structuredClone(def.abilities[heroId]);
    return true;
  }
  if (target === 'map') {
    draft.map = structuredClone(def.map);
    const pres = (draft.presentation = presentationOf(draft));
    pres.environment = structuredClone(def.presentation!.environment);
    return true;
  }
  if (target === 'vfx') {
    draft.vfx = structuredClone(def.vfx);
    const pres = (draft.presentation = presentationOf(draft));
    pres.camera = structuredClone(def.presentation!.camera);
    pres.juice = structuredClone(def.presentation!.juice);
    pres.campaign = structuredClone(def.presentation!.campaign);
    pres.spellVfx = structuredClone(def.presentation!.spellVfx);
    pres.combatUi = structuredClone(def.presentation!.combatUi);
    return true;
  }
  if (target === 'vfx:spells') {
    const pres = (draft.presentation = presentationOf(draft));
    pres.spellVfx = structuredClone(def.presentation!.spellVfx);
    return true;
  }
  if (target === 'vfx:combatUi') {
    const pres = (draft.presentation = presentationOf(draft));
    pres.combatUi = structuredClone(def.presentation!.combatUi);
    return true;
  }
  if (target === 'audio') {
    draft.audio = structuredClone(def.audio);
    return true;
  }
  if (target === 'communication') {
    draft.communication = structuredClone(def.communication);
    const pres = (draft.presentation = presentationOf(draft));
    pres.formation = structuredClone(def.presentation!.formation);
    return true;
  }
  if (target === 'gameplay') {
    draft.gameplay = structuredClone(def.gameplay);
    draft.rules = structuredClone(def.rules);
    return true;
  }
  if (target === 'meta') {
    draft.meta = structuredClone(def.meta);
    return true;
  }
  if (target.startsWith('meta:')) {
    const sub = target.slice('meta:'.length);
    const meta = (draft.meta = metaOf(draft));
    const defMeta = def.meta!;
    if (sub === 'starter') {
      meta.starterProfile = structuredClone(defMeta.starterProfile);
      return true;
    }
    if (sub === 'chests') {
      meta.chests = structuredClone(defMeta.chests);
      return true;
    }
    if (sub === 'vault') {
      meta.vault = structuredClone(defMeta.vault);
      return true;
    }
    if (sub === 'clan') {
      meta.clan = structuredClone(defMeta.clan);
      return true;
    }
    if (sub === 'events') {
      meta.events = structuredClone(defMeta.events);
      return true;
    }
    if (sub === 'news') {
      meta.news = structuredClone(defMeta.news);
      return true;
    }
    if (sub === 'forge') {
      meta.forge = structuredClone(defMeta.forge);
      return true;
    }
    if (sub === 'presets') {
      meta.deckPresets = structuredClone(defMeta.deckPresets);
      return true;
    }
    if (sub === 'arenaDecks') {
      meta.arenaDecks = structuredClone(defMeta.arenaDecks);
      return true;
    }
    if (sub === 'traits') {
      meta.traits = structuredClone(defMeta.traits);
      return true;
    }
    if (sub === 'copy') {
      meta.copy = structuredClone(defMeta.copy);
      return true;
    }
    if (sub === 'quests') {
      meta.quests = structuredClone(defMeta.quests);
      return true;
    }
    if (sub === 'ranks') {
      meta.rankTiers = structuredClone(defMeta.rankTiers);
      return true;
    }
    if (sub === 'campaign') {
      meta.campaign.chapterTitles = structuredClone(defMeta.campaign.chapterTitles);
      meta.campaign.stages = structuredClone(defMeta.campaign.stages);
      meta.campaign.starThresholds = structuredClone(defMeta.campaign.starThresholds);
      meta.campaign.repeatRewardRatio = defMeta.campaign.repeatRewardRatio;
      meta.campaign.nightmare = structuredClone(defMeta.campaign.nightmare);
      meta.campaign.daily = structuredClone(defMeta.campaign.daily);
      return true;
    }
    if (sub === 'boss') {
      meta.campaign.boss = structuredClone(defMeta.campaign.boss);
      return true;
    }
    if (sub === 'tutorial') {
      meta.tutorial = structuredClone(defMeta.tutorial);
      return true;
    }
    return false;
  }
  if (target === 'economy') {
    draft.economy = structuredClone(def.economy);
    draft.items = structuredClone(def.items);
    return true;
  }
  return false;
}

/** Renders the power-user search + diff + Godot export/import + discard toolbar. */
export function renderStudioToolbar(
  diffsCount: number,
  canDiscard: boolean,
  searchQuery = '',
): string {
  const diffLabel = diffsCount > 0 ? `${diffsCount} thay đổi chờ phát hành` : '✓ Đồng bộ với bản Live';
  return `<div class="studio-toolbar">
    <div class="studio-search">
      <input type="search" id="studio-search" value="${esc(searchQuery)}" placeholder="🔍 Tìm nhanh thông số, tướng, phép, nhiệm vụ, ải…" aria-label="Tìm nhanh cấu hình">
      <span id="search-count" class="muted"></span>
    </div>
    <div class="toolbar-actions">
      <button type="button" id="toggle-diff" class="${diffsCount > 0 ? 'diff-has-changes' : ''}">${esc(diffLabel)}</button>
      <button type="button" id="export-godot">⬇ Xuất content.json (Godot)</button>
      <button type="button" id="import-json-btn">⬆ Nhập JSON</button>
      <input type="file" id="import-json-file" accept=".json" hidden>
      <button type="button" id="discard-draft" ${canDiscard ? '' : 'disabled'}>↺ Hủy nháp (về Live)</button>
    </div>
  </div>`;
}

/** Renders the expandable Draft vs Live diff drawer listing up to 100 changed paths. */
export function renderDiffDrawer(diffs: DiffEntry[], open: boolean): string {
  if (!open) return '';
  const shown = diffs.slice(0, 100);
  return `<section class="panel diff-drawer" id="diff-drawer">
    <div class="section-title">
      <div>
        <h3>So sánh Nháp vs Live (${diffs.length} thay đổi)</h3>
        ${diffs.length > 100 ? `<p class="muted">Hiển thị 100 / ${diffs.length} đường dẫn thay đổi đầu tiên.</p>` : ''}
      </div>
      <button type="button" id="close-diff">Đóng ×</button>
    </div>
    ${
      shown.length
        ? `<div class="diff-list">${shown
            .map(
              (d) =>
                `<div class="diff-row"><code>${esc(d.path)}</code><span class="diff-before">${esc(d.before)}</span><span class="diff-arrow">→</span><span class="diff-after">${esc(d.after)}</span></div>`,
            )
            .join('')}</div>`
        : '<p class="muted">Bản nháp hiện đang đồng bộ hoàn toàn với bản Live.</p>'
    }
  </section>`;
}
