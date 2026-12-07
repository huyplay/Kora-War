import { communicationOf } from '../data/communication';
import { presentationOf } from '../data/presentation';
import type { ContentConfig } from '../data/content';
import { esc, input, rangeInput, resetButton } from './html';
import type { ManagedAsset } from '../services/api';

const FORMATION_BOUNDS = {
  radius: ['Bán kính quân', 0.35, 1.0, 0.01, 'm'],
  laneRows: ['Số hàng trong lane', 2, 3, 1, ''],
  spacing: ['Khoảng cách thêm', 0, 0.4, 0.01, 'm'],
  smoothing: ['Tốc độ làm mượt', 1, 30, 0.5, ''],
  modelScale: ['Tỷ lệ model', 0.6, 1.1, 0.01, '×'],
} as const;

export function communicationEditor(c: ContentConfig, assets: ManagedAsset[] = []) {
  const chat = communicationOf(c),
    formation = presentationOf(c).formation;
  const image = (index: number, value?: string) =>
    `<label>Hình emoji<select data-path="communication.reactions.${index}.imageAssetId"><option value="">Emoji mặc định</option>${assets
      .filter((a) => a.kind === 'image' && !a.archived)
      .map((a) => `<option value="${esc(a.id)}" ${a.id === value ? 'selected' : ''}>${esc(a.name)}</option>`)
      .join('')}</select></label>`;
  return `<article class="panel"><div class="section-title"><h3>Emoji & chat nhanh</h3>${resetButton('communication')}</div><p class="muted">PvP chỉ gửi ID phản hồi trong danh sách đã phát hành. Luyện tập hiển thị phản hồi của chính người chơi.</p><label class="checkbox"><input type="checkbox" data-bool="communication.enabled" ${chat.enabled ? 'checked' : ''}>Bật chat nhanh</label><div class="form-grid">${input('communication.cooldownSeconds', 'Khoảng gửi tối thiểu (s)', chat.cooldownSeconds)}${input('communication.displaySeconds', 'Hiển thị bong bóng (s)', chat.displaySeconds)}${input('communication.maxPerMatch', 'Giới hạn mỗi người/trận', chat.maxPerMatch)}</div><div class="reaction-edit-grid">${chat.reactions.map((r, i) => `<div class="effect-editor"><strong>${esc(r.text)}</strong><div class="form-grid">${input(`communication.reactions.${i}.text`, r.kind === 'emoji' ? 'Emoji' : 'Câu soạn sẵn', r.text, 'text')}${input(`communication.reactions.${i}.label`, 'Tên hiển thị', r.label, 'text')}${image(i, r.imageAssetId)}</div><label class="checkbox"><input type="checkbox" data-bool="communication.reactions.${i}.enabled" ${r.enabled ? 'checked' : ''}>Cho phép dùng</label></div>`).join('')}</div></article><article class="panel"><h3>Đội hình hiển thị · chống chồng lấn</h3><p class="muted">Giãn vị trí model trong lane; không đổi tọa độ, tầm đánh hoặc sát thương mô phỏng. Hit, VFX, bóng và chọn quân bám vị trí hiển thị.</p><label class="checkbox"><input type="checkbox" data-bool="presentation.formation.enabled" ${formation.enabled ? 'checked' : ''}>Bật giãn đội hình</label><div class="form-grid">${(
    Object.entries(FORMATION_BOUNDS) as [keyof typeof FORMATION_BOUNDS, (typeof FORMATION_BOUNDS)[keyof typeof FORMATION_BOUNDS]][]
  )
    .map(([k, [label, min, max, step, unit]]) =>
      rangeInput(`presentation.formation.${k}`, label, formation[k], min, max, step, unit),
    )
    .join('')}</div></article>`;
}
