import type { ContentConfig } from '../data/content';
import { esc, input } from './html';
import { selectField } from './gameplay-editor';

const kinds = { damage: 'Sát thương', heal: 'Hồi máu', shield: 'Lá chắn', slow: 'Làm chậm', stun: 'Choáng' };
const targets = {
  self: 'Bản thân',
  nearEnemies: 'Địch gần',
  allies: 'Đồng minh',
  areaEnemies: 'Địch trong vùng',
};

const EFFECT_TEMPLATE_LABELS: { id: string; label: string }[] = [
  { id: 'single_damage', label: '+ Sát thương mục tiêu' },
  { id: 'aoe_damage', label: '+ Nổ vùng AoE' },
  { id: 'aoe_stun', label: '+ Choáng vùng' },
  { id: 'aoe_slow', label: '+ Làm chậm vùng' },
  { id: 'ally_heal', label: '+ Hồi máu đồng minh' },
  { id: 'ally_shield', label: '+ Khiên bảo hộ' },
];

function select(path: string, label: string, value: string, options: Record<string, string>) {
  return `<label>${label}<select data-path="${path}">${Object.entries(options)
    .map(([id, name]) => `<option value="${id}" ${value === id ? 'selected' : ''}>${name}</option>`)
    .join('')}</select></label>`;
}
export function abilityEditor(c: ContentConfig, hero: string) {
  const ability = c.abilities[hero],
    prefix = `abilities.${hero}`;
  const engage = ability.engage;
  const engageForm = engage
    ? `<details class="config-card"><summary>Áp sát hậu tuyến</summary><label class="checkbox"><input type="checkbox" data-bool="${prefix}.engage.enabled" ${engage.enabled ? 'checked' : ''}> Bật áp sát</label><div class="form-grid">${input(`${prefix}.engage.radius`, 'Tầm tìm mục tiêu (m)', engage.radius)}${input(`${prefix}.engage.offset`, 'Khoảng cách phía sau (m)', engage.offset)}${input(`${prefix}.engage.minRange`, 'Tầm đánh mục tiêu lớn hơn', engage.minRange)}${selectField(`${prefix}.engage.preferredRole`, 'Ưu tiên vai trò', engage.preferredRole, { '': 'Không ưu tiên', vanguard: 'Tiên Phong', ranger: 'Du Hiệp', mage: 'Thuật Sư', guardian: 'Hộ Vệ', support: 'Dẫn Linh' })}</div></details>`
    : '<button type="button" id="add-engage">+ Cấu hình áp sát hậu tuyến</button>';
  const showMissingHp = ability.trigger === 'woundedAllies';
  const atLimit = ability.effects.length >= 10;
  return `${engageForm}<div class="form-grid">${select(`${prefix}.trigger`, 'Kích hoạt khi', ability.trigger, { enemy: 'Có địch', enemyOrAlly: 'Có địch hoặc đồng minh', woundedAllies: 'Đồng minh thiếu máu' })}${showMissingHp ? input(`${prefix}.missingHp`, 'Máu thiếu tối thiểu', ability.missingHp ?? '') : ''}</div><div class="section-title"><h3>Chuỗi hiệu ứng (${ability.effects.length}/10)</h3><button type="button" id="add-effect" ${atLimit ? 'disabled' : ''}>+ Hiệu ứng</button></div><div class="effect-templates">${EFFECT_TEMPLATE_LABELS.map((t) => `<button type="button" data-effect-template="${t.id}" ${atLimit ? 'disabled' : ''}>${esc(t.label)}</button>`).join('')}</div>${ability.effects
    .map((effect, i) => {
      const p = `${prefix}.effects.${i}`;
      const showAmount = effect.kind !== 'stun';
      const showDuration = effect.kind !== 'damage' && effect.kind !== 'heal';
      const showCap = effect.kind === 'shield';
      return `<div class="effect-editor"><div class="section-title"><span class="eyebrow">EFFECT 0${i + 1}</span><div class="effect-actions"><button type="button" data-move-effect-up="${i}" ${i === 0 ? 'disabled' : ''} aria-label="Đưa hiệu ứng ${i + 1} lên">↑</button><button type="button" data-move-effect-down="${i}" ${i === ability.effects.length - 1 ? 'disabled' : ''} aria-label="Đưa hiệu ứng ${i + 1} xuống">↓</button><button type="button" data-dup-effect="${i}" ${atLimit ? 'disabled' : ''} aria-label="Nhân bản hiệu ứng ${i + 1}">⧉ Nhân bản</button><button type="button" data-remove-effect="${i}" ${ability.effects.length <= 1 ? 'disabled' : ''} aria-label="Xóa hiệu ứng ${i + 1}">×</button></div></div><div class="form-grid rules-grid">${select(`${p}.kind`, 'Loại', effect.kind, kinds)}${select(`${p}.targets.group`, 'Mục tiêu', effect.targets.group, targets)}${showAmount ? input(`${p}.amount`, effect.kind === 'slow' ? 'Hệ số tốc độ (0–1)' : 'Giá trị', effect.amount) : ''}${showDuration ? input(`${p}.duration`, 'Thời lượng (s)', effect.duration ?? '') : ''}${input(`${p}.targets.radius`, 'Bán kính (m)', effect.targets.radius ?? '')}${input(`${p}.targets.limit`, 'Số mục tiêu tối đa', effect.targets.limit ?? '')}${showCap ? input(`${p}.cap`, 'Giới hạn lá chắn', effect.cap ?? '') : ''}${select(`${p}.targets.order`, 'Ưu tiên', effect.targets.order || '', { '': 'Mặc định', health: 'Máu thấp', healthRatio: 'Tỷ lệ máu thấp' })}<label class="checkbox"><input type="checkbox" data-bool="${p}.targets.excludeSelf" ${effect.targets.excludeSelf ? 'checked' : ''}> Loại trừ bản thân</label><label class="checkbox"><input type="checkbox" data-bool="${p}.targets.woundedOnly" ${effect.targets.woundedOnly ? 'checked' : ''}> Chỉ tướng thiếu máu</label></div></div>`;
    })
    .join(
      '',
    )}<details><summary class="muted">Dữ liệu kỹ năng nâng cao</summary><textarea data-json="${prefix}" spellcheck="false" rows="14">${esc(JSON.stringify(ability, null, 2))}</textarea></details>`;
}
