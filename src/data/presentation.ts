import { SPELLS, type SpellId } from './spells';

export type EnvironmentPresetId =
  'volcanic_citadel' | 'elyndra_sunlit' | 'void_nebula' | 'frost_aurora' | 'custom';

export type JuicePresetId = 'cinematic' | 'balanced' | 'esports_light';

export const SPELL_VFX_IDS: readonly SpellId[] = Object.freeze(Object.keys(SPELLS) as SpellId[]);

export interface SpellVfxProfile {
  launchArc: boolean;
  arcApex: number;
  scale: number;
  trauma: number;
  hitStopSec: number;
  cameraPunch: number;
  sfxDb: number;
  duckDb: number;
}

export const PRESENTATION_SCHEMA_VERSION = 9 as const;

export interface CombatUiPresentation {
  allyHpColor: string;
  enemyHpColor: string;
  shieldBarColor: string;
  hpTickStep: number;
  showSkillBars: boolean;
  showStatusIcons: boolean;
  deployValidColor: string;
  deployInvalidColor: string;
  laneHighlightColor: string;
  heroCalloutMax: number;
  heroCalloutCooldownSec: number;
  manaBarGlow: number;
  sidePillarDetail: number;
  deckGridColumns: number;
  mobileTouchScale: number;
  cancelZoneEnabled: boolean;
  longPressPreviewSec: number;
  ultCutinCooldownSec: number;
  sceneTransitionSec: number;
}

export interface EnvironmentPresentation {
  themePreset: EnvironmentPresetId;
  sunColor: string;
  sunEnergy: number;
  sunPitchDeg: number;
  sunYawDeg: number;
  rimColor: string;
  rimEnergy: number;
  ambientColor: string;
  ambientEnergy: number;
  skyEnergy: number;
  fogEnabled: boolean;
  fogColor: string;
  fogDensity: number;
  glowEnabled: boolean;
  glowIntensity: number;
  glowBloom: number;
  glowHdrThreshold: number;
  abyssBaseColor: string;
  abyssFlowColor: string;
  abyssEmission: number;
  bridgeStoneTint: string;
  laneStripTint: string;
  cliffTint: string;
  railBronzeColor: string;
  railRuneColor: string;
  railRuneSpeed: number;
  railRuneIntensity: number;
  crystalAllyColor: string;
  crystalEnemyColor: string;
  torchFlameColor: string;
  torchLightEnergy: number;
  torchEmberCount: number;
  sanctumBgColor: string;
  sanctumPillarTint: string;
  sanctumRimEnergy: number;
  cliffBasaltColor: string;
  cliffEmberGlow: number;
  battlementsEnabled: boolean;
  sanctumMedallionGlow: number;
  sanctumCrestGemColor: string;
  sanctumCrestRimColor: string;
  sanctumSpotColor: string;
  sanctumSpotEnergy: number;
  lavaBounceEnergy: number;
  spawnPortalGlow: number;
  vistaRuinsEnabled: boolean;
  sanctumWindowGlow: number;
  sanctumGodRayIntensity: number;
  sanctumCarpetColor: string;
  bastionPortalGlow: number;
  bastionTurretsEnabled: boolean;
  sanctumVaultArchesEnabled: boolean;
  chest3dCeremonyEnabled: boolean;
  draftTableGlow: number;
  draftTableSpeed: number;
  resultPodiumGlow: number;
  abyssMistIntensity: number;
  abyssEmberCount: number;
  phaseAtmosphereShift: number;
}

export interface JuicePresentation {
  hitStopScale: number;
  critThreshold: number;
  critColor: string;
  floatingTextScale: number;
  contactShadowEnabled: boolean;
  contactShadowAlpha: number;
  starScales: [number, number, number];
  towerSmokeHpRatio: number;
  towerCrackHpRatio: number;
  coreDangerHpRatio: number;
  spellEdgeTintAlpha: number;
  towerHaloSpeed: number;
  crystalFresnelPower: number;
  crystalPulseSpeed: number;
  coreGlowEnergy: number;
  portraitRimIntensity: number;
  cardFoilEpicEnabled: boolean;
  cardHoloStrength: number;
  cardFoilSpeed: number;
  star3AuraIntensity: number;
  towerRuneGlow: number;
  towerBannersEnabled: boolean;
  unitAuraIntensity: number;
  weaponVfxScale: number;
  coreAstrolabeSpeed: number;
  groundScorchIntensity: number;
  portraitOriginTintStrength: number;
  portraitBackdropVignette: number;
  cardFlipSpeed: number;
  cardFlipPerspective: number;
  cardFlipFoilIntensity: number;
  cardFlipEdgeThickness: number;
  cardFlipLiftPx: number;
  cardTiltStrength: number;
  mergeAscensionIntensity: number;
  overtimeEdgeIntensity: number;
  unitDissolveDuration: number;
  unitDissolveEdgeGlow: number;
  collapseVfxScale: number;
  vsIntroSlamScale: number;
}

export interface PresentationConfig {
  formation: {
    enabled: boolean;
    radius: number;
    laneRows: number;
    spacing: number;
    smoothing: number;
    modelScale: number;
  };
  environment: EnvironmentPresentation;
  camera: {
    baseDistance: number;
    pitchDeg: number;
    fovDeg: number;
    zoomMin: number;
    zoomMax: number;
    panLimitX: number;
    autoFocusWeight: number;
    shakeScale: number;
    punchFovKickDeg: number;
    victoryZoom: number;
    victoryPitchDeg: number;
  };
  juice: JuicePresentation;
  campaign: {
    chapter1Tint: string;
    chapter2Tint: string;
    leyLineSpeed: number;
    bossAuraIntensity: number;
    riverGlow: number;
    portalVortexSpeed: number;
  };
  spellVfx: Record<SpellId, SpellVfxProfile>;
  combatUi: CombatUiPresentation;
}

export const ENVIRONMENT_PRESETS: Record<
  Exclude<EnvironmentPresetId, 'custom'>,
  Partial<PresentationConfig['environment']>
> = {
  volcanic_citadel: {
    themePreset: 'volcanic_citadel',
    sunColor: '#FFF2D6',
    sunEnergy: 1.38,
    sunPitchDeg: 50,
    sunYawDeg: -30,
    rimColor: '#7DD3FC',
    rimEnergy: 0.48,
    ambientColor: '#8B7EC8',
    ambientEnergy: 0.85,
    skyEnergy: 0.95,
    fogEnabled: true,
    fogColor: '#1A1124',
    fogDensity: 0.0075,
    glowEnabled: true,
    glowIntensity: 0.48,
    glowBloom: 0.16,
    glowHdrThreshold: 0.88,
    abyssBaseColor: '#140D14',
    abyssFlowColor: '#EA580C',
    abyssEmission: 1.25,
    bridgeStoneTint: '#C4AC9A',
    laneStripTint: '#D4BEA8',
    cliffTint: '#4A3835',
    railBronzeColor: '#9A6B3B',
    railRuneColor: '#38BDF8',
    railRuneSpeed: 1.2,
    railRuneIntensity: 1.65,
    crystalAllyColor: '#38BDF8',
    crystalEnemyColor: '#FB7185',
    torchFlameColor: '#FB923C',
    torchLightEnergy: 2.2,
    torchEmberCount: 5,
    sanctumBgColor: '#120E1D',
    sanctumPillarTint: '#6E5D88',
    sanctumRimEnergy: 0.68,
    cliffBasaltColor: '#1C1720',
    cliffEmberGlow: 1.15,
    battlementsEnabled: true,
    sanctumMedallionGlow: 1.25,
    sanctumCrestGemColor: '#38BDF8',
    sanctumCrestRimColor: '#F59E0B',
    sanctumSpotColor: '#FEF08A',
    sanctumSpotEnergy: 4.6,
    lavaBounceEnergy: 1.35,
    spawnPortalGlow: 1.55,
    vistaRuinsEnabled: true,
    sanctumWindowGlow: 1.35,
    sanctumGodRayIntensity: 1.0,
    sanctumCarpetColor: '#6D1D3A',
    bastionPortalGlow: 1.45,
    bastionTurretsEnabled: true,
    sanctumVaultArchesEnabled: true,
    chest3dCeremonyEnabled: true,
    draftTableGlow: 1.15,
    draftTableSpeed: 1.0,
    resultPodiumGlow: 1.25,
    abyssMistIntensity: 1.0,
    abyssEmberCount: 18,
    phaseAtmosphereShift: 1.0,
  },
  elyndra_sunlit: {
    themePreset: 'elyndra_sunlit',
    sunColor: '#FFF6DE',
    sunEnergy: 1.55,
    sunPitchDeg: 54,
    sunYawDeg: -26,
    rimColor: '#38BDF8',
    rimEnergy: 0.55,
    ambientColor: '#98B4D4',
    ambientEnergy: 0.95,
    skyEnergy: 1.15,
    fogEnabled: true,
    fogColor: '#1D2C3A',
    fogDensity: 0.0055,
    glowEnabled: true,
    glowIntensity: 0.42,
    glowBloom: 0.14,
    glowHdrThreshold: 0.92,
    abyssBaseColor: '#0C4A6E',
    abyssFlowColor: '#0EA5E9',
    abyssEmission: 1.05,
    bridgeStoneTint: '#D9C3B0',
    laneStripTint: '#E7D5C3',
    cliffTint: '#7A6354',
    railBronzeColor: '#B88648',
    railRuneColor: '#0EA5E9',
    railRuneSpeed: 1.0,
    railRuneIntensity: 1.5,
    crystalAllyColor: '#38BDF8',
    crystalEnemyColor: '#FB7185',
    torchFlameColor: '#F59E0B',
    torchLightEnergy: 1.85,
    torchEmberCount: 4,
    sanctumBgColor: '#142330',
    sanctumPillarTint: '#8FA7BD',
    sanctumRimEnergy: 0.72,
    cliffBasaltColor: '#3B2F2A',
    cliffEmberGlow: 0.45,
    battlementsEnabled: true,
    sanctumMedallionGlow: 1.35,
    sanctumCrestGemColor: '#0EA5E9',
    sanctumCrestRimColor: '#FBBF24',
    sanctumSpotColor: '#FFF7D6',
    sanctumSpotEnergy: 5.0,
    lavaBounceEnergy: 0.65,
    spawnPortalGlow: 1.4,
    vistaRuinsEnabled: true,
    sanctumWindowGlow: 1.55,
    sanctumGodRayIntensity: 1.25,
    sanctumCarpetColor: '#1E3A8A',
    bastionPortalGlow: 1.35,
    bastionTurretsEnabled: true,
    sanctumVaultArchesEnabled: true,
    chest3dCeremonyEnabled: true,
    draftTableGlow: 1.1,
    draftTableSpeed: 0.95,
    resultPodiumGlow: 1.35,
    abyssMistIntensity: 0.65,
    abyssEmberCount: 10,
    phaseAtmosphereShift: 0.85,
  },
  void_nebula: {
    themePreset: 'void_nebula',
    sunColor: '#E9D5FF',
    sunEnergy: 1.22,
    sunPitchDeg: 48,
    sunYawDeg: -35,
    rimColor: '#C084FC',
    rimEnergy: 0.72,
    ambientColor: '#7E5CAD',
    ambientEnergy: 0.82,
    skyEnergy: 0.85,
    fogEnabled: true,
    fogColor: '#120A22',
    fogDensity: 0.009,
    glowEnabled: true,
    glowIntensity: 0.62,
    glowBloom: 0.22,
    glowHdrThreshold: 0.82,
    abyssBaseColor: '#0B0716',
    abyssFlowColor: '#9333EA',
    abyssEmission: 1.45,
    bridgeStoneTint: '#8F82A8',
    laneStripTint: '#A698BF',
    cliffTint: '#362A4D',
    railBronzeColor: '#7C638F',
    railRuneColor: '#C084FC',
    railRuneSpeed: 1.45,
    railRuneIntensity: 1.85,
    crystalAllyColor: '#60A5FA',
    crystalEnemyColor: '#F43F5E',
    torchFlameColor: '#A855F7',
    torchLightEnergy: 2.35,
    torchEmberCount: 6,
    sanctumBgColor: '#0F091B',
    sanctumPillarTint: '#6B5294',
    sanctumRimEnergy: 0.82,
    cliffBasaltColor: '#161024',
    cliffEmberGlow: 1.45,
    battlementsEnabled: true,
    sanctumMedallionGlow: 1.5,
    sanctumCrestGemColor: '#C084FC',
    sanctumCrestRimColor: '#F472B6',
    sanctumSpotColor: '#E9D5FF',
    sanctumSpotEnergy: 4.8,
    lavaBounceEnergy: 1.55,
    spawnPortalGlow: 1.75,
    vistaRuinsEnabled: true,
    sanctumWindowGlow: 1.6,
    sanctumGodRayIntensity: 0.95,
    sanctumCarpetColor: '#3B1554',
    bastionPortalGlow: 1.75,
    bastionTurretsEnabled: true,
    sanctumVaultArchesEnabled: true,
    chest3dCeremonyEnabled: true,
    draftTableGlow: 1.45,
    draftTableSpeed: 1.25,
    resultPodiumGlow: 1.55,
    abyssMistIntensity: 1.35,
    abyssEmberCount: 22,
    phaseAtmosphereShift: 1.2,
  },
  frost_aurora: {
    themePreset: 'frost_aurora',
    sunColor: '#E0F2FE',
    sunEnergy: 1.32,
    sunPitchDeg: 46,
    sunYawDeg: -22,
    rimColor: '#BAE6FD',
    rimEnergy: 0.65,
    ambientColor: '#7EA8CC',
    ambientEnergy: 0.92,
    skyEnergy: 1.05,
    fogEnabled: true,
    fogColor: '#102436',
    fogDensity: 0.0068,
    glowEnabled: true,
    glowIntensity: 0.52,
    glowBloom: 0.18,
    glowHdrThreshold: 0.86,
    abyssBaseColor: '#0B1B2B',
    abyssFlowColor: '#38BDF8',
    abyssEmission: 1.3,
    bridgeStoneTint: '#B8CBD8',
    laneStripTint: '#CDE0EC',
    cliffTint: '#465F73',
    railBronzeColor: '#6E8BA3',
    railRuneColor: '#38BDF8',
    railRuneSpeed: 1.1,
    railRuneIntensity: 1.75,
    crystalAllyColor: '#38BDF8',
    crystalEnemyColor: '#FB7185',
    torchFlameColor: '#38BDF8',
    torchLightEnergy: 2.05,
    torchEmberCount: 5,
    sanctumBgColor: '#0E1E2E',
    sanctumPillarTint: '#7C9BB3',
    sanctumRimEnergy: 0.74,
    cliffBasaltColor: '#182A3A',
    cliffEmberGlow: 0.85,
    battlementsEnabled: true,
    sanctumMedallionGlow: 1.3,
    sanctumCrestGemColor: '#7DD3FC',
    sanctumCrestRimColor: '#BAE6FD',
    sanctumSpotColor: '#E0F2FE',
    sanctumSpotEnergy: 4.4,
    lavaBounceEnergy: 1.1,
    spawnPortalGlow: 1.6,
    vistaRuinsEnabled: true,
    sanctumWindowGlow: 1.45,
    sanctumGodRayIntensity: 1.1,
    sanctumCarpetColor: '#163E5C',
    bastionPortalGlow: 1.55,
    bastionTurretsEnabled: true,
    sanctumVaultArchesEnabled: true,
    chest3dCeremonyEnabled: true,
    draftTableGlow: 1.25,
    draftTableSpeed: 1.05,
    resultPodiumGlow: 1.35,
    abyssMistIntensity: 1.15,
    abyssEmberCount: 14,
    phaseAtmosphereShift: 0.95,
  },
};

export const JUICE_PRESETS: Record<
  JuicePresetId,
  { camera: Partial<PresentationConfig['camera']>; juice: Partial<PresentationConfig['juice']> }
> = {
  cinematic: {
    camera: {
      shakeScale: 1.35,
      punchFovKickDeg: 2.8,
      autoFocusWeight: 0.28,
    },
    juice: {
      hitStopScale: 1.35,
      floatingTextScale: 1.15,
      contactShadowAlpha: 0.48,
      spellEdgeTintAlpha: 0.35,
      towerRuneGlow: 2.1,
      towerBannersEnabled: true,
      unitAuraIntensity: 1.45,
      weaponVfxScale: 1.15,
      coreAstrolabeSpeed: 1.65,
      groundScorchIntensity: 1.35,
      portraitOriginTintStrength: 1.1,
      portraitBackdropVignette: 0.58,
      cardFlipSpeed: 0.85,
      cardFlipPerspective: 0.48,
      cardFlipFoilIntensity: 1.15,
      cardFlipEdgeThickness: 0.048,
      cardFlipLiftPx: 16.0,
      cardTiltStrength: 0.32,
      mergeAscensionIntensity: 1.65,
      overtimeEdgeIntensity: 1.65,
      unitDissolveDuration: 0.8,
      unitDissolveEdgeGlow: 2.8,
      collapseVfxScale: 1.35,
      vsIntroSlamScale: 1.35,
    },
  },
  balanced: {
    camera: {
      shakeScale: 1.0,
      punchFovKickDeg: 1.8,
      autoFocusWeight: 0.22,
    },
    juice: {
      hitStopScale: 1.0,
      floatingTextScale: 1.0,
      contactShadowAlpha: 0.42,
      spellEdgeTintAlpha: 0.26,
      towerRuneGlow: 1.75,
      towerBannersEnabled: true,
      unitAuraIntensity: 1.28,
      weaponVfxScale: 1.0,
      coreAstrolabeSpeed: 1.25,
      groundScorchIntensity: 1.0,
      portraitOriginTintStrength: 0.85,
      portraitBackdropVignette: 0.48,
      cardFlipSpeed: 1.0,
      cardFlipPerspective: 0.38,
      cardFlipFoilIntensity: 0.78,
      cardFlipEdgeThickness: 0.032,
      cardFlipLiftPx: 10.0,
      cardTiltStrength: 0.2,
      mergeAscensionIntensity: 1.25,
      overtimeEdgeIntensity: 1.25,
      unitDissolveDuration: 0.65,
      unitDissolveEdgeGlow: 2.2,
      collapseVfxScale: 1.0,
      vsIntroSlamScale: 1.0,
    },
  },
  esports_light: {
    camera: {
      shakeScale: 0.35,
      punchFovKickDeg: 0.5,
      autoFocusWeight: 0.1,
    },
    juice: {
      hitStopScale: 0.4,
      floatingTextScale: 0.9,
      contactShadowAlpha: 0.3,
      spellEdgeTintAlpha: 0.14,
      towerRuneGlow: 1.15,
      towerBannersEnabled: false,
      unitAuraIntensity: 1.05,
      weaponVfxScale: 0.85,
      coreAstrolabeSpeed: 0.65,
      groundScorchIntensity: 0.55,
      portraitOriginTintStrength: 0.65,
      portraitBackdropVignette: 0.35,
      cardFlipSpeed: 1.45,
      cardFlipPerspective: 0.22,
      cardFlipFoilIntensity: 0.35,
      cardFlipEdgeThickness: 0.016,
      cardFlipLiftPx: 4.0,
      cardTiltStrength: 0.08,
      mergeAscensionIntensity: 0.75,
      overtimeEdgeIntensity: 0.65,
      unitDissolveDuration: 0.35,
      unitDissolveEdgeGlow: 1.2,
      collapseVfxScale: 0.7,
      vsIntroSlamScale: 0.45,
    },
  },
};

export function defaultSpellVfx(): Record<SpellId, SpellVfxProfile> {
  return {
    wind: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.18,
      hitStopSec: 0,
      cameraPunch: 1.0,
      sfxDb: -2.5,
      duckDb: 0,
    },
    fire: {
      launchArc: false,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.44,
      hitStopSec: 0.05,
      cameraPunch: 0.955,
      sfxDb: -2.5,
      duckDb: -5.5,
    },
    lightning: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.48,
      hitStopSec: 0.06,
      cameraPunch: 0.955,
      sfxDb: -2.5,
      duckDb: -6.0,
    },
    ice: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.26,
      hitStopSec: 0.03,
      cameraPunch: 0.975,
      sfxDb: -2.5,
      duckDb: -3.5,
    },
    heal: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.08,
      hitStopSec: 0,
      cameraPunch: 1.0,
      sfxDb: -2.5,
      duckDb: 0,
    },
    shield: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.12,
      hitStopSec: 0,
      cameraPunch: 1.0,
      sfxDb: -2.5,
      duckDb: 0,
    },
    weaken: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.14,
      hitStopSec: 0,
      cameraPunch: 1.0,
      sfxDb: -2.5,
      duckDb: 0,
    },
    haste: {
      launchArc: true,
      arcApex: 2.65,
      scale: 1.0,
      trauma: 0.08,
      hitStopSec: 0,
      cameraPunch: 1.0,
      sfxDb: -2.5,
      duckDb: 0,
    },
  };
}

export function defaultCombatUi(): CombatUiPresentation {
  return {
    allyHpColor: '#2563EB',
    enemyHpColor: '#DC2626',
    shieldBarColor: '#F8FAFC',
    hpTickStep: 250,
    showSkillBars: true,
    showStatusIcons: true,
    deployValidColor: '#38BDF8',
    deployInvalidColor: '#EF4444',
    laneHighlightColor: '#FACC15',
    heroCalloutMax: 4,
    heroCalloutCooldownSec: 2.2,
    manaBarGlow: 1.15,
    sidePillarDetail: 1.0,
    deckGridColumns: 0,
    mobileTouchScale: 1.0,
    cancelZoneEnabled: true,
    longPressPreviewSec: 0.42,
    ultCutinCooldownSec: 4.5,
    sceneTransitionSec: 0.18,
  };
}

export function defaultPresentation(): PresentationConfig {
  return {
    formation: { enabled: true, radius: 0.6, laneRows: 3, spacing: 0.12, smoothing: 14, modelScale: 0.88 },
    environment: {
      ...(ENVIRONMENT_PRESETS.volcanic_citadel as PresentationConfig['environment']),
    },
    camera: {
      baseDistance: 24.0,
      pitchDeg: 52.0,
      fovDeg: 40.0,
      zoomMin: 0.8,
      zoomMax: 1.2,
      panLimitX: 5.0,
      autoFocusWeight: 0.22,
      shakeScale: 1.0,
      punchFovKickDeg: 1.8,
      victoryZoom: 0.8,
      victoryPitchDeg: 45.0,
    },
    juice: {
      hitStopScale: 1.0,
      critThreshold: 85,
      critColor: '#FDE047',
      floatingTextScale: 1.0,
      contactShadowEnabled: true,
      contactShadowAlpha: 0.42,
      starScales: [1.0, 1.15, 1.32],
      towerSmokeHpRatio: 0.68,
      towerCrackHpRatio: 0.5,
      coreDangerHpRatio: 0.35,
      spellEdgeTintAlpha: 0.26,
      towerHaloSpeed: 1.4,
      crystalFresnelPower: 2.4,
      crystalPulseSpeed: 2.6,
      coreGlowEnergy: 2.2,
      portraitRimIntensity: 3.2,
      cardFoilEpicEnabled: true,
      cardHoloStrength: 0.65,
      cardFoilSpeed: 0.45,
      star3AuraIntensity: 1.9,
      towerRuneGlow: 1.75,
      towerBannersEnabled: true,
      unitAuraIntensity: 1.28,
      weaponVfxScale: 1.0,
      coreAstrolabeSpeed: 1.25,
      groundScorchIntensity: 1.0,
      portraitOriginTintStrength: 0.85,
      portraitBackdropVignette: 0.48,
      cardFlipSpeed: 1.0,
      cardFlipPerspective: 0.38,
      cardFlipFoilIntensity: 0.78,
      cardFlipEdgeThickness: 0.032,
      cardFlipLiftPx: 10.0,
      cardTiltStrength: 0.2,
      mergeAscensionIntensity: 1.25,
      overtimeEdgeIntensity: 1.25,
      unitDissolveDuration: 0.65,
      unitDissolveEdgeGlow: 2.2,
      collapseVfxScale: 1.0,
      vsIntroSlamScale: 1.0,
    },
    campaign: {
      chapter1Tint: '#133429',
      chapter2Tint: '#170B24',
      leyLineSpeed: 1.2,
      bossAuraIntensity: 1.0,
      riverGlow: 1.15,
      portalVortexSpeed: 1.15,
    },
    spellVfx: defaultSpellVfx(),
    combatUi: defaultCombatUi(),
  };
}

/** Non-destructively backfill missing v19/v20/v21/v22/v23/v24/v25/v26 keys onto v1..v8 PresentationConfig objects. */
export function upgradePresentation(raw: unknown): PresentationConfig {
  const def = defaultPresentation();
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return def;
  const defined = <T extends object>(obj: T): Partial<T> =>
    Object.fromEntries(Object.entries(obj).filter(([, v]) => v !== undefined)) as Partial<T>;
  const r = structuredClone(raw) as Partial<PresentationConfig>;
  const rEnv =
    r.environment && typeof r.environment === 'object' && !Array.isArray(r.environment)
      ? defined(r.environment)
      : undefined;
  const envPreset =
    rEnv && typeof rEnv.themePreset === 'string' && Object.hasOwn(ENVIRONMENT_PRESETS, rEnv.themePreset)
      ? ENVIRONMENT_PRESETS[rEnv.themePreset as Exclude<EnvironmentPresetId, 'custom'>]
      : undefined;
  const rSpellVfx =
    r.spellVfx && typeof r.spellVfx === 'object' && !Array.isArray(r.spellVfx)
      ? (r.spellVfx as Partial<Record<SpellId, Partial<SpellVfxProfile>>>)
      : undefined;
  const spellVfx = { ...def.spellVfx };
  if (rSpellVfx) {
    for (const id of SPELL_VFX_IDS) {
      const entry = rSpellVfx[id];
      if (entry && typeof entry === 'object' && !Array.isArray(entry)) {
        spellVfx[id] = { ...def.spellVfx[id], ...defined(entry) };
      }
    }
  }
  const rJuice =
    r.juice && typeof r.juice === 'object' && !Array.isArray(r.juice) ? defined(r.juice) : undefined;
  return {
    formation:
      r.formation && typeof r.formation === 'object' && !Array.isArray(r.formation)
        ? { ...def.formation, ...defined(r.formation) }
        : def.formation,
    environment: rEnv ? { ...def.environment, ...envPreset, ...rEnv } : def.environment,
    camera:
      r.camera && typeof r.camera === 'object' && !Array.isArray(r.camera)
        ? { ...def.camera, ...defined(r.camera) }
        : def.camera,
    juice: rJuice
      ? {
          ...def.juice,
          ...rJuice,
          starScales: rJuice.starScales ?? def.juice.starScales,
        }
      : def.juice,
    campaign:
      r.campaign && typeof r.campaign === 'object' && !Array.isArray(r.campaign)
        ? { ...def.campaign, ...defined(r.campaign) }
        : def.campaign,
    spellVfx,
    combatUi:
      r.combatUi && typeof r.combatUi === 'object' && !Array.isArray(r.combatUi)
        ? { ...def.combatUi, ...defined(r.combatUi) }
        : def.combatUi,
  };
}

export const normalizePresentation = upgradePresentation;

export function presentationOf(content: { presentation?: PresentationConfig }) {
  return content.presentation ? upgradePresentation(content.presentation) : defaultPresentation();
}

export function validatePresentation(p: PresentationConfig) {
  const fail = (): never => {
    throw new Error('Cấu hình đội hình hiển thị không hợp lệ.');
  };
  const keys = (v: unknown, allowed: string[]) =>
    !!v &&
    typeof v === 'object' &&
    !Array.isArray(v) &&
    Object.keys(v).every((k) => allowed.includes(k)) &&
    allowed.every((k) => Object.hasOwn(v, k));
  const n = (v: unknown, min: number, max: number, integer = false) =>
    typeof v === 'number' && Number.isFinite(v) && v >= min && v <= max && (!integer || Number.isInteger(v));
  const hex = (v: unknown) => typeof v === 'string' && /^#[a-f\d]{6}$/i.test(v);

  if (!keys(p, ['formation', 'environment', 'camera', 'juice', 'campaign', 'spellVfx', 'combatUi'])) fail();

  const f = p.formation;
  if (
    !keys(f, ['enabled', 'radius', 'laneRows', 'spacing', 'smoothing', 'modelScale']) ||
    typeof f.enabled !== 'boolean' ||
    !n(f.radius, 0.35, 1) ||
    ![2, 3].includes(f.laneRows) ||
    !n(f.spacing, 0, 0.4) ||
    !n(f.smoothing, 1, 30) ||
    !n(f.modelScale, 0.6, 1.1)
  )
    fail();

  const e = p.environment;
  if (
    !keys(e, [
      'themePreset',
      'sunColor',
      'sunEnergy',
      'sunPitchDeg',
      'sunYawDeg',
      'rimColor',
      'rimEnergy',
      'ambientColor',
      'ambientEnergy',
      'skyEnergy',
      'fogEnabled',
      'fogColor',
      'fogDensity',
      'glowEnabled',
      'glowIntensity',
      'glowBloom',
      'glowHdrThreshold',
      'abyssBaseColor',
      'abyssFlowColor',
      'abyssEmission',
      'bridgeStoneTint',
      'laneStripTint',
      'cliffTint',
      'railBronzeColor',
      'railRuneColor',
      'railRuneSpeed',
      'railRuneIntensity',
      'crystalAllyColor',
      'crystalEnemyColor',
      'torchFlameColor',
      'torchLightEnergy',
      'torchEmberCount',
      'sanctumBgColor',
      'sanctumPillarTint',
      'sanctumRimEnergy',
      'cliffBasaltColor',
      'cliffEmberGlow',
      'battlementsEnabled',
      'sanctumMedallionGlow',
      'sanctumCrestGemColor',
      'sanctumCrestRimColor',
      'sanctumSpotColor',
      'sanctumSpotEnergy',
      'lavaBounceEnergy',
      'spawnPortalGlow',
      'vistaRuinsEnabled',
      'sanctumWindowGlow',
      'sanctumGodRayIntensity',
      'sanctumCarpetColor',
      'bastionPortalGlow',
      'bastionTurretsEnabled',
      'sanctumVaultArchesEnabled',
      'chest3dCeremonyEnabled',
      'draftTableGlow',
      'draftTableSpeed',
      'resultPodiumGlow',
      'abyssMistIntensity',
      'abyssEmberCount',
      'phaseAtmosphereShift',
    ]) ||
    !['volcanic_citadel', 'elyndra_sunlit', 'void_nebula', 'frost_aurora', 'custom'].includes(
      e.themePreset,
    ) ||
    !hex(e.sunColor) ||
    !n(e.sunEnergy, 0.2, 4) ||
    !n(e.sunPitchDeg, 15, 85) ||
    !n(e.sunYawDeg, -180, 180) ||
    !hex(e.rimColor) ||
    !n(e.rimEnergy, 0, 3) ||
    !hex(e.ambientColor) ||
    !n(e.ambientEnergy, 0, 3) ||
    !n(e.skyEnergy, 0.1, 3) ||
    typeof e.fogEnabled !== 'boolean' ||
    !hex(e.fogColor) ||
    !n(e.fogDensity, 0, 0.08) ||
    typeof e.glowEnabled !== 'boolean' ||
    !n(e.glowIntensity, 0, 2.5) ||
    !n(e.glowBloom, 0, 1) ||
    !n(e.glowHdrThreshold, 0.2, 3) ||
    !hex(e.abyssBaseColor) ||
    !hex(e.abyssFlowColor) ||
    !n(e.abyssEmission, 0, 4) ||
    !hex(e.bridgeStoneTint) ||
    !hex(e.laneStripTint) ||
    !hex(e.cliffTint) ||
    !hex(e.railBronzeColor) ||
    !hex(e.railRuneColor) ||
    !n(e.railRuneSpeed, 0, 5) ||
    !n(e.railRuneIntensity, 0, 4) ||
    !hex(e.crystalAllyColor) ||
    !hex(e.crystalEnemyColor) ||
    !hex(e.torchFlameColor) ||
    !n(e.torchLightEnergy, 0, 6) ||
    !n(e.torchEmberCount, 0, 24, true) ||
    !hex(e.sanctumBgColor) ||
    !hex(e.sanctumPillarTint) ||
    !n(e.sanctumRimEnergy, 0, 3) ||
    !hex(e.cliffBasaltColor) ||
    !n(e.cliffEmberGlow, 0, 4) ||
    typeof e.battlementsEnabled !== 'boolean' ||
    !n(e.sanctumMedallionGlow, 0, 4) ||
    !hex(e.sanctumCrestGemColor) ||
    !hex(e.sanctumCrestRimColor) ||
    !hex(e.sanctumSpotColor) ||
    !n(e.sanctumSpotEnergy, 0, 12) ||
    !n(e.lavaBounceEnergy, 0, 4) ||
    !n(e.spawnPortalGlow, 0, 4) ||
    typeof e.vistaRuinsEnabled !== 'boolean' ||
    !n(e.sanctumWindowGlow, 0, 4) ||
    !n(e.sanctumGodRayIntensity, 0, 2.5) ||
    !hex(e.sanctumCarpetColor) ||
    !n(e.bastionPortalGlow, 0, 4) ||
    typeof e.bastionTurretsEnabled !== 'boolean' ||
    typeof e.sanctumVaultArchesEnabled !== 'boolean' ||
    typeof e.chest3dCeremonyEnabled !== 'boolean' ||
    !n(e.draftTableGlow, 0, 3) ||
    !n(e.draftTableSpeed, 0, 3) ||
    !n(e.resultPodiumGlow, 0, 4) ||
    !n(e.abyssMistIntensity, 0, 2.5) ||
    !n(e.abyssEmberCount, 0, 48, true) ||
    !n(e.phaseAtmosphereShift, 0, 2.0)
  )
    fail();

  const cam = p.camera;
  if (
    !keys(cam, [
      'baseDistance',
      'pitchDeg',
      'fovDeg',
      'zoomMin',
      'zoomMax',
      'panLimitX',
      'autoFocusWeight',
      'shakeScale',
      'punchFovKickDeg',
      'victoryZoom',
      'victoryPitchDeg',
    ]) ||
    !n(cam.baseDistance, 14, 38) ||
    !n(cam.pitchDeg, 30, 75) ||
    !n(cam.fovDeg, 25, 70) ||
    !n(cam.zoomMin, 0.5, 1.0) ||
    !n(cam.zoomMax, 1.0, 1.85) ||
    cam.zoomMin > cam.zoomMax ||
    !n(cam.panLimitX, 0, 12) ||
    !n(cam.autoFocusWeight, 0, 0.8) ||
    !n(cam.shakeScale, 0, 2.5) ||
    !n(cam.punchFovKickDeg, 0, 6) ||
    !n(cam.victoryZoom, 0.5, 1.1) ||
    !n(cam.victoryPitchDeg, 25, 70)
  )
    fail();

  const j = p.juice;
  if (
    !keys(j, [
      'hitStopScale',
      'critThreshold',
      'critColor',
      'floatingTextScale',
      'contactShadowEnabled',
      'contactShadowAlpha',
      'starScales',
      'towerSmokeHpRatio',
      'towerCrackHpRatio',
      'coreDangerHpRatio',
      'spellEdgeTintAlpha',
      'towerHaloSpeed',
      'crystalFresnelPower',
      'crystalPulseSpeed',
      'coreGlowEnergy',
      'portraitRimIntensity',
      'cardFoilEpicEnabled',
      'cardHoloStrength',
      'cardFoilSpeed',
      'star3AuraIntensity',
      'towerRuneGlow',
      'towerBannersEnabled',
      'unitAuraIntensity',
      'weaponVfxScale',
      'coreAstrolabeSpeed',
      'groundScorchIntensity',
      'portraitOriginTintStrength',
      'portraitBackdropVignette',
      'cardFlipSpeed',
      'cardFlipPerspective',
      'cardFlipFoilIntensity',
      'cardFlipEdgeThickness',
      'cardFlipLiftPx',
      'cardTiltStrength',
      'mergeAscensionIntensity',
      'overtimeEdgeIntensity',
      'unitDissolveDuration',
      'unitDissolveEdgeGlow',
      'collapseVfxScale',
      'vsIntroSlamScale',
    ]) ||
    !n(j.hitStopScale, 0, 2.5) ||
    !n(j.critThreshold, 10, 1000, true) ||
    !hex(j.critColor) ||
    !n(j.floatingTextScale, 0.5, 2.0) ||
    typeof j.contactShadowEnabled !== 'boolean' ||
    !n(j.contactShadowAlpha, 0, 0.9) ||
    !Array.isArray(j.starScales) ||
    j.starScales.length !== 3 ||
    !j.starScales.every((s) => n(s, 0.5, 2.5)) ||
    !n(j.towerSmokeHpRatio, 0.1, 0.95) ||
    !n(j.towerCrackHpRatio, 0.05, 0.9) ||
    !n(j.coreDangerHpRatio, 0.05, 0.8) ||
    !n(j.spellEdgeTintAlpha, 0, 0.75) ||
    !n(j.towerHaloSpeed, 0, 6) ||
    !n(j.crystalFresnelPower, 0.5, 6) ||
    !n(j.crystalPulseSpeed, 0, 8) ||
    !n(j.coreGlowEnergy, 0, 6) ||
    !n(j.portraitRimIntensity, 0, 8) ||
    typeof j.cardFoilEpicEnabled !== 'boolean' ||
    !n(j.cardHoloStrength, 0, 1) ||
    !n(j.cardFoilSpeed, 0, 3) ||
    !n(j.star3AuraIntensity, 0, 5) ||
    !n(j.towerRuneGlow, 0, 5) ||
    typeof j.towerBannersEnabled !== 'boolean' ||
    !n(j.unitAuraIntensity, 0, 3) ||
    !n(j.weaponVfxScale, 0.5, 2.0) ||
    !n(j.coreAstrolabeSpeed, 0, 6) ||
    !n(j.groundScorchIntensity, 0, 3) ||
    !n(j.portraitOriginTintStrength, 0, 2.5) ||
    !n(j.portraitBackdropVignette, 0, 1) ||
    !n(j.cardFlipSpeed, 0.35, 3.0) ||
    !n(j.cardFlipPerspective, 0.05, 0.85) ||
    !n(j.cardFlipFoilIntensity, 0.0, 2.0) ||
    !n(j.cardFlipEdgeThickness, 0, 0.12) ||
    !n(j.cardFlipLiftPx, 0, 32) ||
    !n(j.cardTiltStrength, 0, 0.6) ||
    !n(j.mergeAscensionIntensity, 0, 3) ||
    !n(j.overtimeEdgeIntensity, 0, 3) ||
    !n(j.unitDissolveDuration, 0.15, 1.5) ||
    !n(j.unitDissolveEdgeGlow, 0, 4.0) ||
    !n(j.collapseVfxScale, 0.5, 2.0) ||
    !n(j.vsIntroSlamScale, 0, 2.0)
  )
    fail();

  const camP = p.campaign;
  if (
    !keys(camP, [
      'chapter1Tint',
      'chapter2Tint',
      'leyLineSpeed',
      'bossAuraIntensity',
      'riverGlow',
      'portalVortexSpeed',
    ]) ||
    !hex(camP.chapter1Tint) ||
    !hex(camP.chapter2Tint) ||
    !n(camP.leyLineSpeed, 0, 5) ||
    !n(camP.bossAuraIntensity, 0, 3) ||
    !n(camP.riverGlow, 0, 3) ||
    !n(camP.portalVortexSpeed, 0, 4)
  )
    fail();

  const svMap = p.spellVfx;
  if (!keys(svMap, [...SPELL_VFX_IDS])) fail();
  for (const id of SPELL_VFX_IDS) {
    const sv = svMap[id];
    if (
      !keys(sv, [
        'launchArc',
        'arcApex',
        'scale',
        'trauma',
        'hitStopSec',
        'cameraPunch',
        'sfxDb',
        'duckDb',
      ]) ||
      typeof sv.launchArc !== 'boolean' ||
      !n(sv.arcApex, 0.5, 8.0) ||
      !n(sv.scale, 0.5, 2.5) ||
      !n(sv.trauma, 0, 1.0) ||
      !n(sv.hitStopSec, 0, 0.2) ||
      !n(sv.cameraPunch, 0.85, 1.0) ||
      !n(sv.sfxDb, -24, 6) ||
      !n(sv.duckDb, -18, 0)
    )
      fail();
  }

  const cui = p.combatUi;
  if (
    !keys(cui, [
      'allyHpColor',
      'enemyHpColor',
      'shieldBarColor',
      'hpTickStep',
      'showSkillBars',
      'showStatusIcons',
      'deployValidColor',
      'deployInvalidColor',
      'laneHighlightColor',
      'heroCalloutMax',
      'heroCalloutCooldownSec',
      'manaBarGlow',
      'sidePillarDetail',
      'deckGridColumns',
      'mobileTouchScale',
      'cancelZoneEnabled',
      'longPressPreviewSec',
      'ultCutinCooldownSec',
      'sceneTransitionSec',
    ]) ||
    !hex(cui.allyHpColor) ||
    !hex(cui.enemyHpColor) ||
    !hex(cui.shieldBarColor) ||
    !n(cui.hpTickStep, 100, 1000) ||
    typeof cui.showSkillBars !== 'boolean' ||
    typeof cui.showStatusIcons !== 'boolean' ||
    !hex(cui.deployValidColor) ||
    !hex(cui.deployInvalidColor) ||
    !hex(cui.laneHighlightColor) ||
    !n(cui.heroCalloutMax, 0, 10, true) ||
    !n(cui.heroCalloutCooldownSec, 0, 10) ||
    !n(cui.manaBarGlow, 0, 3) ||
    !n(cui.sidePillarDetail, 0, 1.5) ||
    !n(cui.deckGridColumns, 0, 8, true) ||
    !n(cui.mobileTouchScale, 0.85, 1.35) ||
    typeof cui.cancelZoneEnabled !== 'boolean' ||
    !n(cui.longPressPreviewSec, 0, 1.5) ||
    !n(cui.ultCutinCooldownSec, 0, 15) ||
    !n(cui.sceneTransitionSec, 0, 0.35)
  )
    fail();
}
