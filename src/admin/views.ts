import type { ModelBinding } from '../data/content';
import { defaultArena, gameplayOf } from '../data/gameplay';
import { ORIGIN_IDS, ROLE_IDS, metaOf } from '../data/meta';
import { presentationOf } from '../data/presentation';
import { ORIGINS, ROLES } from '../data/traits';
import { abilityEditor } from './ability-editor';
import { cameraAndJuiceEditor, mapEnvironmentEditor } from './graphics-editor';
import { esc, input, intColorInput, rangeInput, resetButton } from './html';
import type { State } from './types';
import { audioEditor } from './audio-editor';
import { eventVfxEditor } from './vfx-editor';
import { gameplayEditor, selectField } from './gameplay-editor';
import { metaEditor } from './meta-editor';
import { communicationEditor } from './communication-editor';
import { computeDraftDiff } from './studio-tools';
export function renderStudioPage(state: State, section: string, hero: string, selectedAsset: string): string {
  if (section === 'audio') return audioEditor(state);
  if (section === 'gameplay') return gameplayEditor(state.draft, state.ruleModules);
  if (section === 'meta') return metaEditor(state.draft, state.ruleModules);
  if (section === 'communication') return communicationEditor(state.draft, state.assets);
  const labels: Record<string, string> = {
    hp: 'Máu (HP)',
    attack: 'Sát thương',
    range: 'Tầm đánh (m)',
    speed: 'Tốc chạy (m/s)',
    interval: 'Nhịp đánh (s)',
    cost: 'Chi phí Mana',
    skillCooldown: 'Hồi kỹ năng (s)',
    coreHp: 'Máu lõi',
    towerHp: 'Máu trụ',
    towerDamage: 'Sát thương trụ',
    towerRange: 'Tầm trụ',
    towerCooldown: 'Hồi trụ',
    startingMana: 'Mana đầu',
    manaPerSecond: 'Mana / giây',
    cardCooldown: 'Hồi thẻ',
    overtimeAt: 'Quá tải sau (s)',
    overtimeBaseDamage: 'Sát thương quá tải',
    overtimeAcceleration: 'Gia tốc quá tải',
    winGold: 'Thắng trận',
    lossGold: 'Thua trận',
    chestCost: 'Giá rương',
    chestGold: 'Vàng trong rương',
    upgradeBase: 'Vàng nâng cấp × cấp',
    height: 'Chiều cao',
    yaw: 'Góc xoay (độ)',
    idle: 'Đứng',
    walk: 'Di chuyển',
    attackClip: 'Tấn công',
    cast: 'Kỹ năng',
    stunned: 'Choáng',
    spawn: 'Xuất hiện',
    death: 'Tử trận',
  };
  function options(assets = state.assets.filter((a) => a.kind === 'model'), value = '') {
    return (
      `<option value="">Mặc định</option>` +
      assets
        .filter((a) => !a.archived)
        .map(
          (a) => `<option value="${esc(a.id)}" ${a.id === value ? 'selected' : ''}>${esc(a.name)}</option>`,
        )
        .join('')
    );
  }
  function bindingForm(binding: ModelBinding | undefined) {
    const b = binding || { assetId: '', height: 2.2, yaw: 0, clips: {} };
    const clips = state.assets.find((a) => a.id === (b.animationAssetId || b.assetId))?.metadata.clips || [];
    return `<div class="form-grid"><label>Model GLB<select id="model-binding">${options(undefined, b.assetId)}</select></label><label>Animation GLB (cùng rig)<select id="animation-binding">${options(undefined, b.animationAssetId)}</select></label>${input(`models.${hero}.height`, 'Chiều cao', b.height)}${input(`models.${hero}.yaw`, 'Hướng model', b.yaw)}</div><div class="clip-grid">${['idle', 'walk', 'attack', 'cast', 'stunned', 'spawn', 'death'].map((s) => `<label>${labels[s === 'attack' ? 'attackClip' : s]}<select data-path="models.${hero}.clips.${s}"><option value="">Dùng idle</option>${clips.map((c) => `<option ${b.clips[s as keyof typeof b.clips] === c ? 'selected' : ''}>${esc(c)}</option>`).join('')}</select></label>`).join('')}</div>`;
  }
  function content(): string {
    const c = state.draft;
    if (section === 'overview') {
      const diffsCount = computeDraftDiff(state.published, c).length;
      return `<div class="welcome"><div><span class="eyebrow">BUILD WORLDS. BALANCE BATTLES.</span><h2>Thế giới Elyndra,<br>trong tay bạn.</h2><p>Chỉnh nội dung, xem trước asset và phát hành<br>một phiên bản thống nhất cho Kora War.</p><button class="gold" data-go="heroes">Mở Character Studio →</button></div><div class="studio-crystal">◈</div></div><div class="metrics">${[
        [c.heroes.length, 'Nhân vật'],
        [state.assets.length, 'Assets'],
        ['03', 'Chiến tuyến'],
        [state.players.length, 'Người chơi'],
      ]
        .map(([n, l]) => `<article><b>${n}</b><span>${l}</span></article>`)
        .join(
          '',
        )}</div><div class="columns"><article class="panel"><h3>Luồng phát hành</h3><p class="muted">${diffsCount > 0 ? `${diffsCount} thay đổi chờ phát hành.` : '✓ Đồng bộ với bản Live.'}</p><ol><li>Upload model và ghi nguồn</li><li>Gán tướng, clip, map và VFX</li><li>Lưu nháp → Phát hành → Mở game</li></ol><a href="/" target="_blank" rel="noopener">Mở Kora War ↗</a></article><article class="panel"><h3>Hoạt động gần đây</h3>${auditList(state.audit.slice(0, 5))}</article></div>`;
    }
    if (section === 'heroes') {
      const h = c.heroes.find((h) => h.id === hero)!,
        index = c.heroes.indexOf(h);
      const metaTraits = metaOf(c).traits;
      const originOptions = Object.fromEntries(
        ORIGIN_IDS.map((id) => [id, metaTraits.origins[id]?.name || ORIGINS[id].name]),
      );
      const roleOptions = Object.fromEntries(
        ROLE_IDS.map((id) => [id, metaTraits.roles[id]?.name || ROLES[id].name]),
      );
      const weaponOptions = {
        sword: 'Kiếm',
        staff: 'Quyền trượng',
        bow: 'Cung',
        hammer: 'Búa chiến',
        daggers: 'Song đao',
      };
      const originLabel = originOptions[h.origin] ?? h.origin;
      const roleLabel = roleOptions[h.role] ?? h.role;
      const colorHex = `#${h.color.toString(16).padStart(6, '0')}`;
      const accentHex = `#${h.accent.toString(16).padStart(6, '0')}`;
      const dps = (h.attack / Math.max(0.1, h.interval)).toFixed(1);
      const stars = gameplayOf(c).arena?.stars ?? defaultArena().stars;
      const bulkFields = ['cost', 'hp', 'attack', 'range', 'speed', 'interval', 'skillCooldown'] as const;

      const starStripHtml = `<div class="hero-star-strip" id="hero-star-strip">${[0, 1, 2]
        .map((si) => {
          const star = si + 1;
          const scaledHp = Math.round(h.hp * (stars.health[si] ?? 1));
          const scaledAtk = Math.round(h.attack * (stars.attack[si] ?? 1));
          const abMult = Number((stars.ability[si] ?? 1).toFixed(2));
          return `<div class="hero-star-pill star-${star}" data-star-tier="${star}"><b>${star}★</b><span data-star-hp="${star}">♥ ${scaledHp}</span><span data-star-atk="${star}">⚔ ${scaledAtk}</span><small data-star-ab="${star}">Kỹ năng ×${abMult}</small></div>`;
        })
        .join('')}</div>`;

      const synergyMatrixHtml = `<details class="panel config-card" id="hero-synergy-matrix" open>
        <summary>🧩 Ma Trận Tộc × Hệ 5×5 (${c.heroes.length} Tướng)</summary>
        <div class="module-table-scroll">
          <table class="synergy-matrix-table">
            <thead>
              <tr>
                <th>Tộc \\ Hệ</th>
                ${ROLE_IDS.map((rid) => {
                  const colCount = c.heroes.filter((item) => item.role === rid).length;
                  return `<th><span>${esc(ROLES[rid].icon)} ${esc(roleOptions[rid])}</span> <span class="matrix-count-badge" data-role-count="${esc(rid)}">${colCount}</span></th>`;
                }).join('')}
              </tr>
            </thead>
            <tbody>
              ${ORIGIN_IDS.map((oid) => {
                const rowCount = c.heroes.filter((item) => item.origin === oid).length;
                const oColor = metaTraits.origins[oid]?.color || ORIGINS[oid].color;
                return `<tr>
                  <th><span style="color:${esc(oColor)}">${esc(ORIGINS[oid].icon)} ${esc(originOptions[oid])}</span> <span class="matrix-count-badge" data-origin-count="${esc(oid)}">${rowCount}</span></th>
                  ${ROLE_IDS.map((rid) => {
                    const cellHeroes = c.heroes.filter((item) => item.origin === oid && item.role === rid);
                    return `<td data-matrix-cell="${esc(oid)}-${esc(rid)}"><div class="matrix-cell"><span class="matrix-cell-count">${cellHeroes.length}</span>${cellHeroes
                      .map(
                        (item) =>
                          `<button type="button" class="matrix-hero-chip ${item.id === hero ? 'active' : ''}" data-hero="${esc(item.id)}">${esc(item.name)} <small>${item.cost}</small></button>`,
                      )
                      .join('')}</div></td>`;
                  }).join('')}
                </tr>`;
              }).join('')}
            </tbody>
          </table>
        </div>
      </details>`;

      return `<div class="character-layout"><div class="character-sidebar"><div class="hero-filters"><input type="search" id="hero-filter" placeholder="Lọc tên tướng…" aria-label="Lọc tướng"><div class="origin-pills">${(
        [
          ['all', 'Tất cả'],
          ...ORIGIN_IDS.map((id) => [id, originOptions[id]] as const),
        ] as const
      )
        .map(([id, label]) => `<button type="button" class="pill-btn ${id === 'all' ? 'active' : ''}" data-hero-origin="${esc(id)}">${esc(label)}</button>`)
        .join('')}</div></div><div class="character-list">${c.heroes.map((item) => `<button type="button" data-hero="${item.id}" data-origin="${item.origin}" data-hero-name="${esc(item.name.toLowerCase())}" class="${item.id === hero ? 'active' : ''}"><span style="--tint:#${item.color.toString(16).padStart(6, '0')}">♜</span><div><b>${esc(item.name)}</b><small>${esc(originOptions[item.origin] ?? item.origin)} · ${esc(roleOptions[item.role] ?? item.role)}</small></div><em>${item.cost}</em></button>`).join('')}</div></div><div class="character-editor"><div class="columns"><div class="panel preview-panel"><div id="asset-preview"></div><span class="preview-label">3D PREVIEW · kéo để xoay</span><div class="hero-card-preview" id="hero-card-preview" style="--card-color:${colorHex};--card-accent:${accentHex}"><div class="hcp-top"><span class="hcp-mana" data-hcp="cost">${h.cost}</span><span class="hcp-traits" data-hcp="traits">${esc(originLabel)} · ${esc(roleLabel)}</span></div><div class="hcp-emblem">♜</div><div class="hcp-body"><b data-hcp="name">${esc(h.name)}</b><small data-hcp="title">${esc(h.title)}</small></div><div class="hcp-stats"><span data-hcp="hp">♥ ${h.hp}</span><span data-hcp="attack">⚔ ${h.attack}</span></div></div>${starStripHtml}</div><article class="panel"><div class="section-title"><div><span class="eyebrow" id="hero-trait-eyebrow">${esc(originLabel)} / ${esc(roleLabel)} · ${esc(weaponOptions[h.weapon] ?? h.weapon)}</span><h2>${esc(h.name)}</h2><span class="dps-badge" id="hero-dps-badge">DPS đòn đánh: ${dps}/s</span></div>${resetButton(`heroes:${h.id}`)}</div><div class="form-grid">${input(`heroes.${index}.name`, 'Tên tướng', h.name, 'text')}${input(`heroes.${index}.title`, 'Danh hiệu', h.title, 'text')}${selectField(`heroes.${index}.origin`, 'Hệ / Tộc', h.origin, originOptions)}${selectField(`heroes.${index}.role`, 'Vai trò', h.role, roleOptions)}${selectField(`heroes.${index}.weapon`, 'Vũ khí', h.weapon, weaponOptions)}${intColorInput(`heroes.${index}.color`, 'Màu chủ đạo', h.color)}${intColorInput(`heroes.${index}.accent`, 'Màu nhấn', h.accent)}${['hp', 'attack', 'range', 'speed', 'interval', 'cost', 'skillCooldown'].map((k) => input(`heroes.${index}.${k}`, labels[k], h[k as keyof typeof h])).join('')}</div></article></div><article class="panel"><h3>Model & Animation</h3>${bindingForm(c.models[hero])}</article><article class="panel"><h3>Cơ chế · ${esc(h.ability)}</h3><div class="form-grid">${input(`heroes.${index}.ability`, 'Tên kỹ năng', h.ability, 'text')}${input(`heroes.${index}.description`, 'Mô tả', h.description, 'text')}</div><p class="muted">Hiệu ứng hỗ trợ: damage, heal, shield, slow, stun. Thay đổi theo cấu trúc dữ liệu, không chạy mã tùy ý.</p>${abilityEditor(c, hero)}</article>${synergyMatrixHtml}<details class="panel config-card" id="hero-bulk-table"><summary>📊 Bảng Cân Bằng Nhanh 20 Tướng (Chỉnh hàng loạt)</summary><div class="module-table-scroll"><table class="bulk-hero-table"><thead><tr><th>Tướng</th><th>Mana</th><th>HP</th><th>ATK</th><th>Tầm (m)</th><th>Tốc (m/s)</th><th>Nhịp (s)</th><th>CD Kỹ năng (s)</th></tr></thead><tbody>${c.heroes
        .map(
          (item, hi) =>
            `<tr><td><b>${esc(item.name)}</b><small>${esc(item.id)}</small></td>${bulkFields
              .map(
                (field) =>
                  `<td><input type="number" step="any" data-path="heroes.${hi}.${field}" value="${esc(item[field])}" aria-label="${esc(item.name)} ${field}"></td>`,
              )
              .join('')}</tr>`,
        )
        .join('')}</tbody></table></div></details></div></div>`;
    }
    if (section === 'assets')
      return `<div class="section-title"><div><h2>Asset Library</h2><p class="muted">Model, texture, sprite, animation và âm thanh. GLB tự chứa · tối đa 30 MB.</p></div><a href="https://modelviewer.lol/" target="_blank" rel="noopener">Khada Model Viewer ↗</a></div><div class="columns"><article class="panel"><h3>Upload asset</h3><form id="upload-form"><label>File<input type="file" id="asset-file" accept=".glb,.png,.jpg,.jpeg,.webp,.wav,.ogg" required></label><div class="form-grid"><label>Tên<input name="name" required maxlength="160"></label><label>Tác giả<input name="author" required placeholder="Riot Games"></label><label>Nguồn URL<input name="sourceUrl" type="url" required placeholder="https://modelviewer.lol/..."></label><label>Quyền sử dụng / giấy phép<input name="license" required placeholder="Giấy phép do chủ dự án cung cấp"></label></div><label class="checkbox"><input type="checkbox" name="rights" required> Tôi có quyền dùng asset này trong Kora War</label><button class="gold" type="submit">Upload vào thư viện ↑</button><progress id="upload-progress" hidden></progress></form></article><article class="panel preview-panel"><div id="asset-preview"></div><span class="preview-label">MODEL INSPECTOR</span><select id="inspect-asset">${options(state.assets, selectedAsset)}</select><select id="inspect-clip"><option>Chọn clip sau khi nạp model</option></select><div id="asset-info" class="muted"></div></article></div><div class="asset-grid">${state.assets.map((a) => `<article class="asset-card ${a.archived ? 'archived' : ''}"><button class="asset-open" data-inspect="${a.id}"><span class="asset-symbol">${a.kind === 'model' ? '⬡' : a.kind === 'audio' ? '♫' : '▧'}</span><b>${esc(a.name)}</b><small>${a.kind.toUpperCase()} · ${(a.bytes / 1024 / 1024).toFixed(2)} MB</small><small>${a.metadata.clips?.length || 0} clips · ${a.metadata.triangles?.toLocaleString() || '—'} tris</small><span>${esc(a.metadata.author)}</span></button><button class="asset-archive" data-archive="${a.id}" data-archived="${a.archived ? 0 : 1}">${a.archived ? 'Khôi phục' : 'Ẩn khỏi thư viện'}</button></article>`).join('') || '<article class="panel muted">Thư viện chưa có asset. Xuất GLB với toàn bộ animation từ Khada rồi upload tại đây.</article>'}</div>`;
    if (section === 'map')
      return `<div class="columns"><article class="panel"><span class="eyebrow">CHAPTER I / THREE LANES</span><h2>${esc(c.map.name)}</h2><div class="map-diagram"><div class="map-core">◈</div><div class="map-lanes">${[0, 1, 2].map((i) => `<div><i></i><span>LANE 0${i + 1}</span><i></i></div>`).join('')}</div><div class="map-core enemy">◈</div>${c.map.props.map((p) => `<span class="map-prop" style="left:${((p.x + 22) / 44) * 100}%;top:${((p.z + 13) / 26) * 100}%" title="${esc(p.assetId)}">⬡</span>`).join('')}</div><p class="muted">Prop là trang trí; ba lane và vùng triển khai giữ vị trí chiến đấu đã chốt.</p></article><article class="panel"><div class="section-title"><h3>Môi trường</h3>${resetButton('map')}</div><div class="form-grid">${input('map.name', 'Tên màn', c.map.name, 'text')}${input('map.background', 'Màu sương / nền', c.map.background, 'color')}</div><h3>Texture địa hình</h3>${(
        ['stone', 'grass', 'wall'] as const
      )
        .map((kind) => {
          const b = c.map.textures?.[kind];
          return `<label>${kind === 'stone' ? 'Đường đá' : kind === 'wall' ? 'Tường đá' : 'Nền cảnh'}<select data-texture="${kind}">${options(
            state.assets.filter((a) => a.kind === 'image'),
            b?.assetId,
          )}</select></label>${
            b
              ? input(`map.textures.${kind}.repeat`, 'Lặp texture', b.repeat) +
                input(`map.textures.${kind}.tint`, 'Màu nền', b.tint, 'color') +
                (['normalAssetId', 'roughnessAssetId'] as const)
                  .map(
                    (channel) =>
                      `<label>${channel === 'normalAssetId' ? 'Normal map' : 'Roughness map'}<select data-surface-map="${kind}" data-channel="${channel}">${options(
                        state.assets.filter((asset) => asset.kind === 'image'),
                        b[channel],
                      )}</select></label>`,
                  )
                  .join('')
              : ''
          }`;
        })
        .join(
          '',
        )}<label>Trụ phòng thủ<select data-path="map.towerAssetId">${options(undefined, c.map.towerAssetId)}</select></label><label>Lõi căn cứ<select data-path="map.coreAssetId">${options(undefined, c.map.coreAssetId)}</select></label><h3>Thêm prop</h3><select id="prop-asset">${options()}</select><button id="add-prop">+ Thêm vào map</button></article></div>${mapEnvironmentEditor(c)}<article class="panel"><h3>Vị trí asset trên bản đồ</h3>${c.map.props.map((p, i) => `<div class="prop-row"><b>${esc(state.assets.find((a) => a.id === p.assetId)?.name || p.assetId)}</b>${['x', 'z', 'scale', 'yaw'].map((k) => input(`map.props.${i}.${k}`, k, p[k as keyof typeof p])).join('')}<button data-remove-prop="${i}">×</button></div>`).join('') || '<p class="muted">Chưa có prop nhập ngoài.</p>'}</article><article class="panel"><h3>Luật màn chơi</h3><div class="form-grid rules-grid">${['coreHp', 'towerHp', 'towerDamage', 'towerRange', 'towerCooldown', 'manaPerSecond', 'cardCooldown', 'overtimeAt', 'overtimeBaseDamage', 'overtimeAcceleration'].map((k) => input(`rules.${k}`, labels[k], c.rules[k as keyof typeof c.rules])).join('')}</div></article>`;
    if (section === 'vfx') {
      const critColor = presentationOf(c).juice.critColor;
      return `<div class="columns"><article class="panel"><span class="eyebrow">VISUAL EFFECTS</span><h2>Aether Resonance</h2><div class="vfx-preview" style="--glow:${c.vfx.ally}"><span>✧</span><i></i><i></i></div><div class="vfx-swatches-bar" id="vfx-swatches-bar"><div class="vfx-swatch" data-vfx-swatch="ally" style="--sw:${esc(c.vfx.ally)}"><i></i><span>Đồng minh</span></div><div class="vfx-swatch" data-vfx-swatch="enemy" style="--sw:${esc(c.vfx.enemy)}"><i></i><span>Đối thủ</span></div><div class="vfx-swatch" data-vfx-swatch="heal" style="--sw:${esc(c.vfx.heal)}"><i></i><span>Hồi máu</span></div><div class="vfx-swatch" data-vfx-swatch="crit" style="--sw:${esc(critColor)}"><i></i><span>Chí mạng !</span></div></div></article><article class="panel"><div class="section-title"><h3>VFX profile</h3>${resetButton('vfx')}</div><div class="form-grid">${input('vfx.ally', 'Đồng minh', c.vfx.ally, 'color')}${input('vfx.enemy', 'Đối thủ', c.vfx.enemy, 'color')}${input('vfx.heal', 'Hồi máu', c.vfx.heal, 'color')}${rangeInput('vfx.intensity', 'Kích thước hiệu ứng', c.vfx.intensity, 0.1, 3, 0.05, '×')}${input('vfx.spriteColumns', 'Atlas: cột', c.vfx.spriteColumns || 8)}${input('vfx.spriteRows', 'Atlas: hàng', c.vfx.spriteRows || 1)}</div><label>Sprite / atlas<select data-path="vfx.spriteAssetId">${options(
        state.assets.filter((a) => a.kind === 'image'),
        c.vfx.spriteAssetId,
      )}</select></label><p class="muted">Dùng pool giới hạn để kiểm soát hiệu ứng trên mobile.</p></article></div>${cameraAndJuiceEditor(c)}${eventVfxEditor(state)}`;
    }
    if (section === 'economy')
      return `<article class="panel"><div class="section-title"><h3>Cân bằng phần thưởng</h3>${resetButton('economy')}</div><div class="form-grid rules-grid">${Object.entries(
        c.economy,
      )
        .map(([k, v]) => input(`economy.${k}`, labels[k], v))
        .join(
          '',
        )}</div><p class="muted">Thông số cấp, số mảnh và rương được cấu hình ở Gameplay. Trận cycle/PvP dùng chỉ số chuẩn hóa; thưởng được server kiểm chứng.</p></article><article class="panel"><div class="section-title"><h3>Danh mục cửa hàng</h3><div class="effect-actions"><button type="button" id="sync-items-deals">⇄ Đồng bộ sang Ưu đãi Ngày (Meta)</button><button type="button" id="add-item">+ Vật phẩm</button></div></div><div class="meta-banner"><strong>Liên kết trực tiếp Lobby Store Godot:</strong> Danh sách <code>items</code> bên dưới hiển thị trực tiếp tại mục <strong>Gói Vật Phẩm</strong> ở Cửa Hàng Sảnh Godot (mua qua <code>Session.buy_store_item</code>). Nhấn <strong>⇄ Đồng bộ sang Ưu đãi Ngày (Meta)</strong> để sao chép nhanh 3 gói đầu sang <strong>Daily Deals</strong> (<code>meta.forge.dailyDeals</code>).</div>${c.items.map((i, n) => `<div class="item-row">${input(`items.${n}.id`, 'ID', i.id, 'text')}${input(`items.${n}.name`, 'Tên', i.name, 'text')}<label>Tướng<select data-path="items.${n}.heroId">${c.heroes.map((h) => `<option value="${h.id}" ${h.id === i.heroId ? 'selected' : ''}>${h.name}</option>`).join('')}</select></label>${input(`items.${n}.price`, 'Vàng', i.price)}${input(`items.${n}.copies`, 'Mảnh', i.copies)}<button data-remove-item="${n}">×</button></div>`).join('')}</article>`;
    if (section === 'players')
      return `<article class="panel"><h3>Ví người chơi</h3><form id="wallet-form"><div class="form-grid"><label>Hồ sơ<select name="player">${state.players.map((p) => `<option value="${p.id}">${p.id.slice(0, 8)} · ${p.gold} vàng</option>`).join('')}</select></label><label>Điều chỉnh vàng (+/−)<input name="delta" type="number" required></label><label>Lý do<input name="reason" required minlength="3"></label></div><button class="gold">Ghi giao dịch</button></form></article><article class="panel"><table><thead><tr><th>Player ID</th><th>Vàng</th><th>Ngày tạo</th></tr></thead><tbody>${state.players.map((p) => `<tr><td>${p.id}</td><td>${p.gold}</td><td>${p.created}</td></tr>`).join('')}</tbody></table></article>`;
    return `<div class="columns"><article class="panel"><h3>Phiên bản đã phát hành</h3>${state.revisions.map((r) => `<div class="history-row"><b>Revision ${r.id}</b><time>${r.created}</time><button data-restore="${r.id}">Đưa về bản nháp</button></div>`).join('')}</article><article class="panel"><h3>Audit log</h3>${auditList(state.audit)}</article></div>`;
  }
  function auditList(rows: State['audit']) {
    return (
      rows
        .map(
          (a) =>
            `<div class="audit-row"><b>${esc(a.action)}</b><small>${a.created}</small><code>${esc(a.detail)}</code></div>`,
        )
        .join('') || '<p class="muted">Chưa có thay đổi.</p>'
    );
  }
  return content();
}
