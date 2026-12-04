import { rankBadge } from '../../data/ranked';
import { api } from '../../services/api';
import { $, escapeHTML } from '../dom';
import { closeModal, modal } from '../modal';

export interface AccountInfo {
  loggedIn: boolean;
  username?: string;
  player: string | null;
  rating: { mmr: number; wins: number; losses: number; tier: string; season: number } | null;
}

export function openAccountModal(current: AccountInfo, onChanged: (info: AccountInfo) => void) {
  let mode: 'login' | 'register' = 'login';
  const render = () => {
    if (current.loggedIn && current.username && current.rating) {
      const badge = rankBadge(current.rating.mmr);
      modal(
        `<div class="modal-content centered">
          <span class="eyebrow">TÀI KHOẢN ELYNDRA</span>
          <h2>${escapeHTML(current.username)}</h2>
          <div class="rank-badge">${badge.icon} ${escapeHTML(current.rating.tier)} · ${current.rating.mmr} MMR</div>
          <p>Mùa ${current.rating.season} · ${current.rating.wins} thắng / ${current.rating.losses} thua</p>
          <div class="modal-actions">
            <button class="secondary" id="account-logout">Đăng xuất</button>
            <button class="primary" id="account-close">Đóng</button>
          </div>
        </div>`,
      );
      $('#account-close').onclick = closeModal;
      $('#account-logout').onclick = () =>
        void api('/api/account/logout', 'POST', {}).then(() => {
          onChanged({ loggedIn: false, player: null, rating: null });
          closeModal();
        });
      return;
    }

    modal(
      `<div class="modal-content centered">
        <span class="eyebrow">TÀI KHOẢN XẾP HẠNG</span>
        <h2>${mode === 'login' ? 'Đăng nhập' : 'Đăng ký'}</h2>
        <div class="auth-tabs" style="justify-content:center">
          <button class="roster-tab ${mode === 'login' ? 'active' : ''}" data-auth-tab="login">Đăng nhập</button>
          <button class="roster-tab ${mode === 'register' ? 'active' : ''}" data-auth-tab="register">Đăng ký mới</button>
        </div>
        <form class="auth-form" id="auth-form">
          <label>Tên tài khoản (3–20 ký tự chữ/số/_)<input id="auth-user" autocomplete="username" minlength="3" maxlength="20" required /></label>
          <label>Mật khẩu (tối thiểu 8 ký tự)<input id="auth-pass" type="password" autocomplete="${mode === 'login' ? 'current-password' : 'new-password'}" minlength="8" required /></label>
          <p id="auth-error" role="status"></p>
          <button class="primary full" type="submit">${mode === 'login' ? 'Đăng nhập' : 'Tạo tài khoản'}</button>
        </form>
        <button class="text-button" id="account-close">Đóng</button>
      </div>`,
    );
    $('#account-close').onclick = closeModal;
    document.querySelectorAll<HTMLElement>('[data-auth-tab]').forEach((tab) => {
      tab.onclick = () => {
        mode = tab.dataset.authTab === 'register' ? 'register' : 'login';
        render();
      };
    });
    $<HTMLFormElement>('#auth-form').onsubmit = async (e) => {
      e.preventDefault();
      const username = $<HTMLInputElement>('#auth-user').value.trim();
      const password = $<HTMLInputElement>('#auth-pass').value;
      try {
        const res = await api<AccountInfo>(
          mode === 'login' ? '/api/account/login' : '/api/account/register',
          'POST',
          { username, password },
        );
        onChanged(res);
        closeModal();
      } catch (err) {
        $('#auth-error').textContent = err instanceof Error ? err.message : String(err);
      }
    };
  };
  render();
}
