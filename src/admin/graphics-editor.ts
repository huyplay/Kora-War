import type { ContentConfig } from '../data/content';
import {
  ENVIRONMENT_PRESETS,
  SPELL_VFX_IDS,
  presentationOf,
  type EnvironmentPresetId,
  type JuicePresetId,
} from '../data/presentation';
import { SPELLS } from '../data/spells';
import { esc, input, rangeInput, resetButton } from './html';

const ENV_PRESET_META: { id: Exclude<EnvironmentPresetId, 'custom'>; label: string }[] = [
  { id: 'volcanic_citadel', label: '🌋 Thành Cổ Dung Nham' },
  { id: 'elyndra_sunlit', label: '☀️ Thánh Địa Bình Minh' },
  { id: 'void_nebula', label: '🌌 Đêm Hư Không' },
  { id: 'frost_aurora', label: '❄️ Cực Quang Băng Giá' },
];

const JUICE_PRESET_META: { id: JuicePresetId; label: string; desc: string }[] = [
  { id: 'cinematic', label: '🎬 Điện Ảnh', desc: 'Rung mạnh, hit-stop dày, FOV kick sâu' },
  { id: 'balanced', label: '⚖️ Cân Bằng', desc: 'Mức chuẩn cho PvP và Chiến dịch' },
  { id: 'esports_light', label: '⚡ Máy Yếu / Esports', desc: 'Tối giản rung lắc, giữ khung hình rõ' },
];

const check = (path: string, label: string, value: boolean) =>
  `<label class="checkbox"><input type="checkbox" data-bool="${esc(path)}" ${value ? 'checked' : ''}>${esc(label)}</label>`;

/** Renders 3D theme presets, live atmosphere preview, lighting, fog/bloom, arena bridge/abyss, and sanctum controls. */
export function mapEnvironmentEditor(c: ContentConfig): string {
  const e = presentationOf(c).environment;
  const styleVars = [
    `--abyss-base:${esc(e.abyssBaseColor)}`,
    `--abyss-flow:${esc(e.abyssFlowColor)}`,
    `--abyss-mist:${e.abyssMistIntensity}`,
    `--cliff:${esc(e.cliffTint)}`,
    `--bridge:${esc(e.bridgeStoneTint)}`,
    `--rune:${esc(e.railRuneColor)}`,
    `--torch:${esc(e.torchFlameColor)}`,
    `--crystal-ally:${esc(e.crystalAllyColor)}`,
    `--crystal-enemy:${esc(e.crystalEnemyColor)}`,
    `--sanctum-carpet:${esc(e.sanctumCarpetColor)}`,
    `--lava-bounce:${e.lavaBounceEnergy}`,
    `--portal-glow:${e.spawnPortalGlow}`,
    `--bastion-portal:${e.bastionPortalGlow}`,
  ].join(';');

  return `<article class="panel" id="graphics-presets">
    <div class="section-title">
      <div><h3>Chủ đề 3D & Ánh sáng Sân đấu</h3><p class="muted">Preset áp dụng trực tiếp vào Godot 3D mà không cần upload asset ngoài. Hiện tại: <code id="env-preset-badge">${esc(e.themePreset)}</code></p></div>
    </div>
    <div class="preset-bar">${ENV_PRESET_META.map((p) => {
      const preset = ENVIRONMENT_PRESETS[p.id];
      const swatches = [
        preset.sunColor,
        preset.abyssFlowColor,
        preset.railRuneColor,
        preset.torchFlameColor,
        preset.fogColor,
      ]
        .filter(Boolean)
        .map((hex) => `<i style="background:${esc(hex)}"></i>`)
        .join('');
      return `<button type="button" class="preset-btn ${e.themePreset === p.id ? 'active' : ''}" data-env-preset="${p.id}"><span>${esc(p.label)}</span><span class="preset-swatches">${swatches}</span></button>`;
    }).join('')}</div>
    <div class="atmosphere-preview" id="arena-atmosphere-preview" style="${styleVars}">
      <div class="atmo-cliff"></div>
      <div class="atmo-bridge">
        <span class="atmo-torch"></span>
        <span class="atmo-crystal ally">◈</span>
        <div class="atmo-lanes"><i></i><i></i><i></i></div>
        <span class="atmo-crystal enemy">◈</span>
        <span class="atmo-torch"></span>
      </div>
      <span class="atmo-caption">XEM TRƯỚC BẦU KHÔNG KHÍ SÂN ĐẤU 3D</span>
    </div>
  </article>
  <article class="panel" id="graphics-lighting"><h3>Ánh sáng Mặt trời, Đèn Rim, Sương mù & AgX Bloom</h3>
    <div class="form-grid rules-grid">
      ${input('presentation.environment.sunColor', 'Màu mặt trời (sunColor)', e.sunColor, 'color')}
      ${rangeInput('presentation.environment.sunEnergy', 'Cường độ mặt trời', e.sunEnergy, 0.2, 4, 0.01)}
      ${rangeInput('presentation.environment.sunPitchDeg', 'Góc nghiêng mặt trời', e.sunPitchDeg, 15, 85, 0.5, '°')}
      ${rangeInput('presentation.environment.sunYawDeg', 'Góc xoay mặt trời', e.sunYawDeg, -180, 180, 1, '°')}
      ${input('presentation.environment.rimColor', 'Màu đèn Rim (rimColor)', e.rimColor, 'color')}
      ${rangeInput('presentation.environment.rimEnergy', 'Cường độ đèn Rim', e.rimEnergy, 0, 3, 0.01)}
      ${input('presentation.environment.ambientColor', 'Màu ánh sáng môi trường', e.ambientColor, 'color')}
      ${rangeInput('presentation.environment.ambientEnergy', 'Cường độ môi trường', e.ambientEnergy, 0, 3, 0.01)}
      ${rangeInput('presentation.environment.skyEnergy', 'Độ sáng bầu trời (skyEnergy)', e.skyEnergy, 0.1, 3, 0.01)}
      ${rangeInput('map.exposure', 'Exposure (AgX)', c.map.exposure, 0.2, 3, 0.01)}
      ${input('presentation.environment.fogColor', 'Màu sương mù (fogColor)', e.fogColor, 'color')}
      ${rangeInput('presentation.environment.fogDensity', 'Mật độ sương mù', e.fogDensity, 0, 0.08, 0.0005)}
      ${rangeInput('presentation.environment.glowIntensity', 'Cường độ Glow/Bloom', e.glowIntensity, 0, 2.5, 0.01)}
      ${rangeInput('presentation.environment.glowBloom', 'Độ loá Bloom', e.glowBloom, 0, 1, 0.01)}
      ${rangeInput('presentation.environment.glowHdrThreshold', 'Ngưỡng HDR Bloom', e.glowHdrThreshold, 0.2, 3, 0.01)}
    </div>
    <div class="form-grid">
      ${check('presentation.environment.fogEnabled', 'Bật sương mù chiều sâu (fogEnabled)', e.fogEnabled)}
      ${check('presentation.environment.glowEnabled', 'Bật hiệu ứng phát sáng AgX Glow (glowEnabled)', e.glowEnabled)}
    </div>
  </article>
  <article class="panel" id="graphics-arena"><h3>Sân đấu Cầu Đá, Vực Aether, Thanh Phân Làn Rune & Đuốc Lửa</h3>
    <div class="form-grid rules-grid">
      ${input('presentation.environment.abyssBaseColor', 'Màu đáy vực Aether', e.abyssBaseColor, 'color')}
      ${input('presentation.environment.abyssFlowColor', 'Màu dòng chảy vực', e.abyssFlowColor, 'color')}
      ${rangeInput('presentation.environment.abyssEmission', 'Phát sáng vực Aether', e.abyssEmission, 0, 4, 0.05)}
      ${input('presentation.environment.bridgeStoneTint', 'Màu đá cầu đấu trường', e.bridgeStoneTint, 'color')}
      ${input('presentation.environment.laneStripTint', 'Màu dải đường 3 làn', e.laneStripTint, 'color')}
      ${input('presentation.environment.cliffTint', 'Màu vách đá bên vực', e.cliffTint, 'color')}
      ${input('presentation.environment.cliffBasaltColor', 'Màu đá bazan đáy vách', e.cliffBasaltColor, 'color')}
      ${rangeInput('presentation.environment.cliffEmberGlow', 'Ánh than hồng vách đá', e.cliffEmberGlow, 0, 4, 0.05)}
      ${input('presentation.environment.railBronzeColor', 'Màu đồng lan can cầu', e.railBronzeColor, 'color')}
      ${input('presentation.environment.railRuneColor', 'Màu chữ Rune phân làn', e.railRuneColor, 'color')}
      ${rangeInput('presentation.environment.railRuneSpeed', 'Tốc độ chạy Rune', e.railRuneSpeed, 0, 5, 0.05)}
      ${rangeInput('presentation.environment.railRuneIntensity', 'Độ sáng Rune', e.railRuneIntensity, 0, 4, 0.05)}
      ${input('presentation.environment.crystalAllyColor', 'Màu pha lê Đồng minh', e.crystalAllyColor, 'color')}
      ${input('presentation.environment.crystalEnemyColor', 'Màu pha lê Địch', e.crystalEnemyColor, 'color')}
      ${input('presentation.environment.torchFlameColor', 'Màu ngọn lửa đuốc', e.torchFlameColor, 'color')}
      ${rangeInput('presentation.environment.torchLightEnergy', 'Ánh sáng đuốc', e.torchLightEnergy, 0, 6, 0.05)}
      ${rangeInput('presentation.environment.torchEmberCount', 'Số tàn lửa bay', e.torchEmberCount, 0, 24, 1)}
      ${rangeInput('presentation.environment.lavaBounceEnergy', 'Ánh hắt dung nham gầm cầu', e.lavaBounceEnergy, 0, 4, 0.05)}
      ${rangeInput('presentation.environment.spawnPortalGlow', 'Độ sáng cổng Rune xuất quân', e.spawnPortalGlow, 0, 4, 0.05)}
      ${rangeInput('presentation.environment.bastionPortalGlow', 'Độ sáng cổng vòm Thành Lũy', e.bastionPortalGlow, 0, 4, 0.05)}
      ${rangeInput('presentation.environment.abyssMistIntensity', 'Cường độ sương mù đáy vực', e.abyssMistIntensity, 0, 2.5, 0.05)}
      ${rangeInput('presentation.environment.abyssEmberCount', 'Số tàn lửa bay từ vực', e.abyssEmberCount, 0, 48, 1)}
      ${rangeInput('presentation.environment.phaseAtmosphereShift', 'Độ chuyển sắc khí quyển theo pha', e.phaseAtmosphereShift, 0, 2.0, 0.05)}
    </div>
    <div class="form-grid">
      ${check('presentation.environment.battlementsEnabled', 'Hiển thị lỗ châu mai / tường thành cầu đá (battlementsEnabled)', e.battlementsEnabled)}
      ${check('presentation.environment.vistaRuinsEnabled', 'Hiển thị phế tích cầu cổ đằng xa (vistaRuinsEnabled)', e.vistaRuinsEnabled)}
      ${check('presentation.environment.bastionTurretsEnabled', 'Hiển thị tháp canh bên sườn Thành Lũy (bastionTurretsEnabled)', e.bastionTurretsEnabled)}
    </div>
  </article>
  <article class="panel" id="graphics-sanctum"><h3>Thánh Điện Sảnh & Màn hình Kết Quả 3D</h3>
    <div class="form-grid rules-grid">
      ${input('presentation.environment.sanctumBgColor', 'Màu nền Thánh Điện', e.sanctumBgColor, 'color')}
      ${input('presentation.environment.sanctumPillarTint', 'Màu cột đá Thánh Điện', e.sanctumPillarTint, 'color')}
      ${input('presentation.environment.sanctumCarpetColor', 'Màu thảm hoàng gia Thánh Điện', e.sanctumCarpetColor, 'color')}
      ${rangeInput('presentation.environment.sanctumRimEnergy', 'Đèn viền Thánh Điện', e.sanctumRimEnergy, 0, 3, 0.01)}
      ${rangeInput('presentation.environment.sanctumMedallionGlow', 'Ánh sáng huy hiệu Thánh Điện', e.sanctumMedallionGlow, 0, 4, 0.05)}
      ${rangeInput('presentation.environment.sanctumWindowGlow', 'Độ sáng kính màu Gothic', e.sanctumWindowGlow, 0, 4, 0.05)}
      ${rangeInput('presentation.environment.sanctumGodRayIntensity', 'Cường độ luồng sáng God-Ray', e.sanctumGodRayIntensity, 0, 2.5, 0.05)}
      ${input('presentation.environment.sanctumCrestGemColor', 'Màu ngọc gia huy', e.sanctumCrestGemColor, 'color')}
      ${input('presentation.environment.sanctumCrestRimColor', 'Màu viền gia huy', e.sanctumCrestRimColor, 'color')}
      ${input('presentation.environment.sanctumSpotColor', 'Màu đèn chiếu sân khấu', e.sanctumSpotColor, 'color')}
      ${rangeInput('presentation.environment.sanctumSpotEnergy', 'Cường độ đèn chiếu', e.sanctumSpotEnergy, 0, 12, 0.1)}
      ${rangeInput('presentation.environment.draftTableGlow', 'Độ sáng bàn chiến thuật Draft', e.draftTableGlow, 0, 3, 0.05)}
      ${rangeInput('presentation.environment.draftTableSpeed', 'Tốc độ vân cổ ngữ bàn Draft', e.draftTableSpeed, 0, 3, 0.05)}
      ${rangeInput('presentation.environment.resultPodiumGlow', 'Độ sáng bục vinh danh Kết Quả', e.resultPodiumGlow, 0, 4, 0.05)}
    </div>
    <div class="form-grid">
      ${check('presentation.environment.sanctumVaultArchesEnabled', 'Hiển thị vòm cuốn Gothic trần Thánh Điện (sanctumVaultArchesEnabled)', e.sanctumVaultArchesEnabled)}
      ${check('presentation.environment.chest3dCeremonyEnabled', 'Bật nghi thức mở Rương 3D tại Thánh Điện (chest3dCeremonyEnabled)', e.chest3dCeremonyEnabled)}
    </div>
  </article>`;
}

/** Renders Camera, Combat Juice, Shader/Card Foil, Spell 3D VFX, Combat UI, and Campaign 3D map controls for the VFX tab. */
export function cameraAndJuiceEditor(c: ContentConfig): string {
  const p = presentationOf(c);
  const cam = p.camera;
  const j = p.juice;
  const cmp = p.campaign;
  const svMap = p.spellVfx;
  const cui = p.combatUi;
  return `<article class="panel" id="graphics-juice-presets">
    <h3>Preset Camera & Cảm giác Chiến đấu (Juice)</h3>
    <div class="preset-bar">${JUICE_PRESET_META.map(
      (pr) =>
        `<button type="button" class="preset-btn" data-juice-preset="${pr.id}"><span>${esc(pr.label)}</span><small class="muted">${esc(pr.desc)}</small></button>`,
    ).join('')}</div>
  </article>
  <article class="panel" id="graphics-camera"><h3>Camera Chiến Trường 3D</h3>
    <div class="form-grid rules-grid">
      ${rangeInput('presentation.camera.baseDistance', 'Khoảng cách camera gốc', cam.baseDistance, 14, 38, 0.5, 'm')}
      ${rangeInput('presentation.camera.pitchDeg', 'Góc chúc camera', cam.pitchDeg, 30, 75, 0.5, '°')}
      ${rangeInput('presentation.camera.fovDeg', 'Góc nhìn (FOV)', cam.fovDeg, 25, 70, 0.5, '°')}
      ${rangeInput('presentation.camera.zoomMin', 'Zoom gần nhất', cam.zoomMin, 0.5, 1.0, 0.01, '×')}
      ${rangeInput('presentation.camera.zoomMax', 'Zoom xa nhất', cam.zoomMax, 1.0, 1.85, 0.01, '×')}
      ${rangeInput('presentation.camera.panLimitX', 'Giới hạn kéo ngang X', cam.panLimitX, 0, 12, 0.1, 'm')}
      ${rangeInput('presentation.camera.autoFocusWeight', 'Độ bám giao tranh tự động', cam.autoFocusWeight, 0, 0.8, 0.01)}
      ${rangeInput('presentation.camera.shakeScale', 'Cường độ rung màn hình', cam.shakeScale, 0, 2.5, 0.05, '×')}
      ${rangeInput('presentation.camera.punchFovKickDeg', 'Độ giật FOV khi tung đòn', cam.punchFovKickDeg, 0, 6, 0.1, '°')}
      ${rangeInput('presentation.camera.victoryZoom', 'Zoom kết thúc trận', cam.victoryZoom, 0.5, 1.1, 0.01, '×')}
      ${rangeInput('presentation.camera.victoryPitchDeg', 'Góc camera kết thúc trận', cam.victoryPitchDeg, 25, 70, 0.5, '°')}
    </div>
  </article>
  <article class="panel" id="graphics-juice"><h3>Cảm Giác Chiến Đấu, Shader Pha Lê & Lá Bài Foil</h3>
    <div class="form-grid rules-grid">
      ${rangeInput('presentation.juice.hitStopScale', 'Hit-stop khi ra đòn mạnh', j.hitStopScale, 0, 2.5, 0.05, '×')}
      ${rangeInput('presentation.juice.critThreshold', 'Ngưỡng sát thương Chí mạng', j.critThreshold, 10, 1000, 1, 'HP')}
      ${input('presentation.juice.critColor', 'Màu số Chí mạng', j.critColor, 'color')}
      ${rangeInput('presentation.juice.floatingTextScale', 'Kích thước số sát thương nổi', j.floatingTextScale, 0.5, 2.0, 0.05, '×')}
      ${rangeInput('presentation.juice.contactShadowAlpha', 'Độ đậm bóng chân tướng', j.contactShadowAlpha, 0, 0.9, 0.01)}
      ${rangeInput('presentation.juice.starScales.0', 'Tỷ lệ kích thước 1★', j.starScales[0], 0.5, 2.5, 0.01, '×')}
      ${rangeInput('presentation.juice.starScales.1', 'Tỷ lệ kích thước 2★', j.starScales[1], 0.5, 2.5, 0.01, '×')}
      ${rangeInput('presentation.juice.starScales.2', 'Tỷ lệ kích thước 3★', j.starScales[2], 0.5, 2.5, 0.01, '×')}
      ${rangeInput('presentation.juice.towerSmokeHpRatio', 'Ngưỡng HP trụ bốc khói', j.towerSmokeHpRatio, 0.1, 0.95, 0.01)}
      ${rangeInput('presentation.juice.towerCrackHpRatio', 'Ngưỡng HP trụ nứt vỡ', j.towerCrackHpRatio, 0.05, 0.9, 0.01)}
      ${rangeInput('presentation.juice.coreDangerHpRatio', 'Ngưỡng HP lõi báo nguy', j.coreDangerHpRatio, 0.05, 0.8, 0.01)}
      ${rangeInput('presentation.juice.spellEdgeTintAlpha', 'Độ đậm viền màn hình khi niệm phép', j.spellEdgeTintAlpha, 0, 0.75, 0.01)}
      ${rangeInput('presentation.juice.towerHaloSpeed', 'Tốc độ vòng hào quang trụ', j.towerHaloSpeed, 0, 6, 0.05)}
      ${rangeInput('presentation.juice.crystalFresnelPower', 'Độ sắc viền Fresnel pha lê', j.crystalFresnelPower, 0.5, 6, 0.05)}
      ${rangeInput('presentation.juice.crystalPulseSpeed', 'Nhịp đập pha lê lõi', j.crystalPulseSpeed, 0, 8, 0.05)}
      ${rangeInput('presentation.juice.coreGlowEnergy', 'Năng lượng phát sáng lõi', j.coreGlowEnergy, 0, 6, 0.05)}
      ${rangeInput('presentation.juice.portraitRimIntensity', 'Viền sáng chân dung 3D', j.portraitRimIntensity, 0, 8, 0.05)}
      ${rangeInput('presentation.juice.cardHoloStrength', 'Độ óng ánh thẻ Holo', j.cardHoloStrength, 0, 1, 0.01)}
      ${rangeInput('presentation.juice.cardFoilSpeed', 'Tốc độ ánh kim thẻ bài', j.cardFoilSpeed, 0, 3, 0.05)}
      ${rangeInput('presentation.juice.star3AuraIntensity', 'Cường độ hào quang tướng 3★', j.star3AuraIntensity, 0, 5, 0.05)}
      ${rangeInput('presentation.juice.towerRuneGlow', 'Độ sáng rãnh Rune thân trụ', j.towerRuneGlow, 0, 5, 0.05)}
      ${rangeInput('presentation.juice.unitAuraIntensity', 'Độ sáng vòng hào quang chân tướng', j.unitAuraIntensity, 0, 3, 0.01)}
      ${rangeInput('presentation.juice.weaponVfxScale', 'Tỷ lệ hiệu ứng đòn đánh vũ khí', j.weaponVfxScale, 0.5, 2.0, 0.05, '×')}
      ${rangeInput('presentation.juice.coreAstrolabeSpeed', 'Tốc độ vòng thiên văn Lõi (Astrolabe)', j.coreAstrolabeSpeed, 0, 6, 0.05)}
      ${rangeInput('presentation.juice.groundScorchIntensity', 'Độ đậm vết cháy sém mặt đất', j.groundScorchIntensity, 0, 3, 0.05)}
      ${rangeInput('presentation.juice.portraitOriginTintStrength', 'Cường độ ánh màu Tộc nền chân dung', j.portraitOriginTintStrength, 0, 2.5, 0.05)}
      ${rangeInput('presentation.juice.portraitBackdropVignette', 'Độ tối viền Vignette chân dung 3D', j.portraitBackdropVignette, 0, 1, 0.02)}
      ${rangeInput('presentation.juice.cardFlipSpeed', 'Tốc độ lật thẻ 3D', j.cardFlipSpeed, 0.35, 3.0, 0.05, '×')}
      ${rangeInput('presentation.juice.cardFlipPerspective', 'Độ sâu phối cảnh lật thẻ 3D', j.cardFlipPerspective, 0.05, 0.85, 0.01)}
      ${rangeInput('presentation.juice.cardFlipFoilIntensity', 'Độ rực ánh kim lật thẻ (Foil)', j.cardFlipFoilIntensity, 0, 2.0, 0.02)}
      ${rangeInput('presentation.juice.cardFlipEdgeThickness', 'Độ dày cạnh thẻ khi lật 3D', j.cardFlipEdgeThickness, 0, 0.12, 0.001)}
      ${rangeInput('presentation.juice.cardFlipLiftPx', 'Độ nhấc thẻ khi lật (Lift)', j.cardFlipLiftPx, 0, 32, 0.5, 'px')}
      ${rangeInput('presentation.juice.cardTiltStrength', 'Độ nghiêng thẻ 3D theo cảm ứng (Tilt)', j.cardTiltStrength, 0, 0.6, 0.01)}
      ${rangeInput('presentation.juice.mergeAscensionIntensity', 'Cường độ thăng hoa ghép sao (Ascension)', j.mergeAscensionIntensity, 0, 3, 0.05)}
      ${rangeInput('presentation.juice.overtimeEdgeIntensity', 'Cường độ viền rực lửa Hiệp Phụ (Overtime)', j.overtimeEdgeIntensity, 0, 3, 0.05)}
      ${rangeInput('presentation.juice.unitDissolveDuration', 'Thời lượng tan biến tướng tử trận', j.unitDissolveDuration, 0.15, 1.5, 0.05, 's')}
      ${rangeInput('presentation.juice.unitDissolveEdgeGlow', 'Độ rực viền tan biến (Dissolve Glow)', j.unitDissolveEdgeGlow, 0, 4.0, 0.05)}
      ${rangeInput('presentation.juice.collapseVfxScale', 'Tỷ lệ hiệu ứng sụp đổ Trụ & Lõi', j.collapseVfxScale, 0.5, 2.0, 0.05, '×')}
      ${rangeInput('presentation.juice.vsIntroSlamScale', 'Cường độ va chạm mở màn VS Intro', j.vsIntroSlamScale, 0, 2.0, 0.05, '×')}
    </div>
    <div class="form-grid">
      ${check('presentation.juice.contactShadowEnabled', 'Hiển thị bóng chân tiếp xúc dưới tướng (contactShadowEnabled)', j.contactShadowEnabled)}
      ${check('presentation.juice.cardFoilEpicEnabled', 'Bật hiệu ứng Foil/Holo trên thẻ sử thi (cardFoilEpicEnabled)', j.cardFoilEpicEnabled)}
      ${check('presentation.juice.towerBannersEnabled', 'Hiển thị cờ hiệu & gờ đồng trên Trụ (towerBannersEnabled)', j.towerBannersEnabled)}
    </div>
  </article>
  <article class="panel" id="graphics-spell-vfx">
    <div class="section-title">
      <div><h3>Kịch bản 3D & Cảm giác Rung/Hit-Stop 8 Phép Thuật — Castle Crush</h3><p class="muted">Điều chỉnh quỹ đạo phóng vòm 3D, tỷ lệ hiệu ứng, độ rung chấn màn hình, hit-stop, giật zoom và trộn âm cho từng phép.</p></div>
      ${resetButton('vfx:spells', '↺ Mặc định VFX Phép')}
    </div>
    ${SPELL_VFX_IDS.map((id) => {
      const sv = svMap[id];
      const sp = SPELLS[id];
      return `<details class="config-card spell-vfx-card" ${id === 'fire' || id === 'lightning' ? 'open' : ''}>
        <summary><span class="spell-vfx-icon">${esc(sp.icon)}</span> <b>${esc(sp.name)}</b> <code>${esc(id)}</code> · <small class="muted">${sv.launchArc ? `Vòm ${sv.arcApex}m` : 'Giáng thẳng'} · Rung ${sv.trauma} · Hit-stop ${sv.hitStopSec}s</small></summary>
        ${check(`presentation.spellVfx.${id}.launchArc`, 'Bắn đạn đạo vòm 3D từ Lõi/Trụ tới điểm rơi (launchArc)', sv.launchArc)}
        <div class="form-grid rules-grid">
          ${rangeInput(`presentation.spellVfx.${id}.arcApex`, 'Đỉnh vòm đạn đạo (arcApex)', sv.arcApex, 0.5, 8.0, 0.05, 'm')}
          ${rangeInput(`presentation.spellVfx.${id}.scale`, 'Tỷ lệ kích thước VFX (scale)', sv.scale, 0.5, 2.5, 0.05, '×')}
          ${rangeInput(`presentation.spellVfx.${id}.trauma`, 'Cường độ chấn động (trauma)', sv.trauma, 0, 1.0, 0.01)}
          ${rangeInput(`presentation.spellVfx.${id}.hitStopSec`, 'Đứng hình Hit-Stop', sv.hitStopSec, 0, 0.2, 0.005, 's')}
          ${rangeInput(`presentation.spellVfx.${id}.cameraPunch`, 'Giật zoom Camera (cameraPunch)', sv.cameraPunch, 0.85, 1.0, 0.005, '×')}
          ${rangeInput(`presentation.spellVfx.${id}.sfxDb`, 'Âm lượng nổ phép (sfxDb)', sv.sfxDb, -24, 6, 0.5, 'dB')}
          ${rangeInput(`presentation.spellVfx.${id}.duckDb`, 'Hạ BGM khi nổ (duckDb)', sv.duckDb, -18, 0, 0.5, 'dB')}
        </div>
      </details>`;
    }).join('')}
  </article>
  <article class="panel" id="graphics-combat-ui">
    <div class="section-title">
      <div><h3>Thanh Máu 3D, Biểu Tượng Hiệu Ứng & Vùng Thả Chiến Thuật — TFT / Liên Quân</h3><p class="muted">Màu thanh máu/lá chắn 3D, vạch chia HP, thanh nạp kỹ năng, icon trạng thái, băng rôn hô chiêu và màu vùng kéo-thả trên sàn đấu.</p></div>
      ${resetButton('vfx:combatUi', '↺ Mặc định Combat UI')}
    </div>
    <div class="form-grid rules-grid">
      ${input('presentation.combatUi.allyHpColor', 'Màu thanh máu Đồng minh', cui.allyHpColor, 'color')}
      ${input('presentation.combatUi.enemyHpColor', 'Màu thanh máu Kẻ địch', cui.enemyHpColor, 'color')}
      ${input('presentation.combatUi.shieldBarColor', 'Màu thanh Lá chắn (Shield)', cui.shieldBarColor, 'color')}
      ${input('presentation.combatUi.deployValidColor', 'Màu vùng thả hợp lệ', cui.deployValidColor, 'color')}
      ${input('presentation.combatUi.deployInvalidColor', 'Màu vùng thả bị chặn', cui.deployInvalidColor, 'color')}
      ${input('presentation.combatUi.laneHighlightColor', 'Màu sáng làn đang chọn', cui.laneHighlightColor, 'color')}
      ${rangeInput('presentation.combatUi.hpTickStep', 'Mốc vạch chia thanh máu', cui.hpTickStep, 100, 1000, 25, 'HP')}
      ${rangeInput('presentation.combatUi.heroCalloutMax', 'Số băng rôn chiêu thức tối đa', cui.heroCalloutMax, 0, 10, 1)}
      ${rangeInput('presentation.combatUi.heroCalloutCooldownSec', 'Hồi băng rôn chiêu thức', cui.heroCalloutCooldownSec, 0, 10, 0.1, 's')}
      ${rangeInput('presentation.combatUi.manaBarGlow', 'Độ phát sáng thanh Mana chất lỏng', cui.manaBarGlow, 0, 3, 0.05)}
      ${rangeInput('presentation.combatUi.sidePillarDetail', 'Độ chi tiết cột trụ viền HUD hai bên', cui.sidePillarDetail, 0, 1.5, 0.05)}
      ${rangeInput('presentation.combatUi.deckGridColumns', 'Số cột Kho Thẻ Bộ Bài (0 = Tự động Mobile)', cui.deckGridColumns, 0, 8, 1)}
      ${rangeInput('presentation.combatUi.mobileTouchScale', 'Tỷ lệ vùng chạm & nút Mobile', cui.mobileTouchScale, 0.85, 1.35, 0.05, '×')}
      ${rangeInput('presentation.combatUi.longPressPreviewSec', 'Thời gian nhấn giữ xem thông tin thẻ', cui.longPressPreviewSec, 0, 1.5, 0.01, 's')}
      ${rangeInput('presentation.combatUi.ultCutinCooldownSec', 'Hồi chiêu khung cắt cảnh Tuyệt Kỹ (Cut-in)', cui.ultCutinCooldownSec, 0, 15, 0.1, 's')}
      ${rangeInput('presentation.combatUi.sceneTransitionSec', 'Thời lượng chuyển cảnh mượt', cui.sceneTransitionSec, 0, 0.35, 0.01, 's')}
    </div>
    <div class="form-grid">
      ${check('presentation.combatUi.showSkillBars', 'Hiển thị thanh nạp Kỹ năng dưới thanh máu 3D (showSkillBars)', cui.showSkillBars)}
      ${check('presentation.combatUi.showStatusIcons', 'Hiển thị biểu tượng trạng thái Choáng/Băng/Khiên trên đầu tướng (showStatusIcons)', cui.showStatusIcons)}
      ${check('presentation.combatUi.cancelZoneEnabled', 'Hiển thị vùng hủy kéo-thả thẻ bài (cancelZoneEnabled)', cui.cancelZoneEnabled)}
    </div>
  </article>
  <article class="panel" id="graphics-campaign"><h3>Bản đồ Chiến dịch 3D (Campaign Presentation)</h3>
    <div class="form-grid rules-grid">
      ${input('presentation.campaign.chapter1Tint', 'Màu khí quyển Chương 1', cmp.chapter1Tint, 'color')}
      ${input('presentation.campaign.chapter2Tint', 'Màu khí quyển Chương 2', cmp.chapter2Tint, 'color')}
      ${rangeInput('presentation.campaign.leyLineSpeed', 'Tốc độ dòng mạch Ley Line', cmp.leyLineSpeed, 0, 5, 0.05)}
      ${rangeInput('presentation.campaign.bossAuraIntensity', 'Cường độ hào quang Boss', cmp.bossAuraIntensity, 0, 3, 0.05)}
      ${rangeInput('presentation.campaign.riverGlow', 'Độ phát sáng dòng sông Aether bản đồ', cmp.riverGlow, 0, 3, 0.05)}
      ${rangeInput('presentation.campaign.portalVortexSpeed', 'Tốc độ xoáy cổng dịch chuyển Chiến dịch', cmp.portalVortexSpeed, 0, 4, 0.05)}
    </div>
  </article>`;
}
