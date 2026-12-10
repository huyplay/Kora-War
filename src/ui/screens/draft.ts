import type { DraftView } from '../../core/draft';
import { ORIGINS, ROLES, type Hero } from '../../data/index';
import type { ArenaConfig } from '../../data/gameplay';
import { $, escapeHTML } from '../dom';
import { closeModal, modal } from '../modal';

export interface DraftUiController {
  update(view: DraftView, secondsLeft?: number): void;
  close(): void;
}

export function openDraftScreen(options: {
  heroes: Hero[];
  portraits: Record<string, string>;
  arena: ArenaConfig;
  title: string;
  onBan: (heroIds: string[]) => void | Promise<void>;
  onPick: (heroId: string) => void | Promise<void>;
  onCancel: () => void;
}): DraftUiController {
  const { heroes, portraits, arena, title } = options;
  const heroMap = Object.fromEntries(heroes.map((h) => [h.id, h]));
  let selectedBans: string[] = [];
  let inspected = heroes[0]?.id ?? 'solan';
  let currentView: DraftView | undefined;

  modal(
    `<div class="draft-screen">
      <div class="draft-header">
        <div>
          <span class="eyebrow">CẤM & CHỌN · LIÊN QUÂN × TFT</span>
          <h2 id="draft-phase-title">${escapeHTML(title)}</h2>
        </div>
        <div class="draft-status-pill">
          <strong id="draft-turn-label">Đang chuẩn bị…</strong>
          <span id="draft-timer">—</span>
        </div>
        <button class="secondary" id="draft-leave">Rời phòng</button>
      </div>
      <div class="draft-body">
        <aside class="draft-side ally">
          <h3>ĐỘI BẠN</h3>
          <div class="draft-bans-row" id="draft-bans-0"></div>
          <div class="draft-picks-list" id="draft-picks-0"></div>
          <div class="draft-synergy-preview" id="draft-traits-0"></div>
        </aside>
        <section class="draft-pool" id="draft-pool" aria-label="Danh sách 20 tướng"></section>
        <aside class="draft-side enemy">
          <h3>ĐỐI THỦ</h3>
          <div class="draft-bans-row" id="draft-bans-1"></div>
          <div class="draft-picks-list" id="draft-picks-1"></div>
        </aside>
      </div>
      <div class="draft-footer">
        <div id="draft-inspect"></div>
        <div class="draft-actions">
          <button class="primary" id="draft-confirm" disabled>Xác nhận</button>
        </div>
      </div>
    </div>`,
    true,
  );

  $('#draft-leave').onclick = () => {
    closeModal();
    options.onCancel();
  };

  const renderSlot = (id: string | undefined, hidden = false) => {
    if (!id) return `<div class="draft-slot empty">${hidden ? '?' : '·'}</div>`;
    const h = heroMap[id];
    return `<div class="draft-slot filled" style="--hero-color:${ORIGINS[h.origin].color}"><img src="${portraits[id]}" alt="${escapeHTML(h.name)}"/><span>${escapeHTML(h.name)}</span></div>`;
  };

  const update = (view: DraftView, secondsLeft?: number) => {
    currentView = view;
    const isBan = view.phase === 'ban';
    const isPick = view.phase === 'pick';
    const myTurn = (isBan && !view.banSubmitted[0]) || (isPick && view.currentSide === 0);

    $('#draft-phase-title').textContent = isBan
      ? `Pha Cấm Tướng (tối đa ${arena.draft.bans})`
      : isPick
        ? `Pha Chọn Tướng · Lượt ${view.turn + 1}/${view.order.length}`
        : 'Đội hình đã khóa — Đang vào trận…';
    $('#draft-turn-label').textContent = isBan
      ? view.banSubmitted[0]
        ? 'Đã khóa cấm · chờ đối thủ'
        : 'Chọn tướng muốn cấm'
      : isPick
        ? view.currentSide === 0
          ? 'Lượt bạn chọn'
          : 'Lượt đối thủ'
        : 'Hoàn tất';
    $('#draft-timer').textContent = secondsLeft !== undefined ? `${Math.max(0, Math.ceil(secondsLeft))}s` : 'Tự do';

    for (const side of [0, 1] as const) {
      const bans = Array.from({ length: arena.draft.bans }, (_, i) =>
        renderSlot(view.bans[side][i], isBan && side === 1 && !view.bans[1][i]),
      ).join('');
      $(`#draft-bans-${side}`).innerHTML = `<small>Cấm</small>${bans}`;
      const picks = Array.from({ length: arena.draft.picks }, (_, i) =>
        renderSlot(view.picks[side][i]),
      ).join('');
      $(`#draft-picks-${side}`).innerHTML = picks;
    }

    const traitCounts: Record<string, number> = {};
    for (const id of view.picks[0]) {
      const h = heroMap[id];
      if (!h) continue;
      traitCounts[h.origin] = (traitCounts[h.origin] || 0) + 1;
      traitCounts[h.role] = (traitCounts[h.role] || 0) + 1;
    }
    $('#draft-traits-0').innerHTML =
      Object.entries(traitCounts)
        .sort((a, b) => b[1] - a[1])
        .map(([id, n]) => {
          const t = ({ ...ORIGINS, ...ROLES } as Record<string, { name: string; icon: string }>)[id];
          return `<span class="draft-trait-chip">${t.icon} ${t.name} <b>${n}</b></span>`;
        })
        .join('') || '<small>Chọn tướng để ghép tộc/hệ</small>';

    const bannedSet = new Set([...view.bans[0], ...view.bans[1]]);
    const pickedSet = new Set([...view.picks[0], ...view.picks[1]]);
    $('#draft-pool').innerHTML = heroes
      .map((h) => {
        const isBanned = bannedSet.has(h.id);
        const isPicked = pickedSet.has(h.id);
        const isSelectedBan = isBan && selectedBans.includes(h.id);
        const isInspected = inspected === h.id;
        return `<button class="draft-hero ${isBanned ? 'banned' : ''} ${isPicked ? 'picked' : ''} ${isSelectedBan ? 'ban-mark' : ''} ${isInspected ? 'inspected' : ''}" data-draft-hero="${h.id}" style="--hero-color:${ORIGINS[h.origin].color}" aria-label="${escapeHTML(h.name)}, ${h.cost} mana">
          <img src="${portraits[h.id]}" alt="${escapeHTML(h.name)}" draggable="false"/>
          <span class="dh-cost">${h.cost}</span>
          <span class="dh-traits">${ORIGINS[h.origin].icon}${ROLES[h.role].icon}</span>
          <span class="dh-name">${escapeHTML(h.name)}</span>
          ${isBanned ? '<em class="dh-tag ban">CẤM</em>' : isPicked ? '<em class="dh-tag pick">ĐÃ CHỌN</em>' : isSelectedBan ? '<em class="dh-tag ban">CHỌN CẤM</em>' : ''}
        </button>`;
      })
      .join('');

    const h = heroMap[inspected];
    if (h) {
      $('#draft-inspect').innerHTML =
        `<strong>${escapeHTML(h.name)} · ${ORIGINS[h.origin].name} / ${ROLES[h.role].name} (${h.cost} ◆)</strong><span>♥ ${h.hp} · ⚔ ${h.attack} · ${escapeHTML(h.ability)}: ${escapeHTML(h.description)}</span>`;
    }

    const confirm = $<HTMLButtonElement>('#draft-confirm');
    if (isBan) {
      confirm.textContent = view.banSubmitted[0]
        ? 'Đã khóa cấm'
        : `Khóa cấm (${selectedBans.length}/${arena.draft.bans})`;
      confirm.disabled = !myTurn;
      confirm.onclick = () => {
        if (!currentView || currentView.phase !== 'ban' || currentView.banSubmitted[0]) return;
        void options.onBan(selectedBans.slice());
      };
    } else if (isPick) {
      const canPickHero =
        myTurn && !!inspected && !bannedSet.has(inspected) && !pickedSet.has(inspected);
      confirm.textContent = myTurn ? `Chọn ${heroMap[inspected]?.name ?? ''}` : 'Chờ đối thủ chọn…';
      confirm.disabled = !canPickHero;
      confirm.onclick = () => {
        if (!canPickHero) return;
        void options.onPick(inspected);
      };
    } else {
      confirm.textContent = 'Đang vào trận…';
      confirm.disabled = true;
    }

    document.querySelectorAll<HTMLButtonElement>('[data-draft-hero]').forEach((btn) => {
      btn.onclick = () => {
        const id = btn.dataset.draftHero!;
        inspected = id;
        if (isBan && !view.banSubmitted[0]) {
          if (selectedBans.includes(id)) selectedBans = selectedBans.filter((x) => x !== id);
          else if (selectedBans.length < arena.draft.bans) selectedBans.push(id);
          else {
            selectedBans = [...selectedBans.slice(1), id];
          }
        }
        update(currentView!, secondsLeft);
      };
    });
  };

  return { update, close: closeModal };
}

