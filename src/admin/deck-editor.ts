import type { ContentConfig } from '../data/content';
import { defaultGameplay } from '../data/gameplay';
import { deckError } from '../data/gameplay/deck';
import { ORIGIN_IDS, ROLE_IDS, metaOf } from '../data/meta';
import { SPELLS, isSpell } from '../data/spells';
import { ORIGINS, ROLES } from '../data/traits';
import { esc } from './html';

export interface DeckSummary {
  count: number;
  targetSize: number;
  avgMana: number;
  error: string | null;
}

/** Computes card count, average mana cost, and validity for a deck array. */
export function summarizeDeck(
  cards: string[],
  c: ContentConfig,
  arenaMode: boolean,
): DeckSummary {
  const baseGameplay = c.gameplay ?? defaultGameplay();
  const effectiveGameplay = arenaMode ? { ...baseGameplay, deck: defaultGameplay().deck } : baseGameplay;
  const heroCost = new Map(c.heroes.map((h) => [h.id, h.cost]));
  let totalCost = 0;
  let known = 0;
  for (const id of cards) {
    if (heroCost.has(id)) {
      totalCost += heroCost.get(id)!;
      known++;
    } else if (isSpell(id)) {
      totalCost += effectiveGameplay.spells[id]?.cost ?? SPELLS[id].cost;
      known++;
    }
  }
  return {
    count: cards.length,
    targetSize: effectiveGameplay.deck.size,
    avgMana: known > 0 ? totalCost / known : 0,
    error: deckError(cards, effectiveGameplay, arenaMode),
  };
}

export function formatDeckBadgeText(summary: DeckSummary): string {
  const base = `${summary.count}/${summary.targetSize} thẻ · Mana TB ${summary.avgMana.toFixed(1)}`;
  return summary.error ? `${base} · ⚠ ${summary.error}` : `${base} · Hợp lệ ✓`;
}

/** Renders grouped `Card ×N` stack pills preserving first-appearance order. */
export function renderDeckStacksHtml(cards: string[], c: ContentConfig): string {
  if (!cards.length) return '<span class="muted">Chưa có thẻ trong danh sách</span>';
  const counts = new Map<string, number>();
  for (const id of cards) {
    counts.set(id, (counts.get(id) ?? 0) + 1);
  }
  const heroById = new Map(c.heroes.map((h) => [h.id, h]));
  return Array.from(counts.entries())
    .map(([id, count]) => {
      const hero = heroById.get(id);
      const spell = isSpell(id) ? SPELLS[id] : undefined;
      const name = hero?.name ?? spell?.name ?? id;
      const icon = spell ? spell.icon : hero ? ORIGINS[hero.origin]?.icon ?? '♜' : '•';
      const kindClass = spell ? 'is-spell' : hero ? 'is-hero' : 'is-unknown';
      return `<span class="deck-stack-pill ${kindClass}" data-stack-card="${esc(id)}"><i>${esc(icon)}</i><b>${esc(name)}</b> <em class="stack-mult">×${count}</em></span>`;
    })
    .join('');
}

/** Renders live Origin & Role synergy activation badges (e.g. `☀ Bình Minh 2`, `⚔ Tiên Phong 2`). */
export function renderDeckSynergiesHtml(
  cards: string[],
  c: ContentConfig,
  arenaMode: boolean,
): string {
  const g = c.gameplay ?? defaultGameplay();
  const traits = metaOf(c).traits;
  const heroById = new Map(c.heroes.map((h) => [h.id, h]));
  const seen = new Set<string>();
  const originCounts = new Map<string, number>();
  const roleCounts = new Map<string, number>();

  for (const id of cards) {
    if (seen.has(id)) continue;
    const h = heroById.get(id);
    if (!h) continue;
    seen.add(id);
    originCounts.set(h.origin, (originCounts.get(h.origin) ?? 0) + 1);
    roleCounts.set(h.role, (roleCounts.get(h.role) ?? 0) + 1);
  }

  const badges: string[] = [];
  const resolveThreshold = (traitId: keyof typeof g.synergies, count: number): number | null => {
    if (arenaMode && g.arena?.tiers?.[traitId]) {
      const tiers = g.arena.tiers[traitId];
      let matched: number | null = null;
      for (const tier of tiers) {
        if (count >= tier.required) matched = tier.required;
      }
      return matched;
    }
    const req = g.synergies[traitId]?.required ?? 2;
    return count >= req ? req : null;
  };

  for (const oid of ORIGIN_IDS) {
    const count = originCounts.get(oid) ?? 0;
    const tier = resolveThreshold(oid, count);
    if (tier !== null) {
      const display = traits.origins[oid];
      const name = display?.name || ORIGINS[oid].name;
      const color = display?.color || ORIGINS[oid].color;
      badges.push(
        `<span class="synergy-pill active" data-synergy-badge="${esc(oid)}" style="--syn-color:${esc(color)}">${esc(ORIGINS[oid].icon)} ${esc(name)} ${tier}</span>`,
      );
    }
  }
  for (const rid of ROLE_IDS) {
    const count = roleCounts.get(rid) ?? 0;
    const tier = resolveThreshold(rid, count);
    if (tier !== null) {
      const display = traits.roles[rid];
      const name = display?.name || ROLES[rid].name;
      const color = display?.color || '#38BDF8';
      badges.push(
        `<span class="synergy-pill active" data-synergy-badge="${esc(rid)}" style="--syn-color:${esc(color)}">${esc(ROLES[rid].icon)} ${esc(name)} ${tier}</span>`,
      );
    }
  }

  return badges.length
    ? badges.join('')
    : '<span class="muted">Chưa kích hoạt mốc Tộc/Hệ</span>';
}

/** Renders grouped stack pills, live synergy activation badges, card chips, card picker, and collapsed quick ID textarea. */
export function deckCardsEditor(
  path: string,
  title: string,
  cards: string[],
  c: ContentConfig,
  arenaMode: boolean,
): string {
  const heroOptions = Object.fromEntries(c.heroes.map((h) => [h.id, `${h.name} (${h.id})`]));
  const spellOptions = Object.fromEntries(Object.values(SPELLS).map((s) => [s.id, `${s.name} (${s.id})`]));
  const cardNames: Record<string, string> = {
    ...Object.fromEntries(c.heroes.map((h) => [h.id, h.name])),
    ...Object.fromEntries(Object.values(SPELLS).map((s) => [s.id, s.name])),
  };
  const allOptions = { ...heroOptions, ...spellOptions };
  const summary = summarizeDeck(cards, c, arenaMode);
  const badgeText = formatDeckBadgeText(summary);

  return `<div class="deck-cards-editor">
    <div class="section-title"><label>${esc(title)}</label><span class="deck-badge ${summary.error ? 'invalid' : 'valid'}" data-deck-status="${esc(path)}" data-deck-arena="${arenaMode ? '1' : '0'}">${esc(badgeText)}</span></div>
    <div class="deck-overview-bar">
      <div class="deck-stacks" data-deck-stacks="${esc(path)}">${renderDeckStacksHtml(cards, c)}</div>
      <div class="deck-synergies" data-deck-synergies="${esc(path)}">${renderDeckSynergiesHtml(cards, c, arenaMode)}</div>
    </div>
    <div class="card-chips">${cards
      .map(
        (id, idx) =>
          `<span class="card-chip"><span>${esc(cardNames[id] ?? id)}</span><button type="button" data-card-remove="${esc(path)}" data-index="${idx}" aria-label="Bỏ ${esc(id)}">×</button></span>`,
      )
      .join('')}</div>
    <div class="card-picker">
      <select data-card-pick="${esc(path)}">${Object.entries(allOptions)
        .map(([id, label]) => `<option value="${esc(id)}">${esc(label)}</option>`)
        .join('')}</select>
      <button type="button" data-card-add="${esc(path)}">+ Thêm thẻ</button>
    </div>
    <details class="muted-details">
      <summary>Nhập/xuất danh sách ID nhanh</summary>
      <textarea data-card-list="${esc(path)}" rows="2">${esc(cards.join(', '))}</textarea>
      <small class="muted">ID thẻ cách nhau bằng dấu phẩy. ${arenaMode ? 'Luật Arena: tối đa 3 bản sao tướng, 1 bản sao phép.' : 'Theo đúng số thẻ và giới hạn bản sao.'}</small>
    </details>
  </div>`;
}
