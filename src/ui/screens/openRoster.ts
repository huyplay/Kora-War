import { ORIGINS, ROLES, traits } from '../../data/index';
import { cardDeckError } from '../../data/card-decks';
import { arenaDeckError, defaultArena } from '../../data/gameplay';
import { isSpell, type SpellId } from '../../data/spells';
import { $, escapeHTML } from '../dom';
import { icon } from '../icons';
import { closeModal, modal } from '../modal';
import { spellCard } from '../spell-card';
import type { ScreenContext } from '../screen-context';

export function openRoster(ctx: ScreenContext, focusId = ctx.cards[0]) {
  if (ctx.mode === 'battle') {
    ctx.toast('Bộ bài được khóa trong trận.');
    return;
  }
  const config = ctx.gameplay,
    rules = config.deck,
    arena = config.arena ?? defaultArena(),
    SPELLS = config.spells;
  let arenaMode = true;
  let draft = (arenaMode ? ctx.arenaCards : ctx.cards).slice(),
    inspected = focusId || draft[0];
  const tile = (id: string, i: number) =>
    isSpell(id) ? spellCard(id, i, true, SPELLS) : ctx.card(ctx.heroMap[id], i, true);
  const catalog = [
    ...ctx.heroes.map((hero) => hero.id),
    ...Object.keys(SPELLS).filter((id) => SPELLS[id as SpellId].enabled),
  ];
  const limitFor = (id: string) =>
    arenaMode ? (isSpell(id) ? arena.spellCopies : arena.heroCopies) : rules.maxCopies;

  modal(
    `<div class="modal-top"><div><span class="eyebrow">BỘ BÀI ELYNDRA</span><h2>Xây bộ bài ${rules.size} thẻ</h2><div class="roster-tabs"><button class="roster-tab active" data-roster-tab="arena">Arena v2 (tối đa ${arena.heroCopies} bản/tướng)</button><button class="roster-tab" data-roster-tab="classic">Cổ điển (${rules.maxCopies} bản/thẻ)</button></div></div><button class="icon-button" id="roster-close" aria-label="Đóng đội hình">${icon('close')}</button></div><div class="deck-builder"><div class="deck-builder-title"><strong id="draft-count"></strong><span id="draft-traits"></span></div><div id="deck-slots" class="deck-slots" style="--deck-columns:${Math.min(7, Math.ceil(rules.size / 2))}"></div><div class="collection-title"><strong>Bộ sưu tập</strong><span>${ctx.heroes.length} tướng · ${catalog.length - ctx.heroes.length} phép</span></div><div id="roster-grid" class="card-collection">${catalog.map(tile).join('')}</div><div id="hero-detail" class="deck-detail"></div><div class="roster-footer"><p id="deck-error" role="status"></p><button class="primary" id="save-deck">Lưu bộ bài</button></div></div>`,
    true,
  );

  const refresh = () => {
    $('#deck-slots').innerHTML = Array.from({ length: rules.size }, (_, i) =>
      draft[i]
        ? `<div class="deck-slot">${tile(draft[i], i)}<button class="remove-card" data-remove="${i}" aria-label="Bỏ ${escapeHTML(isSpell(draft[i]) ? SPELLS[draft[i] as keyof typeof SPELLS].name : ctx.heroMap[draft[i]].name)} khỏi deck">×</button></div>`
        : `<div class="deck-slot empty-slot"><span>${i + 1}</span></div>`,
    ).join('');
    const uniqueHeroes = [...new Set(draft.filter((id) => !isSpell(id)))],
      active = Object.entries(traits(uniqueHeroes))
        .filter(([id, n]) => n >= config.synergies[id as keyof typeof config.synergies].required)
        .map(([id]) => (({ ...ORIGINS, ...ROLES }) as Record<string, { name: string }>)[id].name);
    $('#draft-count').textContent =
      `${draft.length} / ${rules.size} THẺ · ${uniqueHeroes.length} tướng · ${draft.filter(isSpell).length} phép`;
    $('#draft-traits').textContent = arenaMode ? `Sẵn sàng nâng sao · ${active.join(' · ')}` : active.join(' · ');
    const error = arenaMode ? arenaDeckError(draft, config) : cardDeckError(draft, config);
    $('#deck-error').textContent = error ?? 'Bộ bài sẵn sàng';
    $('#save-deck').toggleAttribute('disabled', !!error);

    const info = isSpell(inspected) ? SPELLS[inspected] : ctx.heroMap[inspected];
    const count = draft.filter((id) => id === inspected).length;
    const limit = limitFor(inspected);
    $('#hero-detail').innerHTML =
      `<div><strong>${escapeHTML(info.name)} <small>(${count}/${limit} bản)</small></strong><span>${info.cost} ◆ · ${escapeHTML(info.description)}</span></div><div class="detail-actions">${count > 0 ? '<button id="remove-one" class="secondary">− Bỏ</button>' : ''}<button id="add-one" class="secondary" ${count >= limit ? 'disabled' : ''}>+ Thêm (${count}/${limit})</button></div>`;
    $('#add-one').onclick = () => {
      if (count >= limit) return;
      if (draft.length >= rules.size) {
        ctx.toast(`Deck đã đủ ${rules.size} thẻ. Bỏ một thẻ trước khi thêm.`);
        return;
      }
      draft.push(inspected);
      refresh();
    };
    const removeBtn = document.querySelector<HTMLButtonElement>('#remove-one');
    if (removeBtn) {
      removeBtn.onclick = () => {
        const idx = draft.lastIndexOf(inspected);
        if (idx >= 0) draft.splice(idx, 1);
        refresh();
      };
    }

    document.querySelectorAll<HTMLElement>('#roster-grid .hero-card').forEach((button) => {
      const id = button.dataset.hero!;
      const copies = draft.filter((c) => c === id).length;
      button.classList.toggle('in-deck', copies > 0);
      button.setAttribute('aria-pressed', String(copies > 0));
      const badge = button.querySelector('.checkmark');
      if (badge) badge.textContent = arenaMode && copies > 0 ? `×${copies}` : '✓';
    });
    document.querySelectorAll<HTMLElement>('[data-remove]').forEach(
      (button) =>
        (button.onclick = () => {
          draft.splice(Number(button.dataset.remove), 1);
          refresh();
        }),
    );
    document.querySelectorAll<HTMLElement>('#deck-slots .hero-card').forEach(
      (button) =>
        (button.onclick = () => {
          inspected = button.dataset.hero!;
          refresh();
        }),
    );
    document.querySelectorAll<HTMLElement>('[data-roster-tab]').forEach((tab) => {
      tab.classList.toggle('active', (tab.dataset.rosterTab === 'arena') === arenaMode);
    });
  };

  document.querySelectorAll<HTMLElement>('[data-roster-tab]').forEach((tab) => {
    tab.onclick = () => {
      const next = tab.dataset.rosterTab === 'arena';
      if (next === arenaMode) return;
      arenaMode = next;
      draft = (arenaMode ? ctx.arenaCards : ctx.cards).slice();
      refresh();
    };
  });
  document.querySelectorAll<HTMLElement>('#roster-grid .hero-card').forEach(
    (button) =>
      (button.onclick = () => {
        inspected = button.dataset.hero!;
        refresh();
      }),
  );
  $('#save-deck').onclick = () => {
    if (arenaMode) {
      if (arenaDeckError(draft, config)) return;
      ctx.arenaCards = draft.slice();
    } else {
      if (cardDeckError(draft, config)) return;
      ctx.cards = draft.slice();
      ctx.deck = [...new Set(draft.filter((id) => !isSpell(id)))];
      ctx.spells = [...new Set(draft.filter(isSpell))];
    }
    ctx.persist();
    ctx.preview();
    ctx.renderDeck();
    closeModal();
    ctx.toast(`Đã lưu bộ bài ${arenaMode ? 'Arena v2' : 'Cổ điển'} (${rules.size} thẻ).`);
  };
  $('#roster-close').onclick = closeModal;
  refresh();
}
