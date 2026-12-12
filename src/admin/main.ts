import { validateContent } from '../data/content';
import { DEFAULT_ENGAGE, type AbilityEffect } from '../data/abilities';
import { communicationOf } from '../data/communication';
import { defaultArena, gameplayOf } from '../data/gameplay';
import { buildGodotContentPayload } from '../data/godot-export';
import { upgradeAudio } from '../data/media';
import { metaOf } from '../data/meta';
import {
  presentationOf,
  type EnvironmentPresetId,
  type JuicePresetId,
} from '../data/presentation';
import { SPELLS, type SpellId } from '../data/spells';
import { ORIGINS, ROLES } from '../data/traits';
import { api } from '../services/api';
import {
  formatDeckBadgeText,
  renderDeckStacksHtml,
  renderDeckSynergiesHtml,
  summarizeDeck,
} from './deck-editor';
import {
  renderArenaSpellCalcHtml,
  renderDraftOrderChipsHtml,
  renderPacingChartHtml,
} from './gameplay-editor';
import { esc } from './html';
import { formatDurationHint, QUEST_ICON_KEYS_BY_GROUP } from './meta-editor';
import { AssetPreview } from './preview';
import {
  applyEnvironmentPreset,
  applyJuicePreset,
  applyPacingPreset,
  applySectionReset,
  computeDraftDiff,
  extractImportedContent,
  renderDiffDrawer,
  renderStudioToolbar,
  syncItemsToDailyDeals,
  type PacingPresetId,
} from './studio-tools';
import './studio.css';
import { type State, sections } from './types';
import { renderStudioPage } from './views';
const root = document.querySelector<HTMLDivElement>('#studio')!;
let state: State,
  section = 'overview',
  hero = 'solan',
  selectedAsset = '',
  dirty = false,
  diffOpen = false,
  searchQuery = '',
  heroFilterText = '',
  heroOriginFilter = 'all',
  preview: AssetPreview | undefined;
function render() {
  document.querySelector<HTMLAudioElement>('#sound-preview')?.pause();
  preview?.dispose();
  preview = undefined;
  const diffs = computeDraftDiff(state.published, state.draft);
  root.innerHTML = `<aside><a class="studio-brand" href="/">◈ <b>KORA WAR</b><small>CONTENT STUDIO</small></a><nav>${sections.map(([id, icon, name]) => `<button data-section="${id}" class="${section === id ? 'active' : ''}"><i>${icon}</i>${name}</button>`).join('')}</nav><div class="sidebar-footer"><span class="live-dot"></span> ${state.assetService?.available ? 'PostgreSQL assets · ' + esc(state.assetService.storage) : 'SQLite · Local workspace'}<small>Gameplay config · SQLite</small><small>Revision ${state.revision}</small><button id="logout">Đăng xuất ↗</button></div></aside><main><header><div><small>WORKSPACE / ${esc(sections.find((s) => s[0] === section)?.[2])}</small><h1>${esc(sections.find((s) => s[0] === section)?.[2])}</h1></div><div class="header-actions"><span id="dirty">${dirty ? '● Chưa lưu' : '✓ Đã lưu'}</span><button id="save">Lưu bản nháp</button><button id="publish" class="gold">Phát hành ↗</button></div></header>${renderStudioToolbar(diffs.length, diffs.length > 0 || dirty, searchQuery)}<div id="diff-slot">${renderDiffDrawer(diffs, diffOpen)}</div><div id="notice" role="status"></div><div class="page">${renderStudioPage(state, section, hero, selectedAsset)}</div></main>`;
  document.querySelectorAll<HTMLButtonElement>('[data-section]').forEach(
    (b) =>
      (b.onclick = () => {
        section = b.dataset.section!;
        render();
      }),
  );
  document.querySelectorAll<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>('[data-path]').forEach(
    (el) =>
      (el.onchange = () => {
        try {
          const path = el.dataset.path!;
          readField(el);
          syncSiblingFields(el);
          syncPairedRange(path, el.value);
          maybeMarkEnvCustom(path);
          syncLivePreviews(path);
          if (path.startsWith('abilities.')) syncAbilityJSON();
          markDirty();
          if (path.startsWith('models.') && state.draft.models[hero])
            void task(() => preview!.show(structuredClone(state.draft.models[hero])));
          if (handleAbilityStructureChange(path)) return;
          if (handleDynamicSelectChange(path)) return;
        } catch (e) {
          notice(e);
        }
      }),
  );
  document.querySelectorAll<HTMLTextAreaElement>('[data-json]').forEach(
    (el) =>
      (el.onchange = () => {
        try {
          setPath(el.dataset.json!, JSON.parse(el.value));
          const prefix = el.dataset.json!;
          document.querySelectorAll<HTMLInputElement | HTMLSelectElement>('[data-path]').forEach((field) => {
            if (!field.dataset.path!.startsWith(prefix + '.')) return;
            const value = field.dataset
              .path!.split('.')
              .reduce<unknown>(
                (v, k) => (v && typeof v === 'object' ? (v as Record<string, unknown>)[k] : undefined),
                state.draft,
              );
            field.value = value === undefined ? '' : String(value);
          });
          document.querySelectorAll<HTMLInputElement>('[data-bool]').forEach((field) => {
            if (field.dataset.bool!.startsWith(prefix + '.'))
              field.checked = Boolean(
                field.dataset
                  .bool!.split('.')
                  .reduce<unknown>(
                    (v, k) => (v && typeof v === 'object' ? (v as Record<string, unknown>)[k] : undefined),
                    state.draft,
                  ),
              );
          });
          markDirty();
        } catch {
          notice('JSON chưa hợp lệ; nội dung này chưa được áp dụng.');
        }
      }),
  );
  document.querySelectorAll<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>('[data-path]').forEach((el) => {
    el.oninput = () => {
      const path = el.dataset.path!;
      readField(el);
      syncSiblingFields(el);
      syncPairedRange(path, el.value);
      maybeMarkEnvCustom(path);
      syncLivePreviews(path);
      if (path.startsWith('abilities.')) syncAbilityJSON();
      markDirty();
    };
  });
  document.querySelectorAll<HTMLInputElement>('[data-range-for]').forEach((rangeEl) => {
    const syncRange = () => {
      const path = rangeEl.dataset.rangeFor!;
      const numEl = document.querySelector<HTMLInputElement>(`[data-path="${path}"]`);
      if (numEl) {
        numEl.value = rangeEl.value;
        readField(numEl);
      } else {
        setPath(path, Number(rangeEl.value));
      }
      maybeMarkEnvCustom(path);
      syncLivePreviews(path);
      markDirty();
    };
    rangeEl.oninput = syncRange;
    rangeEl.onchange = syncRange;
  });
  document.querySelectorAll<HTMLInputElement>('[data-int-color]').forEach((colorEl) => {
    const syncIntColor = () => {
      const parsed = Number.parseInt(colorEl.value.slice(1), 16);
      if (!Number.isFinite(parsed)) return;
      const path = colorEl.dataset.intColor!;
      setPath(path, parsed);
      syncLivePreviews(path);
      markDirty();
    };
    colorEl.oninput = syncIntColor;
    colorEl.onchange = syncIntColor;
  });
  document.querySelectorAll<HTMLSelectElement>('[data-opt-bool]').forEach((el) => {
    el.onchange = () => {
      setPath(el.dataset.optBool!, el.value === '' ? undefined : el.value === 'true');
      markDirty();
    };
  });
  document.querySelectorAll<HTMLTextAreaElement>('[data-json]').forEach((el) => {
    el.oninput = () => {
      el.dataset.edited = 'true';
      markDirty();
    };
  });
  $('#save').onclick = () => void task(save);
  $('#publish').onclick = () =>
    void task(async () => {
      await save();
      await api('/api/admin/publish', 'POST', { version: state.version });
      await load();
      notice('Đã phát hành. Vào Godot → Cài đặt → 🔄 ĐỒNG BỘ để nạp ngay không cần khởi động lại.');
    });
  $('#logout').onclick = () =>
    void task(async () => {
      await api('/api/admin/logout', 'POST', {});
      login();
    });
  wire();
}
function $(selector: string) {
  return document.querySelector<HTMLElement>(selector)!;
}
function readField(el: HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement) {
  if (el.dataset.path!.startsWith('models.') && !state.draft.models[hero]) return;
  setPath(
    el.dataset.path!,
    el instanceof HTMLInputElement && el.type === 'number'
      ? el.value === ''
        ? undefined
        : Number(el.value)
      : el.value,
  );
}
function getPath(path: string): unknown {
  return path
    .split('.')
    .reduce<unknown>(
      (v, k) => (v && typeof v === 'object' ? (v as Record<string, unknown>)[k] : undefined),
      state.draft,
    );
}
function setPath(path: string, value: unknown) {
  if (
    path.startsWith('presentation.') &&
    (!state.draft.presentation?.environment ||
      !state.draft.presentation?.spellVfx ||
      !state.draft.presentation?.combatUi ||
      state.draft.presentation.environment.sanctumGodRayIntensity === undefined ||
      state.draft.presentation.environment.bastionPortalGlow === undefined ||
      state.draft.presentation.environment.abyssMistIntensity === undefined ||
      state.draft.presentation.juice?.unitAuraIntensity === undefined ||
      state.draft.presentation.juice?.coreAstrolabeSpeed === undefined ||
      state.draft.presentation.juice?.cardFlipSpeed === undefined ||
      state.draft.presentation.juice?.unitDissolveDuration === undefined ||
      state.draft.presentation.combatUi.manaBarGlow === undefined ||
      state.draft.presentation.combatUi.deckGridColumns === undefined ||
      state.draft.presentation.combatUi.mobileTouchScale === undefined ||
      state.draft.presentation.combatUi.sceneTransitionSec === undefined)
  ) {
    state.draft.presentation = presentationOf(state.draft);
  } else if (
    path.startsWith('audio.') &&
    (state.draft.audio?.bgmVolume === undefined ||
      state.draft.audio?.adaptiveBgmIntensity === undefined)
  ) {
    state.draft.audio = upgradeAudio(state.draft.audio);
  } else if (
    path.startsWith('meta.') &&
    (!state.draft.meta?.traits || !state.draft.meta?.arenaDecks || !state.draft.meta?.copy)
  ) {
    state.draft.meta = metaOf(state.draft);
  } else if (path.startsWith('communication.') && !state.draft.communication) {
    state.draft.communication = structuredClone(communicationOf(state.draft));
  }
  const keys = path.split('.');
  const remove = value === '' || value === undefined;
  let target: unknown = state.draft;
  for (const k of keys.slice(0, -1)) {
    const parent = target as Record<string, unknown>;
    if (!parent[k]) {
      if (remove) return;
      parent[k] = {};
    }
    target = parent[k];
  }
  if (!target) return;
  if (remove) delete (target as Record<string, unknown>)[keys.at(-1)!];
  else (target as Record<string, unknown>)[keys.at(-1)!] = value;
}
function syncPairedRange(path: string, value: string) {
  const range = document.querySelector<HTMLInputElement>(`[data-range-for="${path}"]`);
  if (range && value !== '') range.value = value;
}
function syncSiblingFields(source: HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement) {
  const path = source.dataset.path;
  if (!path) return;
  document.querySelectorAll<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>(`[data-path="${path}"]`).forEach((other) => {
    if (other !== source) other.value = source.value;
  });
}
function syncLivePreviews(path: string) {
  const durHint = document.querySelector<HTMLElement>(`[data-duration-for="${path}"]`);
  if (durHint) {
    const numVal = Number(getPath(path));
    durHint.textContent = `≈ ${formatDurationHint(Number.isFinite(numVal) ? numVal : 0)}`;
  }
  if (path.startsWith('heroes.')) {
    const h = state.draft.heroes.find((item) => item.id === hero);
    if (h) {
      const mTraits = metaOf(state.draft).traits;
      const oName = mTraits.origins[h.origin]?.name || (ORIGINS as Record<string, { name: string }>)[h.origin]?.name || h.origin;
      const rName = mTraits.roles[h.role]?.name || (ROLES as Record<string, { name: string }>)[h.role]?.name || h.role;
      const dpsEl = document.querySelector<HTMLElement>('#hero-dps-badge');
      if (dpsEl) dpsEl.textContent = `DPS đòn đánh: ${(h.attack / Math.max(0.1, h.interval)).toFixed(1)}/s`;
      const cardEl = document.querySelector<HTMLElement>('#hero-card-preview');
      if (cardEl) {
        cardEl.style.setProperty('--card-color', `#${h.color.toString(16).padStart(6, '0')}`);
        cardEl.style.setProperty('--card-accent', `#${h.accent.toString(16).padStart(6, '0')}`);
        const setCard = (k: string, val: string) => {
          const node = cardEl.querySelector<HTMLElement>(`[data-hcp="${k}"]`);
          if (node) node.textContent = val;
        };
        setCard('cost', String(h.cost));
        setCard('name', h.name);
        setCard('title', h.title);
        setCard('hp', `♥ ${h.hp}`);
        setCard('attack', `⚔ ${h.attack}`);
        setCard('traits', `${oName} · ${rName}`);
      }
      const starStrip = document.querySelector<HTMLElement>('#hero-star-strip');
      if (starStrip) {
        const stars = gameplayOf(state.draft).arena?.stars ?? defaultArena().stars;
        for (let si = 0; si < 3; si++) {
          const star = si + 1;
          const hpNode = starStrip.querySelector<HTMLElement>(`[data-star-hp="${star}"]`);
          const atkNode = starStrip.querySelector<HTMLElement>(`[data-star-atk="${star}"]`);
          if (hpNode) hpNode.textContent = `♥ ${Math.round(h.hp * (stars.health[si] ?? 1))}`;
          if (atkNode) atkNode.textContent = `⚔ ${Math.round(h.attack * (stars.attack[si] ?? 1))}`;
        }
      }
      const eyebrow = document.querySelector<HTMLElement>('#hero-trait-eyebrow');
      if (eyebrow) {
        const wLabels: Record<string, string> = { sword: 'Kiếm', staff: 'Quyền trượng', bow: 'Cung', hammer: 'Búa chiến', daggers: 'Song đao' };
        eyebrow.textContent = `${oName} / ${rName} · ${wLabels[h.weapon] ?? h.weapon}`;
      }
    }
  }
  if (
    path === 'gameplay.startingMana' ||
    path === 'rules.manaPerSecond' ||
    path.startsWith('gameplay.arena.pacing.')
  ) {
    const chartWrap = document.querySelector<HTMLElement>('#arena-pacing-chart-wrap');
    if (chartWrap) chartWrap.innerHTML = renderPacingChartHtml(state.draft);
  }
  if (
    path === 'gameplay.arena.spellStructureMultiplier' ||
    path.startsWith('gameplay.arena.spells.') ||
    path.startsWith('gameplay.spells.')
  ) {
    for (const id of Object.keys(SPELLS) as SpellId[]) {
      const calcEl = document.querySelector<HTMLElement>(`[data-spell-calc="${id}"]`);
      if (calcEl) calcEl.outerHTML = renderArenaSpellCalcHtml(state.draft, id);
    }
    const colorMatch = path.match(/^gameplay\.arena\.spells\.([^.]+)\.color$/);
    if (colorMatch) {
      const picker = document.querySelector<HTMLInputElement>(`[data-color-picker-for="${path}"]`);
      const val = getPath(path);
      if (picker && typeof val === 'string' && /^#[a-f\d]{6}$/i.test(val)) {
        picker.value = val;
      }
    }
  }
  if (path.startsWith('presentation.environment.')) {
    const atmo = document.querySelector<HTMLElement>('#arena-atmosphere-preview');
    if (atmo) {
      const e = presentationOf(state.draft).environment;
      atmo.style.setProperty('--abyss-base', e.abyssBaseColor);
      atmo.style.setProperty('--abyss-flow', e.abyssFlowColor);
      atmo.style.setProperty('--abyss-mist', String(e.abyssMistIntensity));
      atmo.style.setProperty('--cliff', e.cliffTint);
      atmo.style.setProperty('--bridge', e.bridgeStoneTint);
      atmo.style.setProperty('--rune', e.railRuneColor);
      atmo.style.setProperty('--torch', e.torchFlameColor);
      atmo.style.setProperty('--crystal-ally', e.crystalAllyColor);
      atmo.style.setProperty('--crystal-enemy', e.crystalEnemyColor);
      atmo.style.setProperty('--sanctum-carpet', e.sanctumCarpetColor);
      atmo.style.setProperty('--lava-bounce', String(e.lavaBounceEnergy));
      atmo.style.setProperty('--portal-glow', String(e.spawnPortalGlow));
      atmo.style.setProperty('--bastion-portal', String(e.bastionPortalGlow));
    }
  }
  if (path.startsWith('vfx.') || path === 'presentation.juice.critColor') {
    const bar = document.querySelector<HTMLElement>('#vfx-swatches-bar');
    if (bar) {
      const map: Record<string, string> = {
        ally: state.draft.vfx.ally,
        enemy: state.draft.vfx.enemy,
        heal: state.draft.vfx.heal,
        crit: presentationOf(state.draft).juice.critColor,
      };
      for (const [k, v] of Object.entries(map)) {
        const sw = bar.querySelector<HTMLElement>(`[data-vfx-swatch="${k}"]`);
        if (sw) sw.style.setProperty('--sw', v);
      }
    }
  }
}
function maybeMarkEnvCustom(path: string) {
  if (!path.startsWith('presentation.environment.') || path === 'presentation.environment.themePreset') return;
  const pres = (state.draft.presentation = presentationOf(state.draft));
  if (pres.environment.themePreset !== 'custom') {
    pres.environment.themePreset = 'custom';
    const badge = document.querySelector<HTMLElement>('#env-preset-badge');
    if (badge) badge.textContent = 'custom';
    document.querySelectorAll<HTMLButtonElement>('[data-env-preset]').forEach((b) => b.classList.remove('active'));
  }
}
function handleDynamicSelectChange(path: string): boolean {
  const questGroupMatch = path.match(/^meta\.quests\.(\d+)\.iconGroup$/);
  if (questGroupMatch) {
    const q = metaOf(state.draft).quests[Number(questGroupMatch[1])];
    if (q) {
      state.draft.meta = metaOf(state.draft);
      const targetQuest = state.draft.meta.quests[Number(questGroupMatch[1])];
      const groupKeys = QUEST_ICON_KEYS_BY_GROUP[targetQuest.iconGroup];
      if (groupKeys && !Object.hasOwn(groupKeys, targetQuest.iconKey)) {
        targetQuest.iconKey = Object.keys(groupKeys)[0];
      }
    }
    render();
    return true;
  }
  const commKindMatch = path.match(/^communication\.reactions\.(\d+)\.kind$/);
  if (commKindMatch) {
    const comm = (state.draft.communication ??= structuredClone(communicationOf(state.draft)));
    const reaction = comm.reactions[Number(commKindMatch[1])];
    if (reaction && reaction.kind === 'emoji' && reaction.text.length > 16) {
      reaction.text = reaction.text.slice(0, 16).trim() || '✨';
    }
    render();
    return true;
  }
  return false;
}
function handleAbilityStructureChange(path: string): boolean {
  if (path === `abilities.${hero}.trigger`) {
    render();
    return true;
  }
  const match = path.match(/^abilities\.([^.]+)\.effects\.(\d+)\.kind$/);
  if (match && match[1] === hero) {
    const eff = state.draft.abilities[hero].effects[Number(match[2])];
    if (eff) {
      if ((eff.kind === 'slow' || eff.kind === 'stun') && eff.duration === undefined) eff.duration = 1.0;
      if (eff.kind === 'slow' && eff.amount > 1) eff.amount = 0.5;
    }
    render();
    return true;
  }
  return false;
}
function syncAbilityJSON() {
  const field = document.querySelector<HTMLTextAreaElement>(`[data-json="abilities.${hero}"]`);
  if (field) {
    field.value = JSON.stringify(state.draft.abilities[hero], null, 2);
    delete field.dataset.edited;
  }
}
function syncDiffUI() {
  const diffs = computeDraftDiff(state.published, state.draft);
  const toggle = document.querySelector<HTMLButtonElement>('#toggle-diff');
  if (toggle) {
    toggle.textContent = diffs.length > 0 ? `${diffs.length} thay đổi chờ phát hành` : '✓ Đồng bộ với bản Live';
    toggle.classList.toggle('diff-has-changes', diffs.length > 0);
  }
  const discard = document.querySelector<HTMLButtonElement>('#discard-draft');
  if (discard) discard.disabled = diffs.length === 0 && !dirty;
  const slot = document.querySelector<HTMLElement>('#diff-slot');
  if (slot) {
    slot.innerHTML = renderDiffDrawer(diffs, diffOpen);
    const close = document.querySelector<HTMLButtonElement>('#close-diff');
    if (close)
      close.onclick = () => {
        diffOpen = false;
        syncDiffUI();
      };
  }
}
function applySearchFilter(query: string) {
  const q = query.trim().toLowerCase();
  const countEl = document.querySelector<HTMLElement>('#search-count');
  const page = document.querySelector<HTMLElement>('.page');
  if (!page) return;
  const panels = Array.from(page.querySelectorAll<HTMLElement>(':scope > .panel, :scope > .columns > .panel'));
  const itemSelector = '.config-card, .effect-editor, .sound-row, .prop-row, .item-row';
  if (!q) {
    page.querySelectorAll<HTMLElement>('[data-search-hidden]').forEach((el) => {
      el.hidden = false;
      delete el.dataset.searchHidden;
    });
    if (countEl) countEl.textContent = '';
    return;
  }
  let matches = 0;
  const textMatches = (el: HTMLElement) => {
    const text = (el.textContent || '').toLowerCase();
    if (text.includes(q)) return true;
    return Array.from(el.querySelectorAll<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>('[data-path], [data-card-list]')).some(
      (field) =>
        (field.dataset.path || field.dataset.cardList || '').toLowerCase().includes(q) ||
        field.value.toLowerCase().includes(q),
    );
  };
  for (const panel of panels) {
    if (panel.classList.contains('gameplay-intro')) continue;
    const items = Array.from(panel.querySelectorAll<HTMLElement>(itemSelector));
    if (!items.length) {
      const ok = textMatches(panel);
      panel.hidden = !ok;
      if (ok) {
        delete panel.dataset.searchHidden;
        matches++;
      } else {
        panel.dataset.searchHidden = '1';
      }
      continue;
    }
    const heading = panel.querySelector('h2, h3, h4')?.textContent?.toLowerCase() ?? '';
    const panelHeadingMatch = heading.includes(q);
    let childMatches = 0;
    for (const item of items) {
      const ok = panelHeadingMatch || textMatches(item);
      item.hidden = !ok;
      if (ok) {
        delete item.dataset.searchHidden;
        if (item instanceof HTMLDetailsElement) item.open = true;
        childMatches++;
      } else {
        item.dataset.searchHidden = '1';
      }
    }
    if (panelHeadingMatch || childMatches > 0) {
      panel.hidden = false;
      delete panel.dataset.searchHidden;
      matches += childMatches || 1;
    } else {
      panel.hidden = true;
      panel.dataset.searchHidden = '1';
    }
  }
  if (countEl) countEl.textContent = matches > 0 ? `${matches} kết quả` : 'Không tìm thấy mục phù hợp';
}
function markDirty() {
  dirty = true;
  $('#dirty').textContent = '● Chưa lưu';
  syncDiffUI();
}
function notice(message: unknown) {
  const el = $('#notice');
  if (el) {
    el.textContent = message instanceof Error ? message.message : String(message);
    el.classList.add('visible');
  }
}
async function task(fn: () => Promise<unknown>) {
  try {
    await fn();
  } catch (e) {
    notice(e);
  }
}
async function load() {
  state = await api<State>('/api/admin/state');
  dirty = false;
  render();
}
async function save() {
  document.querySelectorAll<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>('[data-path]').forEach(readField);
  document.querySelectorAll<HTMLInputElement>('[data-int-color]').forEach((el) => {
    const parsed = Number.parseInt(el.value.slice(1), 16);
    if (Number.isFinite(parsed)) setPath(el.dataset.intColor!, parsed);
  });
  document
    .querySelectorAll<HTMLInputElement>('[data-bool]')
    .forEach((el) => setPath(el.dataset.bool!, el.checked));
  document
    .querySelectorAll<HTMLSelectElement>('[data-opt-bool]')
    .forEach((el) => setPath(el.dataset.optBool!, el.value === '' ? undefined : el.value === 'true'));
  document
    .querySelectorAll<HTMLTextAreaElement>('[data-card-list]')
    .forEach((el) => setPath(el.dataset.cardList!, el.value.split(/[\s,]+/).filter(Boolean)));
  document
    .querySelectorAll<HTMLInputElement>('[data-num-list]')
    .forEach((el) =>
      setPath(
        el.dataset.numList!,
        el.value
          .split(/[\s,]+/)
          .filter(Boolean)
          .map((v) => Number(v)),
      ),
    );
  for (const field of Array.from(document.querySelectorAll<HTMLTextAreaElement>('[data-json]'))) {
    if (!field.dataset.edited) continue;
    try {
      setPath(field.dataset.json!, JSON.parse(field.value));
    } catch {
      throw new Error('JSON kỹ năng chưa hợp lệ. Sửa trước khi lưu hoặc phát hành.');
    }
  }
  validateContent(state.draft);
  const updated = await api<Pick<State, 'version' | 'draft' | 'revision' | 'ruleModules'>>(
    '/api/admin/draft',
    'PUT',
    {
      content: state.draft,
      version: state.version,
    },
  );
  Object.assign(state, updated);
  document.querySelectorAll<HTMLSelectElement>('[data-opt-bool]').forEach((el) => {
    el.onchange = () => {
      setPath(el.dataset.optBool!, el.value === '' ? undefined : el.value === 'true');
      markDirty();
    };
  });
  document.querySelectorAll<HTMLTextAreaElement>('[data-json]').forEach((el) => {
    delete el.dataset.edited;
  });
  dirty = false;
  syncDiffUI();
  if (section === 'gameplay' || section === 'meta') {
    const manifest = document.querySelector('#config-modules');
    if (manifest) {
      const open = manifest.hasAttribute('open');
      const holder = document.createElement('div');
      holder.innerHTML = renderStudioPage(state, section, hero, selectedAsset);
      const next = holder.querySelector('#config-modules');
      if (next) {
        next.toggleAttribute('open', open);
        manifest.replaceWith(next);
      }
    }
  }
  $('#dirty').textContent = '✓ Đã lưu';
  notice('Đã lưu bản nháp.');
}
function wire() {
  const searchEl = document.querySelector<HTMLInputElement>('#studio-search');
  if (searchEl) {
    searchEl.oninput = () => {
      searchQuery = searchEl.value;
      applySearchFilter(searchQuery);
    };
    if (searchQuery) applySearchFilter(searchQuery);
  }
  const toggleDiff = document.querySelector<HTMLButtonElement>('#toggle-diff');
  if (toggleDiff)
    toggleDiff.onclick = () => {
      diffOpen = !diffOpen;
      syncDiffUI();
    };
  const closeDiff = document.querySelector<HTMLButtonElement>('#close-diff');
  if (closeDiff)
    closeDiff.onclick = () => {
      diffOpen = false;
      syncDiffUI();
    };
  const exportGodot = document.querySelector<HTMLButtonElement>('#export-godot');
  if (exportGodot)
    exportGodot.onclick = () => {
      const payload = buildGodotContentPayload(state.draft);
      const blob = new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = 'content.json';
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(url);
      notice('Đã xuất content.json cho Godot.');
    };
  const importBtn = document.querySelector<HTMLButtonElement>('#import-json-btn');
  const importFile = document.querySelector<HTMLInputElement>('#import-json-file');
  if (importBtn && importFile) {
    importBtn.onclick = () => importFile.click();
    importFile.onchange = () => {
      const file = importFile.files?.[0];
      if (!file) return;
      void task(async () => {
        const text = await file.text();
        let raw: unknown;
        try {
          raw = JSON.parse(text);
        } catch {
          throw new Error('File JSON không đúng cú pháp.');
        }
        state.draft = extractImportedContent(raw, state.draft);
        dirty = true;
        importFile.value = '';
        render();
        notice('Đã nhập JSON vào bản nháp. Nhấn Lưu bản nháp hoặc Phát hành để áp dụng.');
      });
    };
  }
  const discardDraft = document.querySelector<HTMLButtonElement>('#discard-draft');
  if (discardDraft)
    discardDraft.onclick = () => {
      if (!window.confirm('Hủy toàn bộ thay đổi chưa phát hành và khôi phục bản nháp về bản Live?')) return;
      void task(async () => {
        state.draft = structuredClone(state.published);
        const updated = await api<Pick<State, 'version' | 'draft' | 'revision' | 'ruleModules'>>(
          '/api/admin/draft',
          'PUT',
          {
            content: state.draft,
            version: state.version,
          },
        );
        Object.assign(state, updated);
        dirty = false;
        diffOpen = false;
        render();
        notice('Đã hủy nháp và khôi phục về bản Live.');
      });
    };
  document.querySelectorAll<HTMLButtonElement>('[data-reset-section]').forEach((button) => {
    button.onclick = () => {
      if (!window.confirm('Khôi phục toàn bộ thông số mục này về mặc định?')) return;
      if (applySectionReset(state.draft, button.dataset.resetSection!)) {
        dirty = true;
        render();
        notice('Đã khôi phục mặc định cho mục này.');
      }
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-env-preset]').forEach((button) => {
    button.onclick = () => {
      applyEnvironmentPreset(
        state.draft,
        button.dataset.envPreset as Exclude<EnvironmentPresetId, 'custom'>,
      );
      dirty = true;
      render();
      notice(`Đã áp dụng chủ đề 3D "${button.textContent?.trim() ?? button.dataset.envPreset}".`);
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-juice-preset]').forEach((button) => {
    button.onclick = () => {
      applyJuicePreset(state.draft, button.dataset.juicePreset as JuicePresetId);
      dirty = true;
      render();
      notice(`Đã áp dụng preset Camera & Juice "${button.dataset.juicePreset}".`);
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-pacing-preset]').forEach((button) => {
    button.onclick = () => {
      if (applyPacingPreset(state.draft, button.dataset.pacingPreset as PacingPresetId)) {
        dirty = true;
        render();
        notice(`Đã áp dụng preset nhịp độ Arena "${button.dataset.pacingPreset}".`);
      }
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-color-pick-btn]').forEach((button) => {
    button.onclick = () => {
      const targetPath = button.dataset.colorPickBtn!;
      const picker = document.querySelector<HTMLInputElement>(`[data-color-picker-for="${targetPath}"]`);
      picker?.click();
    };
  });
  document.querySelectorAll<HTMLInputElement>('[data-color-picker-for]').forEach((picker) => {
    const applyPickedColor = () => {
      const targetPath = picker.dataset.colorPickerFor!;
      const textInput = document.querySelector<HTMLInputElement>(`[data-path="${targetPath}"]`);
      if (textInput) textInput.value = picker.value;
      setPath(targetPath, picker.value);
      markDirty();
    };
    picker.oninput = applyPickedColor;
    picker.onchange = applyPickedColor;
  });
  const bindDraftTurnChips = () => {
    document.querySelectorAll<HTMLButtonElement>('[data-draft-turn-toggle]').forEach((button) => {
      button.onclick = () => {
        const idx = Number(button.dataset.draftTurnToggle);
        const order = state.draft.gameplay?.arena?.draft.order;
        if (!Array.isArray(order) || idx < 0 || idx >= order.length) return;
        order[idx] = order[idx] === 0 ? 1 : 0;
        dirty = true;
        render();
      };
    });
  };
  bindDraftTurnChips();
  const commAdd = document.querySelector<HTMLButtonElement>('[data-comm-add]');
  if (commAdd)
    commAdd.onclick = () => {
      const comm = (state.draft.communication ??= structuredClone(communicationOf(state.draft)));
      if (comm.reactions.length >= 24) return;
      let seq = comm.reactions.length + 1;
      let id = `custom-${seq}`;
      while (comm.reactions.some((r) => r.id === id)) {
        seq++;
        id = `custom-${seq}`;
      }
      comm.reactions.push({
        id,
        kind: 'phrase',
        text: 'Chiến thôi!',
        label: 'Chiến thôi!',
        enabled: true,
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-comm-remove]').forEach((button) => {
    button.onclick = () => {
      const comm = (state.draft.communication ??= structuredClone(communicationOf(state.draft)));
      if (comm.reactions.length <= 1) return;
      comm.reactions.splice(Number(button.dataset.commRemove), 1);
      dirty = true;
      render();
    };
  });
  const syncItemsBtn = document.querySelector<HTMLButtonElement>('#sync-items-deals');
  if (syncItemsBtn)
    syncItemsBtn.onclick = () => {
      const count = syncItemsToDailyDeals(state.draft);
      dirty = true;
      render();
      notice(`Đã đồng bộ ${count} vật phẩm đầu sang Ưu đãi Ngày (Meta).`);
    };
  const applyHeroFilters = () => {
    const q = heroFilterText.trim().toLowerCase();
    document.querySelectorAll<HTMLButtonElement>('.character-list [data-hero]').forEach((b) => {
      const nameOk = !q || (b.dataset.heroName || '').includes(q) || b.dataset.hero!.includes(q);
      const originOk = heroOriginFilter === 'all' || b.dataset.origin === heroOriginFilter;
      b.hidden = !(nameOk && originOk);
    });
  };
  const heroFilterInput = document.querySelector<HTMLInputElement>('#hero-filter');
  if (heroFilterInput) {
    heroFilterInput.value = heroFilterText;
    heroFilterInput.oninput = () => {
      heroFilterText = heroFilterInput.value;
      applyHeroFilters();
    };
  }
  document.querySelectorAll<HTMLButtonElement>('[data-hero-origin]').forEach((b) => {
    b.classList.toggle('active', b.dataset.heroOrigin === heroOriginFilter);
    b.onclick = () => {
      heroOriginFilter = b.dataset.heroOrigin!;
      document
        .querySelectorAll<HTMLButtonElement>('[data-hero-origin]')
        .forEach((pill) => pill.classList.toggle('active', pill.dataset.heroOrigin === heroOriginFilter));
      applyHeroFilters();
    };
  });
  if (heroFilterInput) applyHeroFilters();
  const addEngage = document.querySelector<HTMLButtonElement>('#add-engage');
  if (addEngage)
    addEngage.onclick = () => {
      state.draft.abilities[hero].engage = { ...DEFAULT_ENGAGE, enabled: false };
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLTextAreaElement>('[data-card-list]').forEach((el) => {
    const sync = () => {
      const path = el.dataset.cardList!;
      const cards = el.value.split(/[\s,]+/).filter(Boolean);
      setPath(path, cards);
      const statusEl = document.querySelector<HTMLElement>(`[data-deck-status="${path}"]`);
      const arenaMode = statusEl ? statusEl.dataset.deckArena === '1' : true;
      if (statusEl) {
        const summary = summarizeDeck(cards, state.draft, arenaMode);
        statusEl.textContent = formatDeckBadgeText(summary);
        statusEl.className = `deck-badge ${summary.error ? 'invalid' : 'valid'}`;
      }
      const stacksEl = document.querySelector<HTMLElement>(`[data-deck-stacks="${path}"]`);
      if (stacksEl) stacksEl.innerHTML = renderDeckStacksHtml(cards, state.draft);
      const synEl = document.querySelector<HTMLElement>(`[data-deck-synergies="${path}"]`);
      if (synEl) synEl.innerHTML = renderDeckSynergiesHtml(cards, state.draft, arenaMode);
      markDirty();
    };
    el.onchange = sync;
    el.oninput = sync;
  });
  document.querySelectorAll<HTMLInputElement>('[data-num-list]').forEach((el) => {
    const sync = () => {
      const nums = el.value
        .split(/[\s,]+/)
        .filter(Boolean)
        .map((v) => Number(v));
      setPath(el.dataset.numList!, nums);
      if (el.dataset.numList === 'gameplay.arena.draft.order') {
        const chipsWrap = document.querySelector<HTMLElement>('#draft-order-chips');
        if (chipsWrap && nums.every((n) => n === 0 || n === 1)) {
          chipsWrap.innerHTML = renderDraftOrderChipsHtml(nums);
          bindDraftTurnChips();
        }
      }
      markDirty();
    };
    el.onchange = sync;
    el.oninput = sync;
  });
  const effectList = (path: string) => getPath(path) as unknown[];
  document.querySelectorAll<HTMLButtonElement>('[data-config-add]').forEach((button) => {
    button.onclick = () => {
      effectList(button.dataset.configAdd!).push(
        button.dataset.effectType === 'spell'
          ? { kind: 'damage', amount: 25 }
          : { kind: 'attack', amount: 1.1 },
      );
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-config-remove]').forEach((button) => {
    button.onclick = () => {
      const path = button.dataset.configRemove!;
      const list = effectList(path);
      list.splice(Number(button.dataset.index), 1);
      if (path.startsWith('gameplay.arena.spells.') && path.endsWith('.effects') && list.length === 0)
        setPath(path, undefined);
      dirty = true;
      render();
    };
  });
  const arenaInitPacing = document.querySelector<HTMLButtonElement>('[data-arena-init-pacing]');
  if (arenaInitPacing)
    arenaInitPacing.onclick = () => {
      if (!state.draft.gameplay?.arena) return;
      state.draft.gameplay.arena.pacing = structuredClone(defaultArena().pacing!);
      dirty = true;
      render();
    };
  const arenaPhaseAdd = document.querySelector<HTMLButtonElement>('[data-arena-phase-add]');
  if (arenaPhaseAdd)
    arenaPhaseAdd.onclick = () => {
      const phases = state.draft.gameplay?.arena?.pacing?.phases;
      if (!phases || phases.length >= 10) return;
      const last = phases.at(-1);
      const n = phases.length + 1;
      phases.push({
        fromSec: (last?.fromSec ?? 0) + 60,
        manaPerSecond: last?.manaPerSecond ?? 1.5,
        cardCooldown: last?.cardCooldown ?? 1.5,
        id: `phase_${n}`,
        label: `GIAI ĐOẠN ${n}`,
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-arena-phase-remove]').forEach((button) => {
    button.onclick = () => {
      const phases = state.draft.gameplay?.arena?.pacing?.phases;
      if (!phases || phases.length <= 1) return;
      phases.splice(Number(button.dataset.arenaPhaseRemove), 1);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-arena-spell-init-effects]').forEach((button) => {
    button.onclick = () => {
      const g = state.draft.gameplay;
      const id = button.dataset.arenaSpellInitEffects as SpellId;
      if (!g?.arena) return;
      g.arena.spells ??= {};
      g.arena.spells[id] ??= {};
      g.arena.spells[id]!.effects = structuredClone(g.spells[id].effects);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-arena-spell-reset-effects]').forEach((button) => {
    button.onclick = () => {
      const id = button.dataset.arenaSpellResetEffects as SpellId;
      const ov = state.draft.gameplay?.arena?.spells?.[id];
      if (!ov) return;
      delete ov.effects;
      dirty = true;
      render();
    };
  });
  const ensureMeta = () => (state.draft.meta = metaOf(state.draft));
  const botAdd = document.querySelector<HTMLButtonElement>('[data-meta-bot-add]');
  if (botAdd)
    botAdd.onclick = () => {
      const bots = ensureMeta().leaderboardBots;
      if (bots.length >= 20) return;
      bots.push({
        name: `Chiến Tướng ${bots.length + 1}`,
        clan: ensureMeta().clan.defaultName,
        points: 1000,
        color: '#38BDF8',
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-bot-remove]').forEach((button) => {
    button.onclick = () => {
      const bots = ensureMeta().leaderboardBots;
      if (bots.length <= 1) return;
      bots.splice(Number(button.dataset.metaBotRemove), 1);
      dirty = true;
      render();
    };
  });
  const rankAdd = document.querySelector<HTMLButtonElement>('[data-meta-rank-add]');
  if (rankAdd)
    rankAdd.onclick = () => {
      const tiers = ensureMeta().rankTiers;
      if (tiers.length >= 16) return;
      const last = tiers.at(-1);
      tiers.push({
        id: `tier_${Date.now()}`,
        name: `Bậc ${tiers.length + 1}`,
        minPoints: (last?.minPoints ?? 0) + 200,
        color: '#38BDF8',
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-rank-remove]').forEach((button) => {
    button.onclick = () => {
      const tiers = ensureMeta().rankTiers;
      if (tiers.length <= 2) return;
      tiers.splice(Number(button.dataset.metaRankRemove), 1);
      if (tiers[0]) tiers[0].minPoints = 0;
      dirty = true;
      render();
    };
  });
  const milestoneAdd = document.querySelector<HTMLButtonElement>('[data-meta-milestone-add]');
  if (milestoneAdd)
    milestoneAdd.onclick = () => {
      const milestones = ensureMeta().events.milestones;
      if (milestones.length >= 12) return;
      const nextNum = milestones.length + 1;
      let id = `ev_m${nextNum}`;
      while (milestones.some((x) => x.id === id)) id = `ev_m_${Date.now()}_${nextNum}`;
      milestones.push({
        id,
        iconKey: 'coin',
        label: '100x',
        highlight: false,
        requiredWins: (milestones.at(-1)?.requiredWins ?? 0) + 2,
        reward: { gold: 100, gems: 0, xp: 80, cardCopies: 1 },
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-milestone-remove]').forEach((button) => {
    button.onclick = () => {
      const milestones = ensureMeta().events.milestones;
      if (milestones.length <= 1) return;
      milestones.splice(Number(button.dataset.metaMilestoneRemove), 1);
      dirty = true;
      render();
    };
  });
  const clanMsgAdd = document.querySelector<HTMLButtonElement>('[data-meta-clan-msg-add]');
  if (clanMsgAdd)
    clanMsgAdd.onclick = () => {
      const msgs = ensureMeta().clan.seedMessages;
      if (msgs.length >= 20) return;
      msgs.push({
        sender: 'Chiến Tướng',
        role: 'Thành Viên',
        text: 'Tin nhắn mới từ bang hội',
        color: '#4ADE80',
        timeLabel: 'Vừa xong',
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-clan-msg-remove]').forEach((button) => {
    button.onclick = () => {
      const msgs = ensureMeta().clan.seedMessages;
      if (msgs.length <= 1) return;
      msgs.splice(Number(button.dataset.metaClanMsgRemove), 1);
      dirty = true;
      render();
    };
  });
  const newsAdd = document.querySelector<HTMLButtonElement>('[data-meta-news-add]');
  if (newsAdd)
    newsAdd.onclick = () => {
      const news = ensureMeta().news;
      if (news.length >= 12) return;
      news.push({
        title: `Bản tin #${news.length + 1}`,
        body: 'Cập nhật nội dung mới cho Chiến Tướng Elyndra.',
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-news-remove]').forEach((button) => {
    button.onclick = () => {
      const news = ensureMeta().news;
      if (news.length <= 1) return;
      news.splice(Number(button.dataset.metaNewsRemove), 1);
      dirty = true;
      render();
    };
  });
  const dealAdd = document.querySelector<HTMLButtonElement>('[data-meta-deal-add]');
  if (dealAdd)
    dealAdd.onclick = () => {
      const deals = ensureMeta().forge.dailyDeals;
      if (deals.length >= 10) return;
      deals.push({ heroId: state.draft.heroes[0]?.id ?? 'solan', goldCost: 300, xpGain: 60 });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-deal-remove]').forEach((button) => {
    button.onclick = () => {
      const deals = ensureMeta().forge.dailyDeals;
      if (deals.length <= 1) return;
      deals.splice(Number(button.dataset.metaDealRemove), 1);
      dirty = true;
      render();
    };
  });
  const presetAdd = document.querySelector<HTMLButtonElement>('[data-meta-preset-add]');
  if (presetAdd)
    presetAdd.onclick = () => {
      const presets = ensureMeta().deckPresets;
      if (presets.length >= 10) return;
      const base = presets[0]?.cards ?? ensureMeta().arenaDecks.defaultPlayerDeck;
      presets.push({
        id: `preset_${Date.now()}`,
        name: `Bộ bài mới ${presets.length + 1}`,
        tag: 'Tùy chỉnh',
        color: '#F59E0B',
        cards: [...base],
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-preset-remove]').forEach((button) => {
    button.onclick = () => {
      const presets = ensureMeta().deckPresets;
      if (presets.length <= 1) return;
      presets.splice(Number(button.dataset.metaPresetRemove), 1);
      dirty = true;
      render();
    };
  });
  const questAdd = document.querySelector<HTMLButtonElement>('[data-meta-quest-add]');
  if (questAdd)
    questAdd.onclick = () => {
      const quests = ensureMeta().quests;
      if (quests.length >= 50) return;
      quests.push({
        id: `q_${Date.now()}`,
        category: 'daily',
        title: 'Nhiệm vụ mới',
        desc: 'Hoàn thành mục tiêu mới',
        iconGroup: 'stat',
        iconKey: 'sword',
        stat: 'matchesPlayed',
        target: 1,
        gold: 200,
        gems: 10,
        xp: 50,
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLButtonElement>('[data-meta-quest-remove]').forEach((button) => {
    button.onclick = () => {
      const quests = ensureMeta().quests;
      if (quests.length <= 1) return;
      quests.splice(Number(button.dataset.metaQuestRemove), 1);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-stage-phase-add]').forEach((button) => {
    button.onclick = () => {
      const stage = ensureMeta().campaign.stages[Number(button.dataset.stagePhaseAdd)];
      if (!stage || stage.phases.length >= 10) return;
      stage.phases.push({ atHpRatio: 0.5, kind: 'enrage', label: 'Phase mới' });
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-stage-phase-remove]').forEach((button) => {
    button.onclick = () => {
      const stage = ensureMeta().campaign.stages[Number(button.dataset.stagePhaseRemove)];
      if (!stage) return;
      stage.phases.splice(Number(button.dataset.index), 1);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-card-add]').forEach((button) => {
    button.onclick = () => {
      const path = button.dataset.cardAdd!;
      const select = document.querySelector<HTMLSelectElement>(`[data-card-pick="${path}"]`);
      const list = getPath(path);
      if (!select?.value || !Array.isArray(list)) return;
      list.push(select.value);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-card-remove]').forEach((button) => {
    button.onclick = () => {
      const path = button.dataset.cardRemove!;
      const list = getPath(path);
      if (!Array.isArray(list)) return;
      list.splice(Number(button.dataset.index), 1);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLSelectElement>('[data-vfx-spell]').forEach((el) => {
    el.onchange = () => {
      setPath(
        `vfx.spellSprites.${el.dataset.vfxSpell}`,
        el.value ? { assetId: el.value, columns: 8, rows: 1, fps: 12 } : undefined,
      );
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLSelectElement>('[data-vfx-event]').forEach((el) => {
    el.onchange = () => {
      setPath(
        `vfx.eventSprites.${el.dataset.vfxEvent}`,
        el.value ? { assetId: el.value, columns: 8, rows: 1, fps: 12 } : undefined,
      );
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLSelectElement>('[data-texture]').forEach((el) => {
    el.onchange = () => {
      setPath(
        `map.textures.${el.dataset.texture}`,
        el.value ? { assetId: el.value, repeat: 1, tint: '#ffffff' } : undefined,
      );
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLSelectElement>('[data-surface-map]').forEach((el) => {
    el.onchange = () => {
      setPath(`map.textures.${el.dataset.surfaceMap}.${el.dataset.channel}`, el.value || undefined);
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLSelectElement>('[data-sound]').forEach((el) => {
    el.onchange = () => {
      setPath(
        el.dataset.sound!,
        el.value ? { assetId: el.value, volume: 0.6, rate: 1, cooldownMs: 100 } : undefined,
      );
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLButtonElement>('[data-listen]').forEach((el) => {
    el.onclick = () => {
      const audio = document.querySelector<HTMLAudioElement>('#sound-preview')!;
      audio.src = `/api/assets/${el.dataset.listen}`;
      const binding = el.dataset
        .listenPath!.split('.')
        .reduce(
          (value: unknown, key) => (value as Record<string, unknown>)[key],
          state.draft,
        ) as import('../data/media').SoundBinding;
      const profile = upgradeAudio(state.draft.audio);
      const cue = el.dataset.listenPath!.split('.').at(-1)!;
      audio.volume = Math.max(
        0,
        Math.min(
          1,
          binding.volume *
            profile.master *
            (['click', 'win', 'lose'].includes(cue) ? profile.ui : profile.effects),
        ),
      );
      audio.playbackRate = binding.rate;
      audio.preservesPitch = false;
      audio.hidden = false;
      void task(() => audio.play());
    };
  });
  document.querySelectorAll<HTMLElement>('[data-archive]').forEach(
    (b) =>
      (b.onclick = () =>
        void task(async () => {
          await api('/api/admin/assets/archive', 'POST', {
            id: b.dataset.archive,
            archived: b.dataset.archived === '1',
          });
          await load();
          notice('Đã cập nhật trạng thái asset.');
        })),
  );
  document.querySelectorAll<HTMLInputElement>('[data-bool]').forEach(
    (el) =>
      (el.onchange = () => {
        setPath(el.dataset.bool!, el.checked);
        maybeMarkEnvCustom(el.dataset.bool!);
        syncAbilityJSON();
        markDirty();
      }),
  );
  const addEffect = $('#add-effect');
  if (addEffect)
    addEffect.onclick = () => {
      const effects = state.draft.abilities[hero].effects;
      if (effects.length >= 10) return;
      effects.push({
        kind: 'damage',
        amount: 25,
        targets: { group: 'nearEnemies' },
      });
      dirty = true;
      render();
    };
  const EFFECT_TEMPLATES: Record<string, AbilityEffect> = {
    single_damage: { kind: 'damage', amount: 100, targets: { group: 'nearEnemies', limit: 1 } },
    aoe_damage: { kind: 'damage', amount: 75, targets: { group: 'areaEnemies', radius: 3 } },
    aoe_stun: { kind: 'stun', amount: 0, duration: 1.2, targets: { group: 'areaEnemies', radius: 2.5 } },
    aoe_slow: { kind: 'slow', amount: 0.6, duration: 2.0, targets: { group: 'areaEnemies', radius: 3 } },
    ally_heal: {
      kind: 'heal',
      amount: 80,
      targets: { group: 'allies', radius: 5, limit: 3, woundedOnly: true, order: 'healthRatio' },
    },
    ally_shield: {
      kind: 'shield',
      amount: 80,
      cap: 160,
      targets: { group: 'allies', radius: 5, limit: 2, order: 'health' },
    },
  };
  document.querySelectorAll<HTMLButtonElement>('[data-effect-template]').forEach((b) => {
    b.onclick = () => {
      const effects = state.draft.abilities[hero].effects;
      const tpl = EFFECT_TEMPLATES[b.dataset.effectTemplate!];
      if (!tpl || effects.length >= 10) return;
      effects.push(structuredClone(tpl));
      dirty = true;
      render();
    };
  });
  document.querySelectorAll<HTMLElement>('[data-move-effect-up]').forEach(
    (b) =>
      (b.onclick = () => {
        const effects = state.draft.abilities[hero].effects;
        const idx = Number(b.dataset.moveEffectUp);
        if (idx <= 0 || idx >= effects.length) return;
        [effects[idx - 1], effects[idx]] = [effects[idx], effects[idx - 1]];
        dirty = true;
        render();
      }),
  );
  document.querySelectorAll<HTMLElement>('[data-move-effect-down]').forEach(
    (b) =>
      (b.onclick = () => {
        const effects = state.draft.abilities[hero].effects;
        const idx = Number(b.dataset.moveEffectDown);
        if (idx < 0 || idx >= effects.length - 1) return;
        [effects[idx], effects[idx + 1]] = [effects[idx + 1], effects[idx]];
        dirty = true;
        render();
      }),
  );
  document.querySelectorAll<HTMLElement>('[data-dup-effect]').forEach(
    (b) =>
      (b.onclick = () => {
        const effects = state.draft.abilities[hero].effects;
        const idx = Number(b.dataset.dupEffect);
        if (effects.length >= 10 || !effects[idx]) return;
        effects.splice(idx + 1, 0, structuredClone(effects[idx]));
        dirty = true;
        render();
      }),
  );
  document.querySelectorAll<HTMLElement>('[data-remove-effect]').forEach(
    (b) =>
      (b.onclick = () => {
        const effects = state.draft.abilities[hero].effects;
        if (effects.length <= 1) return;
        effects.splice(Number(b.dataset.removeEffect), 1);
        dirty = true;
        render();
      }),
  );
  document.querySelectorAll<HTMLElement>('[data-go]').forEach(
    (b) =>
      (b.onclick = () => {
        section = b.dataset.go!;
        render();
      }),
  );
  document.querySelectorAll<HTMLElement>('[data-hero]').forEach(
    (b) =>
      (b.onclick = () => {
        hero = b.dataset.hero!;
        render();
      }),
  );
  if ($('#asset-preview')) {
    const b =
      section === 'heroes'
        ? state.draft.models[hero]
        : selectedAsset
          ? { assetId: selectedAsset, height: 2.2, yaw: 0, clips: {} }
          : undefined;
    if (
      section === 'heroes' ||
      !selectedAsset ||
      state.assets.find((a) => a.id === selectedAsset)?.kind === 'model'
    )
      preview = new AssetPreview($('#asset-preview'));
    if (b && preview) void task(() => preview!.show(structuredClone(b)));
  }
  const model = document.querySelector<HTMLSelectElement>('#model-binding');
  if (model)
    model.onchange = () => {
      if (model.value) state.draft.models[hero] = { assetId: model.value, height: 2.2, yaw: 0, clips: {} };
      else delete state.draft.models[hero];
      dirty = true;
      render();
    };
  const animation = document.querySelector<HTMLSelectElement>('#animation-binding');
  if (animation)
    animation.onchange = () => {
      const b = state.draft.models[hero];
      if (!b) return;
      b.animationAssetId = animation.value || undefined;
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLElement>('[data-inspect]').forEach(
    (b) =>
      (b.onclick = () => {
        selectedAsset = b.dataset.inspect!;
        render();
      }),
  );
  const inspect = document.querySelector<HTMLSelectElement>('#inspect-asset');
  if (inspect)
    inspect.onchange = () => {
      selectedAsset = inspect.value;
      render();
    };
  if (selectedAsset && section === 'assets') {
    const a = state.assets.find((a) => a.id === selectedAsset);
    if (a) {
      if (a.kind === 'audio') {
        $('#asset-preview').innerHTML = `<audio controls src="/api/assets/${a.id}"></audio>`;
      } else if (a.kind === 'image') {
        $('#asset-preview').innerHTML =
          `<img class="texture-preview" src="/api/assets/${a.id}" alt="${esc(a.name)}">`;
      }
      $('#inspect-clip').innerHTML = (a.metadata.clips || [])
        .map((c) => `<option>${esc(c)}</option>`)
        .join('');
      $('#inspect-clip').onchange = (e) => preview?.clip((e.target as HTMLSelectElement).value);
      $('#asset-info').textContent = `${a.metadata.author} · ${a.metadata.license}`;
    }
  }
  const upload = document.querySelector<HTMLFormElement>('#upload-form');
  if (upload)
    upload.onsubmit = (e) => {
      e.preventDefault();
      void task(async () => {
        const file = document.querySelector<HTMLInputElement>('#asset-file')!.files?.[0];
        if (!file) return;
        if (file.size > 30 * 1024 * 1024) throw new Error('File tối đa 30 MB.');
        const form = new FormData(upload),
          metadata = {
            name: form.get('name'),
            author: form.get('author'),
            sourceUrl: form.get('sourceUrl'),
            license: form.get('license'),
            rightsConfirmed: true,
          };
        const progress = document.querySelector<HTMLProgressElement>('#upload-progress')!;
        progress.hidden = false;
        const response = await fetch('/api/admin/assets', {
          method: 'POST',
          headers: {
            'X-Kora-Request': '1',
            'X-Asset-Metadata': encodeURIComponent(JSON.stringify(metadata)),
          },
          body: file,
        });
        const result = await response.json();
        if (!response.ok) throw new Error(result.error);
        selectedAsset = result.id;
        await load();
        notice(
          result.storageSync === 'pending'
            ? 'Đã lưu local; đồng bộ PostgreSQL/storage đang chờ. Dùng assets:sync để thử lại.'
            : 'Upload hoàn tất. Chọn asset để xem clip và gán vào tướng/map.',
        );
      });
    };
  const addProp = $('#add-prop');
  if (addProp)
    addProp.onclick = () => {
      const id = (document.querySelector('#prop-asset') as HTMLSelectElement).value;
      if (!id) return;
      state.draft.map.props.push({ assetId: id, x: 0, z: -8, scale: 1, yaw: 0 });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLElement>('[data-remove-prop]').forEach(
    (b) =>
      (b.onclick = () => {
        state.draft.map.props.splice(Number(b.dataset.removeProp), 1);
        dirty = true;
        render();
      }),
  );
  const addItem = $('#add-item');
  if (addItem)
    addItem.onclick = () => {
      state.draft.items.push({
        id: `item-${Date.now()}`,
        name: 'Mảnh Aether',
        price: 40,
        heroId: 'solan',
        copies: 2,
      });
      dirty = true;
      render();
    };
  document.querySelectorAll<HTMLElement>('[data-remove-item]').forEach(
    (b) =>
      (b.onclick = () => {
        state.draft.items.splice(Number(b.dataset.removeItem), 1);
        dirty = true;
        render();
      }),
  );
  const wallet = document.querySelector<HTMLFormElement>('#wallet-form');
  if (wallet)
    wallet.onsubmit = (e) => {
      e.preventDefault();
      void task(async () => {
        const form = new FormData(wallet);
        await api('/api/admin/wallet', 'POST', {
          player: form.get('player'),
          delta: Number(form.get('delta')),
          reason: form.get('reason'),
        });
        await load();
        notice('Đã ghi giao dịch và audit log.');
      });
    };
  document.querySelectorAll<HTMLElement>('[data-restore]').forEach(
    (b) =>
      (b.onclick = () =>
        void task(async () => {
          await api('/api/admin/restore', 'POST', {
            revision: Number(b.dataset.restore),
            version: state.version,
          });
          await load();
          notice('Đã khôi phục vào bản nháp.');
        })),
  );
}
function login() {
  preview?.dispose();
  root.innerHTML = `<div class="login"><div class="login-art"><span>◈</span><h1>KORA WAR</h1><p>CONTENT STUDIO</p></div><form id="login-form"><span class="eyebrow">LOCAL WORKSPACE</span><h2>Chào mừng trở lại.</h2><p class="muted">Đăng nhập để quản lý thế giới Kora War.</p><label>Tài khoản<input value="admin" readonly autocomplete="username"></label><label>Mật khẩu<input name="password" type="password" required autocomplete="current-password"></label><button class="gold">Đăng nhập →</button><p id="login-error" role="alert"></p><small class="muted">Thông tin khởi tạo nằm trong .data/admin-setup.txt</small></form></div>`;
  document.querySelector<HTMLFormElement>('#login-form')!.onsubmit = (e) => {
    e.preventDefault();
    const password = new FormData(e.currentTarget as HTMLFormElement).get('password');
    void api('/api/admin/login', 'POST', { password })
      .then(load)
      .catch((e) => {
        $('#login-error').textContent = e.message;
      });
  };
}
void load().catch(login);
window.addEventListener('beforeunload', (e) => {
  if (dirty) {
    e.preventDefault();
  }
});
if (import.meta.hot) import.meta.hot.dispose(() => preview?.dispose());
