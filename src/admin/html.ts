export const esc = (value: unknown) =>
  String(value ?? '').replace(
    /[&<>"']/g,
    (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!,
  );
export function input(path: string, label: string, value: unknown, type = 'number', extra = '') {
  return `<label>${esc(label)}<input data-path="${esc(path)}" type="${type}" value="${esc(value)}" ${type === 'number' ? 'step="any"' : ''} ${extra}></label>`;
}
export function rangeInput(
  path: string,
  label: string,
  value: number,
  min: number,
  max: number,
  step = 0.01,
  unit = '',
) {
  const p = esc(path);
  const v = esc(value);
  return `<label class="range-field"><span>${esc(label)}${unit ? ` <small class="muted">(${esc(unit)})</small>` : ''}</span><div class="range-pair"><input type="range" data-range-for="${p}" min="${min}" max="${max}" step="${step}" value="${v}"><input type="number" data-path="${p}" min="${min}" max="${max}" step="${step}" value="${v}"></div></label>`;
}
export function intColorInput(path: string, label: string, value: number) {
  const clamped = Math.max(0, Math.min(0xffffff, Math.round(Number(value) || 0)));
  const hex = `#${clamped.toString(16).padStart(6, '0')}`;
  return `<label>${esc(label)}<input type="color" data-int-color="${esc(path)}" value="${hex}"></label>`;
}
export function resetButton(sectionKey: string, label = '↺ Khôi phục mặc định') {
  return `<button type="button" class="reset-btn" data-reset-section="${esc(sectionKey)}">${esc(label)}</button>`;
}
