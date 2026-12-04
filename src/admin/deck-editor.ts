import type { ContentConfig } from '../data/content';
import { defaultGameplay } from '../data/gameplay';
import { deckError } from '../data/gameplay/deck';
import { SPELLS, isSpell } from '../data/spells';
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

/** Renders visual card chips, card picker, inline validation badge, and comma-separated textarea. */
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
    <textarea data-card-list="${esc(path)}" rows="2">${esc(cards.join(', '))}</textarea>
    <small class="muted">ID thẻ cách nhau bằng dấu phẩy. ${arenaMode ? 'Luật Arena: tối đa 3 bản sao tướng, 1 bản sao phép.' : 'Theo đúng số thẻ và giới hạn bản sao.'}</small>
  </div>`;
}
