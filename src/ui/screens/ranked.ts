import { rankBadge } from '../../data/ranked';
import type { SpellId } from '../../data/spells';
import { api } from '../../services/api';
import type { PvpSession } from '../../services/pvp-session';
import { $, escapeHTML } from '../dom';
import { closeModal, modal } from '../modal';
import type { AccountInfo } from './account';

interface LeaderboardRow {
  rank: number;
  username: string;
  mmr: number;
  wins: number;
  losses: number;
  tier: string;
}

export function openRankedModal(
  account: AccountInfo,
  pvp: PvpSession,
  spells: SpellId[],
  onNeedLogin: () => void,
  onToast: (msg: string) => void,
) {
  if (!account.loggedIn || !account.rating) {
    onToast('Đăng nhập tài khoản để tham gia đấu xếp hạng.');
    onNeedLogin();
    return;
  }
  const badge = rankBadge(account.rating.mmr);
  let searching = false;
  let pollTimer: number | undefined;

  const stopPolling = () => {
    if (pollTimer !== undefined) {
      clearTimeout(pollTimer);
      pollTimer = undefined;
    }
  };

  modal(
    `<div class="modal-content centered">
      <span class="eyebrow">ĐẤU TRƯỜNG XẾP HẠNG · ARENA v2 BAN/PICK</span>
      <h2>Mùa ${account.rating.season}</h2>
      <div class="rank-badge">${badge.icon} ${escapeHTML(account.rating.tier)} · ${account.rating.mmr} MMR (${account.rating.wins}W - ${account.rating.losses}L)</div>
      <p id="ranked-status" role="status">Sẵn sàng tìm đối thủ xứng tầm.</p>
      <div class="modal-actions">
        <button class="primary" id="ranked-queue">Tìm trận xếp hạng</button>
        <button class="secondary" id="ranked-close">Đóng</button>
      </div>
      <div id="leaderboard-wrap"><p>Đang tải bảng xếp hạng…</p></div>
    </div>`,
  );

  void api<{ entries: LeaderboardRow[] }>('/api/ranked/leaderboard')
    .then((res) => {
      const wrap = document.querySelector('#leaderboard-wrap');
      if (!wrap) return;
      if (!res.entries.length) {
        wrap.innerHTML = '<p>Chưa có trận xếp hạng nào được ghi nhận.</p>';
        return;
      }
      wrap.innerHTML = `<table class="leaderboard-table"><thead><tr><th>#</th><th>Người chơi</th><th>Bậc</th><th>MMR</th><th>W/L</th></tr></thead><tbody>${res.entries
        .slice(0, 15)
        .map(
          (row) =>
            `<tr><td>${row.rank}</td><td>${escapeHTML(row.username)}</td><td>${escapeHTML(row.tier)}</td><td>${row.mmr}</td><td>${row.wins}/${row.losses}</td></tr>`,
        )
        .join('')}</tbody></table>`;
    })
    .catch(() => {
      const wrap = document.querySelector('#leaderboard-wrap');
      if (wrap) wrap.innerHTML = '';
    });

  const pollStatus = async () => {
    if (!searching) return;
    try {
      const st = await api<{ state: 'idle' | 'searching' | 'matched'; code?: string; waited: number }>(
        '/api/ranked/status',
      );
      if (st.state === 'matched' && st.code) {
        searching = false;
        stopPolling();
        closeModal();
        await pvp.attach(st.code);
        return;
      }
      if (st.state === 'searching') {
        const el = document.querySelector('#ranked-status');
        if (el) el.textContent = `Đang tìm đối thủ… (${st.waited}s)`;
        pollTimer = window.setTimeout(() => void pollStatus(), 1000);
        return;
      }
      searching = false;
    } catch (err) {
      searching = false;
      const el = document.querySelector('#ranked-status');
      if (el) el.textContent = err instanceof Error ? err.message : String(err);
    }
  };

  $('#ranked-close').onclick = () => {
    stopPolling();
    if (searching) void api('/api/ranked/cancel', 'POST', {}).catch(() => {});
    closeModal();
  };

  $('#ranked-queue').onclick = async () => {
    const btn = $<HTMLButtonElement>('#ranked-queue');
    if (searching) {
      searching = false;
      stopPolling();
      await api('/api/ranked/cancel', 'POST', {});
      btn.textContent = 'Tìm trận xếp hạng';
      $('#ranked-status').textContent = 'Đã hủy tìm trận.';
      return;
    }
    try {
      searching = true;
      btn.textContent = 'Hủy tìm trận';
      $('#ranked-status').textContent = 'Đang tìm đối thủ… (0s)';
      const st = await api<{ state: 'idle' | 'searching' | 'matched'; code?: string; waited: number }>(
        '/api/ranked/queue',
        'POST',
        { spells },
      );
      if (st.state === 'matched' && st.code) {
        searching = false;
        stopPolling();
        closeModal();
        await pvp.attach(st.code);
        return;
      }
      pollTimer = window.setTimeout(() => void pollStatus(), 1000);
    } catch (err) {
      searching = false;
      btn.textContent = 'Tìm trận xếp hạng';
      $('#ranked-status').textContent = err instanceof Error ? err.message : String(err);
    }
  };
}
