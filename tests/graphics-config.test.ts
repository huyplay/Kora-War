import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { GameDatabase } from '../server/database';
import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
import { defaultAudio, upgradeAudio } from '../src/data/media';
import {
  defaultPresentation,
  ENVIRONMENT_PRESETS,
  JUICE_PRESETS,
  normalizePresentation,
  PRESENTATION_SCHEMA_VERSION,
  SPELL_VFX_IDS,
  upgradePresentation,
  validatePresentation,
} from '../src/data/presentation';
import { migrateRuleModule, RULE_MODULE_VERSIONS, RULE_MODULES } from '../src/data/rule-modules';

test('presentation v9 validates defaults, v22/v23/v24/v25/v26 environment/juice/campaign/combatUi fields, spellVfx, ENVIRONMENT_PRESETS, JUICE_PRESETS, and rejects invalid fields', () => {
  assert.equal(PRESENTATION_SCHEMA_VERSION, 9);
  assert.equal(RULE_MODULE_VERSIONS.presentation, 9);
  assert.equal(RULE_MODULES.find((m) => m.id === 'presentation')?.schemaVersion, 9);
  const def = defaultPresentation();
  assert.doesNotThrow(() => validatePresentation(def));
  assert.equal(def.environment.lavaBounceEnergy, 1.35);
  assert.equal(def.environment.spawnPortalGlow, 1.55);
  assert.equal(def.environment.vistaRuinsEnabled, true);
  assert.equal(def.environment.sanctumWindowGlow, 1.35);
  assert.equal(def.environment.sanctumGodRayIntensity, 1.0);
  assert.equal(def.environment.sanctumCarpetColor, '#6D1D3A');
  assert.equal(def.environment.bastionPortalGlow, 1.45);
  assert.equal(def.environment.bastionTurretsEnabled, true);
  assert.equal(def.environment.sanctumVaultArchesEnabled, true);
  assert.equal(def.environment.chest3dCeremonyEnabled, true);
  assert.equal(def.environment.draftTableGlow, 1.15);
  assert.equal(def.environment.draftTableSpeed, 1.0);
  assert.equal(def.environment.resultPodiumGlow, 1.25);
  assert.equal(def.environment.abyssMistIntensity, 1.0);
  assert.equal(def.environment.abyssEmberCount, 18);
  assert.equal(def.environment.phaseAtmosphereShift, 1.0);
  assert.equal(def.juice.towerRuneGlow, 1.75);
  assert.equal(def.juice.towerBannersEnabled, true);
  assert.equal(def.juice.unitAuraIntensity, 1.28);
  assert.equal(def.juice.weaponVfxScale, 1.0);
  assert.equal(def.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(def.juice.groundScorchIntensity, 1.0);
  assert.equal(def.juice.portraitOriginTintStrength, 0.85);
  assert.equal(def.juice.portraitBackdropVignette, 0.48);
  assert.equal(def.juice.cardFlipSpeed, 1.0);
  assert.equal(def.juice.cardFlipPerspective, 0.38);
  assert.equal(def.juice.cardFlipFoilIntensity, 0.78);
  assert.equal(def.juice.cardFlipEdgeThickness, 0.032);
  assert.equal(def.juice.cardFlipLiftPx, 10.0);
  assert.equal(def.juice.cardTiltStrength, 0.2);
  assert.equal(def.juice.mergeAscensionIntensity, 1.25);
  assert.equal(def.juice.overtimeEdgeIntensity, 1.25);
  assert.equal(def.juice.unitDissolveDuration, 0.65);
  assert.equal(def.juice.unitDissolveEdgeGlow, 2.2);
  assert.equal(def.juice.collapseVfxScale, 1.0);
  assert.equal(def.juice.vsIntroSlamScale, 1.0);
  assert.equal(def.campaign.riverGlow, 1.15);
  assert.equal(def.campaign.portalVortexSpeed, 1.15);
  assert.equal(def.spellVfx.fire.launchArc, false);
  for (const id of SPELL_VFX_IDS) {
    if (id !== 'fire') assert.equal(def.spellVfx[id].launchArc, true);
    assert.equal(def.spellVfx[id].arcApex, 2.65);
    assert.equal(def.spellVfx[id].scale, 1.0);
    assert.equal(def.spellVfx[id].sfxDb, -2.5);
  }
  assert.equal(def.spellVfx.lightning.trauma, 0.48);
  assert.equal(def.spellVfx.fire.trauma, 0.44);
  assert.equal(def.spellVfx.ice.trauma, 0.26);
  assert.equal(def.spellVfx.wind.trauma, 0.18);
  assert.equal(def.spellVfx.shield.trauma, 0.12);
  assert.equal(def.spellVfx.weaken.trauma, 0.14);
  assert.equal(def.spellVfx.heal.trauma, 0.08);
  assert.equal(def.spellVfx.haste.trauma, 0.08);
  assert.equal(def.spellVfx.lightning.hitStopSec, 0.06);
  assert.equal(def.spellVfx.fire.hitStopSec, 0.05);
  assert.equal(def.spellVfx.ice.hitStopSec, 0.03);
  assert.equal(def.spellVfx.wind.hitStopSec, 0);
  assert.equal(def.spellVfx.lightning.cameraPunch, 0.955);
  assert.equal(def.spellVfx.fire.cameraPunch, 0.955);
  assert.equal(def.spellVfx.ice.cameraPunch, 0.975);
  assert.equal(def.spellVfx.heal.cameraPunch, 1.0);
  assert.equal(def.spellVfx.lightning.duckDb, -6.0);
  assert.equal(def.spellVfx.fire.duckDb, -5.5);
  assert.equal(def.spellVfx.ice.duckDb, -3.5);
  assert.equal(def.spellVfx.haste.duckDb, 0);
  assert.deepEqual(def.combatUi, {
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
  });

  for (const [id, preset] of Object.entries(ENVIRONMENT_PRESETS)) {
    const p = defaultPresentation();
    p.environment = { ...p.environment, ...preset };
    assert.equal(typeof preset.lavaBounceEnergy, 'number');
    assert.equal(typeof preset.spawnPortalGlow, 'number');
    assert.equal(preset.vistaRuinsEnabled, true);
    assert.equal(typeof preset.sanctumWindowGlow, 'number');
    assert.equal(typeof preset.sanctumGodRayIntensity, 'number');
    assert.equal(typeof preset.sanctumCarpetColor, 'string');
    assert.equal(typeof preset.bastionPortalGlow, 'number');
    assert.equal(preset.bastionTurretsEnabled, true);
    assert.equal(preset.sanctumVaultArchesEnabled, true);
    assert.equal(preset.chest3dCeremonyEnabled, true);
    assert.equal(typeof preset.draftTableGlow, 'number');
    assert.equal(typeof preset.draftTableSpeed, 'number');
    assert.equal(typeof preset.resultPodiumGlow, 'number');
    assert.equal(typeof preset.abyssMistIntensity, 'number');
    assert.equal(typeof preset.abyssEmberCount, 'number');
    assert.equal(typeof preset.phaseAtmosphereShift, 'number');
    assert.doesNotThrow(() => validatePresentation(p), `ENVIRONMENT_PRESETS.${id} should be valid`);
  }
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.abyssMistIntensity, 1.0);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.abyssEmberCount, 18);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.phaseAtmosphereShift, 1.0);
  assert.equal(ENVIRONMENT_PRESETS.elyndra_sunlit.abyssMistIntensity, 0.65);
  assert.equal(ENVIRONMENT_PRESETS.elyndra_sunlit.abyssEmberCount, 10);
  assert.equal(ENVIRONMENT_PRESETS.elyndra_sunlit.phaseAtmosphereShift, 0.85);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.abyssMistIntensity, 1.35);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.abyssEmberCount, 22);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.phaseAtmosphereShift, 1.2);
  assert.equal(ENVIRONMENT_PRESETS.frost_aurora.abyssMistIntensity, 1.15);
  assert.equal(ENVIRONMENT_PRESETS.frost_aurora.abyssEmberCount, 14);
  assert.equal(ENVIRONMENT_PRESETS.frost_aurora.phaseAtmosphereShift, 0.95);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.draftTableGlow, 1.15);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.draftTableSpeed, 1.0);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.resultPodiumGlow, 1.25);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.draftTableGlow, 1.45);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.draftTableSpeed, 1.25);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.resultPodiumGlow, 1.55);
  assert.equal(ENVIRONMENT_PRESETS.volcanic_citadel.bastionPortalGlow, 1.45);
  assert.equal(ENVIRONMENT_PRESETS.elyndra_sunlit.bastionPortalGlow, 1.35);
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.bastionPortalGlow, 1.75);
  assert.equal(ENVIRONMENT_PRESETS.frost_aurora.bastionPortalGlow, 1.55);
  assert.equal(ENVIRONMENT_PRESETS.elyndra_sunlit.sanctumCarpetColor, '#1E3A8A');
  assert.equal(ENVIRONMENT_PRESETS.void_nebula.sanctumCarpetColor, '#3B1554');
  assert.equal(ENVIRONMENT_PRESETS.frost_aurora.sanctumCarpetColor, '#163E5C');

  for (const [id, preset] of Object.entries(JUICE_PRESETS)) {
    const p = defaultPresentation();
    p.camera = { ...p.camera, ...preset.camera };
    p.juice = { ...p.juice, ...preset.juice };
    assert.equal(typeof preset.juice.towerRuneGlow, 'number');
    assert.equal(typeof preset.juice.towerBannersEnabled, 'boolean');
    assert.equal(typeof preset.juice.unitAuraIntensity, 'number');
    assert.equal(typeof preset.juice.weaponVfxScale, 'number');
    assert.equal(typeof preset.juice.coreAstrolabeSpeed, 'number');
    assert.equal(typeof preset.juice.groundScorchIntensity, 'number');
    assert.equal(typeof preset.juice.portraitOriginTintStrength, 'number');
    assert.equal(typeof preset.juice.portraitBackdropVignette, 'number');
    assert.equal(typeof preset.juice.cardFlipSpeed, 'number');
    assert.equal(typeof preset.juice.cardFlipPerspective, 'number');
    assert.equal(typeof preset.juice.cardFlipFoilIntensity, 'number');
    assert.equal(typeof preset.juice.cardFlipEdgeThickness, 'number');
    assert.equal(typeof preset.juice.cardFlipLiftPx, 'number');
    assert.equal(typeof preset.juice.cardTiltStrength, 'number');
    assert.equal(typeof preset.juice.mergeAscensionIntensity, 'number');
    assert.equal(typeof preset.juice.overtimeEdgeIntensity, 'number');
    assert.equal(typeof preset.juice.unitDissolveDuration, 'number');
    assert.equal(typeof preset.juice.unitDissolveEdgeGlow, 'number');
    assert.equal(typeof preset.juice.collapseVfxScale, 'number');
    assert.equal(typeof preset.juice.vsIntroSlamScale, 'number');
    assert.doesNotThrow(() => validatePresentation(p), `JUICE_PRESETS.${id} should be valid`);
  }
  assert.equal(JUICE_PRESETS.cinematic.juice.unitDissolveDuration, 0.8);
  assert.equal(JUICE_PRESETS.balanced.juice.unitDissolveDuration, 0.65);
  assert.equal(JUICE_PRESETS.esports_light.juice.unitDissolveDuration, 0.35);
  assert.equal(JUICE_PRESETS.cinematic.juice.unitDissolveEdgeGlow, 2.8);
  assert.equal(JUICE_PRESETS.balanced.juice.unitDissolveEdgeGlow, 2.2);
  assert.equal(JUICE_PRESETS.esports_light.juice.unitDissolveEdgeGlow, 1.2);
  assert.equal(JUICE_PRESETS.cinematic.juice.collapseVfxScale, 1.35);
  assert.equal(JUICE_PRESETS.balanced.juice.collapseVfxScale, 1.0);
  assert.equal(JUICE_PRESETS.esports_light.juice.collapseVfxScale, 0.7);
  assert.equal(JUICE_PRESETS.cinematic.juice.vsIntroSlamScale, 1.35);
  assert.equal(JUICE_PRESETS.balanced.juice.vsIntroSlamScale, 1.0);
  assert.equal(JUICE_PRESETS.esports_light.juice.vsIntroSlamScale, 0.45);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardFlipEdgeThickness, 0.048);
  assert.equal(JUICE_PRESETS.balanced.juice.cardFlipEdgeThickness, 0.032);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardFlipEdgeThickness, 0.016);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardFlipLiftPx, 16.0);
  assert.equal(JUICE_PRESETS.balanced.juice.cardFlipLiftPx, 10.0);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardFlipLiftPx, 4.0);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardTiltStrength, 0.32);
  assert.equal(JUICE_PRESETS.balanced.juice.cardTiltStrength, 0.2);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardTiltStrength, 0.08);
  assert.equal(JUICE_PRESETS.cinematic.juice.mergeAscensionIntensity, 1.65);
  assert.equal(JUICE_PRESETS.balanced.juice.mergeAscensionIntensity, 1.25);
  assert.equal(JUICE_PRESETS.esports_light.juice.mergeAscensionIntensity, 0.75);
  assert.equal(JUICE_PRESETS.cinematic.juice.overtimeEdgeIntensity, 1.65);
  assert.equal(JUICE_PRESETS.balanced.juice.overtimeEdgeIntensity, 1.25);
  assert.equal(JUICE_PRESETS.esports_light.juice.overtimeEdgeIntensity, 0.65);
  assert.equal(JUICE_PRESETS.cinematic.juice.towerBannersEnabled, true);
  assert.equal(JUICE_PRESETS.esports_light.juice.towerBannersEnabled, false);
  assert.equal(JUICE_PRESETS.cinematic.juice.coreAstrolabeSpeed, 1.65);
  assert.equal(JUICE_PRESETS.balanced.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(JUICE_PRESETS.esports_light.juice.coreAstrolabeSpeed, 0.65);
  assert.equal(JUICE_PRESETS.cinematic.juice.groundScorchIntensity, 1.35);
  assert.equal(JUICE_PRESETS.balanced.juice.groundScorchIntensity, 1.0);
  assert.equal(JUICE_PRESETS.esports_light.juice.groundScorchIntensity, 0.55);
  assert.equal(JUICE_PRESETS.cinematic.juice.portraitOriginTintStrength, 1.1);
  assert.equal(JUICE_PRESETS.balanced.juice.portraitOriginTintStrength, 0.85);
  assert.equal(JUICE_PRESETS.esports_light.juice.portraitOriginTintStrength, 0.65);
  assert.equal(JUICE_PRESETS.cinematic.juice.portraitBackdropVignette, 0.58);
  assert.equal(JUICE_PRESETS.balanced.juice.portraitBackdropVignette, 0.48);
  assert.equal(JUICE_PRESETS.esports_light.juice.portraitBackdropVignette, 0.35);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardFlipSpeed, 0.85);
  assert.equal(JUICE_PRESETS.balanced.juice.cardFlipSpeed, 1.0);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardFlipSpeed, 1.45);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardFlipPerspective, 0.48);
  assert.equal(JUICE_PRESETS.balanced.juice.cardFlipPerspective, 0.38);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardFlipPerspective, 0.22);
  assert.equal(JUICE_PRESETS.cinematic.juice.cardFlipFoilIntensity, 1.15);
  assert.equal(JUICE_PRESETS.balanced.juice.cardFlipFoilIntensity, 0.78);
  assert.equal(JUICE_PRESETS.esports_light.juice.cardFlipFoilIntensity, 0.35);

  for (const validCols of [0, 3, 6, 8]) {
    const p = defaultPresentation();
    p.combatUi.deckGridColumns = validCols;
    assert.doesNotThrow(() => validatePresentation(p));
  }
  for (const validTouch of [0.85, 1.0, 1.35]) {
    const p = defaultPresentation();
    p.combatUi.mobileTouchScale = validTouch;
    assert.doesNotThrow(() => validatePresentation(p));
  }

  const mutations: ((p: ReturnType<typeof defaultPresentation>) => void)[] = [
    (p) => {
      p.environment.sunEnergy = 10;
    },
    (p) => {
      p.environment.sunColor = 'red';
    },
    (p) => {
      (p.environment as { themePreset: string }).themePreset = 'unknown';
    },
    (p) => {
      p.environment.torchEmberCount = 1.5;
    },
    (p) => {
      p.camera.zoomMin = 1.3;
      p.camera.zoomMax = 1.1;
    },
    (p) => {
      p.camera.fovDeg = 120;
    },
    (p) => {
      p.juice.critThreshold = 10.5;
    },
    (p) => {
      p.juice.starScales = [1.0, 1.15] as unknown as [number, number, number];
    },
    (p) => {
      p.juice.spellEdgeTintAlpha = 0.9;
    },
    (p) => {
      p.environment.cliffEmberGlow = 5;
    },
    (p) => {
      p.environment.sanctumSpotEnergy = 20;
    },
    (p) => {
      p.juice.crystalFresnelPower = 0.2;
    },
    (p) => {
      p.juice.cardHoloStrength = 1.5;
    },
    (p) => {
      p.campaign.chapter1Tint = 'green';
    },
    (p) => {
      p.campaign.bossAuraIntensity = 4;
    },
    (p) => {
      p.spellVfx.fire.arcApex = 9.0;
    },
    (p) => {
      p.spellVfx.wind.scale = 0.2;
    },
    (p) => {
      p.spellVfx.lightning.trauma = 1.2;
    },
    (p) => {
      p.spellVfx.ice.hitStopSec = 0.25;
    },
    (p) => {
      p.spellVfx.fire.cameraPunch = 0.7;
    },
    (p) => {
      p.spellVfx.heal.sfxDb = 8;
    },
    (p) => {
      p.spellVfx.lightning.duckDb = 1;
    },
    (p) => {
      delete (p.spellVfx as Record<string, unknown>).haste;
    },
    (p) => {
      p.combatUi.allyHpColor = 'blue';
    },
    (p) => {
      p.combatUi.enemyHpColor = '#12345';
    },
    (p) => {
      p.combatUi.shieldBarColor = 'white';
    },
    (p) => {
      p.combatUi.deployValidColor = '#GGGGGG';
    },
    (p) => {
      p.combatUi.deployInvalidColor = '';
    },
    (p) => {
      p.combatUi.laneHighlightColor = 'yellow';
    },
    (p) => {
      p.combatUi.hpTickStep = 50;
    },
    (p) => {
      p.combatUi.heroCalloutMax = 2.5;
    },
    (p) => {
      p.combatUi.heroCalloutMax = 11;
    },
    (p) => {
      p.combatUi.heroCalloutCooldownSec = -0.1;
    },
    (p) => {
      (p.combatUi as unknown as { showSkillBars: unknown }).showSkillBars = 'yes';
    },
    (p) => {
      p.environment.lavaBounceEnergy = -0.1;
    },
    (p) => {
      p.environment.lavaBounceEnergy = 4.1;
    },
    (p) => {
      p.environment.spawnPortalGlow = -0.1;
    },
    (p) => {
      p.environment.spawnPortalGlow = 4.1;
    },
    (p) => {
      (p.environment as unknown as { vistaRuinsEnabled: unknown }).vistaRuinsEnabled = 'yes';
    },
    (p) => {
      p.environment.sanctumWindowGlow = -0.1;
    },
    (p) => {
      p.environment.sanctumWindowGlow = 4.5;
    },
    (p) => {
      p.environment.sanctumGodRayIntensity = -0.05;
    },
    (p) => {
      p.environment.sanctumGodRayIntensity = 2.6;
    },
    (p) => {
      p.environment.sanctumCarpetColor = 'crimson';
    },
    (p) => {
      p.environment.sanctumCarpetColor = '#12345';
    },
    (p) => {
      p.juice.towerRuneGlow = -0.1;
    },
    (p) => {
      p.juice.towerRuneGlow = 5.1;
    },
    (p) => {
      (p.juice as unknown as { towerBannersEnabled: unknown }).towerBannersEnabled = 1;
    },
    (p) => {
      p.juice.unitAuraIntensity = -0.1;
    },
    (p) => {
      p.juice.unitAuraIntensity = 3.1;
    },
    (p) => {
      p.juice.weaponVfxScale = 0.49;
    },
    (p) => {
      p.juice.weaponVfxScale = 2.05;
    },
    (p) => {
      p.environment.bastionPortalGlow = -0.1;
    },
    (p) => {
      p.environment.bastionPortalGlow = 4.1;
    },
    (p) => {
      (p.environment as unknown as { bastionTurretsEnabled: unknown }).bastionTurretsEnabled = 'yes';
    },
    (p) => {
      (p.environment as unknown as { sanctumVaultArchesEnabled: unknown }).sanctumVaultArchesEnabled = 1;
    },
    (p) => {
      (p.environment as unknown as { chest3dCeremonyEnabled: unknown }).chest3dCeremonyEnabled = null;
    },
    (p) => {
      p.juice.coreAstrolabeSpeed = -0.05;
    },
    (p) => {
      p.juice.coreAstrolabeSpeed = 6.1;
    },
    (p) => {
      p.juice.groundScorchIntensity = -0.1;
    },
    (p) => {
      p.juice.groundScorchIntensity = 3.1;
    },
    (p) => {
      p.juice.portraitOriginTintStrength = -0.01;
    },
    (p) => {
      p.juice.portraitOriginTintStrength = 2.55;
    },
    (p) => {
      p.juice.portraitBackdropVignette = -0.01;
    },
    (p) => {
      p.juice.portraitBackdropVignette = 1.05;
    },
    (p) => {
      p.combatUi.manaBarGlow = -0.1;
    },
    (p) => {
      p.combatUi.manaBarGlow = 3.1;
    },
    (p) => {
      p.combatUi.sidePillarDetail = -0.05;
    },
    (p) => {
      p.combatUi.sidePillarDetail = 1.55;
    },
    (p) => {
      p.juice.cardFlipSpeed = 0.34;
    },
    (p) => {
      p.juice.cardFlipSpeed = 3.05;
    },
    (p) => {
      p.juice.cardFlipPerspective = 0.04;
    },
    (p) => {
      p.juice.cardFlipPerspective = 0.86;
    },
    (p) => {
      p.juice.cardFlipFoilIntensity = -0.01;
    },
    (p) => {
      p.juice.cardFlipFoilIntensity = 2.05;
    },
    (p) => {
      p.combatUi.deckGridColumns = -1;
    },
    (p) => {
      p.combatUi.deckGridColumns = 9;
    },
    (p) => {
      p.combatUi.deckGridColumns = 4.5;
    },
    (p) => {
      p.combatUi.mobileTouchScale = 0.84;
    },
    (p) => {
      p.combatUi.mobileTouchScale = 1.36;
    },
    (p) => {
      (p.environment as unknown as Record<string, unknown>).unknownEnvKey = 1;
    },
    (p) => {
      (p.juice as unknown as Record<string, unknown>).unknownJuiceKey = 1;
    },
    (p) => {
      (p.combatUi as unknown as Record<string, unknown>).unknownCombatUiKey = 1;
    },
    (p) => {
      delete (p.juice as unknown as Record<string, unknown>).cardFlipSpeed;
    },
    (p) => {
      delete (p.combatUi as unknown as Record<string, unknown>).manaBarGlow;
    },
    (p) => {
      delete (p.combatUi as unknown as Record<string, unknown>).mobileTouchScale;
    },
    (p) => {
      p.environment.draftTableGlow = 99;
    },
    (p) => {
      p.environment.draftTableGlow = -0.05;
    },
    (p) => {
      p.environment.draftTableSpeed = -0.05;
    },
    (p) => {
      p.environment.draftTableSpeed = 3.05;
    },
    (p) => {
      p.environment.resultPodiumGlow = -0.05;
    },
    (p) => {
      p.environment.resultPodiumGlow = 4.05;
    },
    (p) => {
      p.juice.cardFlipEdgeThickness = 5;
    },
    (p) => {
      p.juice.cardFlipEdgeThickness = -0.001;
    },
    (p) => {
      p.juice.cardFlipEdgeThickness = 0.125;
    },
    (p) => {
      p.juice.cardFlipLiftPx = -0.5;
    },
    (p) => {
      p.juice.cardFlipLiftPx = 32.5;
    },
    (p) => {
      p.juice.cardTiltStrength = -0.01;
    },
    (p) => {
      p.juice.cardTiltStrength = 0.65;
    },
    (p) => {
      p.juice.mergeAscensionIntensity = -0.1;
    },
    (p) => {
      p.juice.mergeAscensionIntensity = 3.1;
    },
    (p) => {
      p.juice.overtimeEdgeIntensity = -0.1;
    },
    (p) => {
      p.juice.overtimeEdgeIntensity = 3.1;
    },
    (p) => {
      p.campaign.riverGlow = -0.1;
    },
    (p) => {
      p.campaign.riverGlow = 3.1;
    },
    (p) => {
      p.campaign.portalVortexSpeed = -0.1;
    },
    (p) => {
      p.campaign.portalVortexSpeed = 4.1;
    },
    (p) => {
      (p.combatUi as unknown as { cancelZoneEnabled: unknown }).cancelZoneEnabled = 'yes';
    },
    (p) => {
      p.combatUi.longPressPreviewSec = -1;
    },
    (p) => {
      p.combatUi.longPressPreviewSec = 1.55;
    },
    (p) => {
      p.combatUi.ultCutinCooldownSec = -0.1;
    },
    (p) => {
      p.combatUi.ultCutinCooldownSec = 15.1;
    },
    (p) => {
      delete (p.environment as unknown as Record<string, unknown>).draftTableGlow;
    },
    (p) => {
      delete (p.juice as unknown as Record<string, unknown>).cardFlipEdgeThickness;
    },
    (p) => {
      delete (p.campaign as unknown as Record<string, unknown>).riverGlow;
    },
    (p) => {
      delete (p.combatUi as unknown as Record<string, unknown>).longPressPreviewSec;
    },
    (p) => {
      p.environment.abyssMistIntensity = 99;
    },
    (p) => {
      p.environment.abyssMistIntensity = -0.05;
    },
    (p) => {
      p.environment.abyssMistIntensity = 2.55;
    },
    (p) => {
      p.environment.abyssEmberCount = -1;
    },
    (p) => {
      p.environment.abyssEmberCount = 49;
    },
    (p) => {
      p.environment.abyssEmberCount = 12.5;
    },
    (p) => {
      p.environment.phaseAtmosphereShift = -0.05;
    },
    (p) => {
      p.environment.phaseAtmosphereShift = 2.05;
    },
    (p) => {
      p.juice.unitDissolveDuration = 0.01;
    },
    (p) => {
      p.juice.unitDissolveDuration = 1.55;
    },
    (p) => {
      p.juice.unitDissolveEdgeGlow = -0.1;
    },
    (p) => {
      p.juice.unitDissolveEdgeGlow = 4.1;
    },
    (p) => {
      p.juice.collapseVfxScale = 0.45;
    },
    (p) => {
      p.juice.collapseVfxScale = 2.05;
    },
    (p) => {
      p.juice.vsIntroSlamScale = -0.05;
    },
    (p) => {
      p.juice.vsIntroSlamScale = 2.05;
    },
    (p) => {
      p.combatUi.sceneTransitionSec = 5;
    },
    (p) => {
      p.combatUi.sceneTransitionSec = -0.01;
    },
    (p) => {
      p.combatUi.sceneTransitionSec = 0.36;
    },
    (p) => {
      delete (p.environment as unknown as Record<string, unknown>).abyssMistIntensity;
    },
    (p) => {
      delete (p.juice as unknown as Record<string, unknown>).unitDissolveDuration;
    },
    (p) => {
      delete (p.combatUi as unknown as Record<string, unknown>).sceneTransitionSec;
    },
  ];
  for (const mutate of mutations) {
    const p = defaultPresentation();
    mutate(p);
    assert.throws(() => validatePresentation(p), /hiển thị/);
  }
});

test('presentation v1..v8 -> v9 migrations preserve custom fields while backfilling v19..v26 keys', (t) => {
  const v1 = {
    formation: {
      enabled: false,
      radius: 0.72,
      laneRows: 2,
      spacing: 0.2,
      smoothing: 18,
      modelScale: 0.95,
    },
  };
  const migrated = migrateRuleModule({ id: 'presentation', schemaVersion: 1, data: v1 });
  assert.equal(migrated.schemaVersion, 9);
  const p = migrated.data as ReturnType<typeof defaultPresentation>;
  assert.deepEqual(p.formation, v1.formation);
  assert.equal(p.environment.themePreset, 'volcanic_citadel');
  assert.equal(p.environment.cliffBasaltColor, '#1C1720');
  assert.equal(p.environment.lavaBounceEnergy, 1.35);
  assert.equal(p.environment.sanctumCarpetColor, '#6D1D3A');
  assert.equal(p.environment.bastionPortalGlow, 1.45);
  assert.equal(p.environment.draftTableGlow, 1.15);
  assert.equal(p.environment.draftTableSpeed, 1.0);
  assert.equal(p.environment.resultPodiumGlow, 1.25);
  assert.equal(p.environment.abyssMistIntensity, 1.0);
  assert.equal(p.environment.abyssEmberCount, 18);
  assert.equal(p.environment.phaseAtmosphereShift, 1.0);
  assert.equal(p.camera.baseDistance, 24.0);
  assert.equal(p.juice.critThreshold, 85);
  assert.equal(p.juice.towerHaloSpeed, 1.4);
  assert.equal(p.juice.unitAuraIntensity, 1.28);
  assert.equal(p.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(p.juice.cardFlipSpeed, 1.0);
  assert.equal(p.juice.cardFlipPerspective, 0.38);
  assert.equal(p.juice.cardFlipFoilIntensity, 0.78);
  assert.equal(p.juice.cardFlipEdgeThickness, 0.032);
  assert.equal(p.juice.cardFlipLiftPx, 10.0);
  assert.equal(p.juice.cardTiltStrength, 0.2);
  assert.equal(p.juice.mergeAscensionIntensity, 1.25);
  assert.equal(p.juice.overtimeEdgeIntensity, 1.25);
  assert.equal(p.juice.unitDissolveDuration, 0.65);
  assert.equal(p.juice.unitDissolveEdgeGlow, 2.2);
  assert.equal(p.juice.collapseVfxScale, 1.0);
  assert.equal(p.juice.vsIntroSlamScale, 1.0);
  assert.deepEqual(p.campaign, {
    chapter1Tint: '#133429',
    chapter2Tint: '#170B24',
    leyLineSpeed: 1.2,
    bossAuraIntensity: 1.0,
    riverGlow: 1.15,
    portalVortexSpeed: 1.15,
  });
  assert.equal(p.spellVfx.fire.launchArc, false);
  assert.equal(p.combatUi.allyHpColor, '#2563EB');
  assert.equal(p.combatUi.manaBarGlow, 1.15);
  assert.equal(p.combatUi.deckGridColumns, 0);
  assert.equal(p.combatUi.mobileTouchScale, 1.0);
  assert.equal(p.combatUi.cancelZoneEnabled, true);
  assert.equal(p.combatUi.longPressPreviewSec, 0.42);
  assert.equal(p.combatUi.ultCutinCooldownSec, 4.5);
  assert.equal(p.combatUi.sceneTransitionSec, 0.18);
  assert.doesNotThrow(() => validatePresentation(p));

  const v2 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  delete v2.campaign;
  delete v2.spellVfx;
  delete v2.combatUi;
  const v2Env = v2.environment as Record<string, unknown>;
  v2Env.sunEnergy = 1.77;
  delete v2Env.cliffBasaltColor;
  delete v2Env.cliffEmberGlow;
  delete v2Env.battlementsEnabled;
  delete v2Env.sanctumMedallionGlow;
  delete v2Env.sanctumCrestGemColor;
  delete v2Env.sanctumCrestRimColor;
  delete v2Env.sanctumSpotColor;
  delete v2Env.sanctumSpotEnergy;
  delete v2Env.lavaBounceEnergy;
  delete v2Env.spawnPortalGlow;
  delete v2Env.vistaRuinsEnabled;
  delete v2Env.sanctumWindowGlow;
  delete v2Env.sanctumGodRayIntensity;
  delete v2Env.sanctumCarpetColor;
  const v2Juice = v2.juice as Record<string, unknown>;
  v2Juice.critThreshold = 120;
  delete v2Juice.towerHaloSpeed;
  delete v2Juice.crystalFresnelPower;
  delete v2Juice.crystalPulseSpeed;
  delete v2Juice.coreGlowEnergy;
  delete v2Juice.portraitRimIntensity;
  delete v2Juice.cardFoilEpicEnabled;
  delete v2Juice.cardHoloStrength;
  delete v2Juice.cardFoilSpeed;
  delete v2Juice.star3AuraIntensity;
  delete v2Juice.towerRuneGlow;
  delete v2Juice.towerBannersEnabled;
  delete v2Juice.unitAuraIntensity;
  delete v2Juice.weaponVfxScale;

  const migratedV2 = migrateRuleModule({ id: 'presentation', schemaVersion: 2, data: v2 });
  assert.equal(migratedV2.schemaVersion, 9);
  const p2 = migratedV2.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p2.environment.sunEnergy, 1.77);
  assert.equal(p2.environment.cliffEmberGlow, 1.15);
  assert.equal(p2.environment.sanctumGodRayIntensity, 1.0);
  assert.equal(p2.juice.critThreshold, 120);
  assert.equal(p2.juice.cardHoloStrength, 0.65);
  assert.equal(p2.juice.towerRuneGlow, 1.75);
  assert.equal(p2.campaign.chapter2Tint, '#170B24');
  assert.equal(p2.spellVfx.lightning.trauma, 0.48);
  assert.equal(p2.combatUi.hpTickStep, 250);
  assert.doesNotThrow(() => validatePresentation(p2));

  // v3 -> v5 migration preserves custom campaign/camera/environment while backfilling spellVfx, combatUi & v22 keys
  const v3 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  delete v3.spellVfx;
  delete v3.combatUi;
  const v3Env = v3.environment as Record<string, unknown>;
  delete v3Env.lavaBounceEnergy;
  delete v3Env.spawnPortalGlow;
  delete v3Env.vistaRuinsEnabled;
  delete v3Env.sanctumWindowGlow;
  delete v3Env.sanctumGodRayIntensity;
  delete v3Env.sanctumCarpetColor;
  const v3Juice = v3.juice as Record<string, unknown>;
  delete v3Juice.towerRuneGlow;
  delete v3Juice.towerBannersEnabled;
  delete v3Juice.unitAuraIntensity;
  delete v3Juice.weaponVfxScale;
  (v3.campaign as Record<string, unknown>).chapter1Tint = '#224433';
  (v3.camera as Record<string, unknown>).fovDeg = 44.5;
  const migratedV3 = migrateRuleModule({ id: 'presentation', schemaVersion: 3, data: v3 });
  assert.equal(migratedV3.schemaVersion, 9);
  const p3 = migratedV3.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p3.campaign.chapter1Tint, '#224433');
  assert.equal(p3.camera.fovDeg, 44.5);
  assert.deepEqual(p3.spellVfx, defaultPresentation().spellVfx);
  assert.deepEqual(p3.combatUi, defaultPresentation().combatUi);
  assert.equal(p3.environment.sanctumCarpetColor, '#6D1D3A');
  assert.equal(p3.juice.weaponVfxScale, 1.0);
  assert.doesNotThrow(() => validatePresentation(p3));

  // v4 -> v5 migration preserves custom v4 fields and backfills theme-aware v22 environment & juice fields
  const v4 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  const v4Env = v4.environment as Record<string, unknown>;
  Object.assign(v4Env, structuredClone(ENVIRONMENT_PRESETS.void_nebula));
  delete v4Env.lavaBounceEnergy;
  delete v4Env.spawnPortalGlow;
  delete v4Env.vistaRuinsEnabled;
  delete v4Env.sanctumWindowGlow;
  delete v4Env.sanctumGodRayIntensity;
  delete v4Env.sanctumCarpetColor;
  const v4Juice = v4.juice as Record<string, unknown>;
  v4Juice.star3AuraIntensity = 2.4;
  delete v4Juice.towerRuneGlow;
  delete v4Juice.towerBannersEnabled;
  delete v4Juice.unitAuraIntensity;
  delete v4Juice.weaponVfxScale;
  ((v4.spellVfx as Record<string, unknown>).fire as Record<string, unknown>).scale = 1.4;
  (v4.combatUi as Record<string, unknown>).allyHpColor = '#0284C7';
  const migratedV4 = migrateRuleModule({ id: 'presentation', schemaVersion: 4, data: v4 });
  assert.equal(migratedV4.schemaVersion, 9);
  const p4 = migratedV4.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p4.environment.themePreset, 'void_nebula');
  assert.equal(p4.environment.lavaBounceEnergy, 1.55);
  assert.equal(p4.environment.spawnPortalGlow, 1.75);
  assert.equal(p4.environment.vistaRuinsEnabled, true);
  assert.equal(p4.environment.sanctumWindowGlow, 1.6);
  assert.equal(p4.environment.sanctumGodRayIntensity, 0.95);
  assert.equal(p4.environment.sanctumCarpetColor, '#3B1554');
  assert.equal(p4.juice.star3AuraIntensity, 2.4);
  assert.equal(p4.juice.towerRuneGlow, 1.75);
  assert.equal(p4.juice.towerBannersEnabled, true);
  assert.equal(p4.juice.unitAuraIntensity, 1.28);
  assert.equal(p4.juice.weaponVfxScale, 1.0);
  assert.equal(p4.spellVfx.fire.scale, 1.4);
  assert.equal(p4.combatUi.allyHpColor, '#0284C7');
  assert.equal(p4.environment.bastionPortalGlow, 1.75);
  assert.equal(p4.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(p4.combatUi.manaBarGlow, 1.15);
  assert.doesNotThrow(() => validatePresentation(p4));

  // v5 -> v6 migration preserves custom v5 fields and backfills theme-aware v23 environment, juice & combatUi fields
  const v5 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  const v5Env = v5.environment as Record<string, unknown>;
  Object.assign(v5Env, structuredClone(ENVIRONMENT_PRESETS.frost_aurora));
  v5Env.lavaBounceEnergy = 2.15;
  delete v5Env.bastionPortalGlow;
  delete v5Env.bastionTurretsEnabled;
  delete v5Env.sanctumVaultArchesEnabled;
  delete v5Env.chest3dCeremonyEnabled;
  const v5Juice = v5.juice as Record<string, unknown>;
  v5Juice.towerRuneGlow = 2.65;
  delete v5Juice.coreAstrolabeSpeed;
  delete v5Juice.groundScorchIntensity;
  delete v5Juice.portraitOriginTintStrength;
  delete v5Juice.portraitBackdropVignette;
  const v5CombatUi = v5.combatUi as Record<string, unknown>;
  v5CombatUi.hpTickStep = 400;
  delete v5CombatUi.manaBarGlow;
  delete v5CombatUi.sidePillarDetail;
  const migratedV5 = migrateRuleModule({ id: 'presentation', schemaVersion: 5, data: v5 });
  assert.equal(migratedV5.schemaVersion, 9);
  const p5 = migratedV5.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p5.environment.themePreset, 'frost_aurora');
  assert.equal(p5.environment.lavaBounceEnergy, 2.15);
  assert.equal(p5.environment.bastionPortalGlow, 1.55);
  assert.equal(p5.environment.bastionTurretsEnabled, true);
  assert.equal(p5.environment.sanctumVaultArchesEnabled, true);
  assert.equal(p5.environment.chest3dCeremonyEnabled, true);
  assert.equal(p5.juice.towerRuneGlow, 2.65);
  assert.equal(p5.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(p5.juice.groundScorchIntensity, 1.0);
  assert.equal(p5.juice.portraitOriginTintStrength, 0.85);
  assert.equal(p5.juice.portraitBackdropVignette, 0.48);
  assert.equal(p5.combatUi.hpTickStep, 400);
  assert.equal(p5.combatUi.manaBarGlow, 1.15);
  assert.equal(p5.combatUi.sidePillarDetail, 1.0);
  assert.equal(p5.juice.cardFlipSpeed, 1.0);
  assert.equal(p5.combatUi.deckGridColumns, 0);
  assert.equal(p5.combatUi.mobileTouchScale, 1.0);
  assert.doesNotThrow(() => validatePresentation(p5));

  // v6 -> v7 migration preserves custom v6 fields and backfills v24 juice & combatUi fields
  const v6 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  const v6Juice = v6.juice as Record<string, unknown>;
  v6Juice.coreAstrolabeSpeed = 2.1;
  v6Juice.portraitBackdropVignette = 0.62;
  delete v6Juice.cardFlipSpeed;
  delete v6Juice.cardFlipPerspective;
  delete v6Juice.cardFlipFoilIntensity;
  const v6CombatUi = v6.combatUi as Record<string, unknown>;
  v6CombatUi.manaBarGlow = 1.85;
  v6CombatUi.sidePillarDetail = 1.25;
  delete v6CombatUi.deckGridColumns;
  delete v6CombatUi.mobileTouchScale;
  const migratedV6 = migrateRuleModule({ id: 'presentation', schemaVersion: 6, data: v6 });
  assert.equal(migratedV6.schemaVersion, 9);
  const p6 = migratedV6.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p6.juice.coreAstrolabeSpeed, 2.1);
  assert.equal(p6.juice.portraitBackdropVignette, 0.62);
  assert.equal(p6.juice.cardFlipSpeed, 1.0);
  assert.equal(p6.juice.cardFlipPerspective, 0.38);
  assert.equal(p6.juice.cardFlipFoilIntensity, 0.78);
  assert.equal(p6.combatUi.manaBarGlow, 1.85);
  assert.equal(p6.combatUi.sidePillarDetail, 1.25);
  assert.equal(p6.combatUi.deckGridColumns, 0);
  assert.equal(p6.combatUi.mobileTouchScale, 1.0);
  assert.doesNotThrow(() => validatePresentation(p6));

  // v7 -> v8 migration preserves custom v7 fields and backfills all 13 v25 keys
  const v7 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  const v7Env = v7.environment as Record<string, unknown>;
  Object.assign(v7Env, structuredClone(ENVIRONMENT_PRESETS.void_nebula));
  v7Env.bastionPortalGlow = 2.05;
  delete v7Env.draftTableGlow;
  delete v7Env.draftTableSpeed;
  delete v7Env.resultPodiumGlow;
  const v7Juice = v7.juice as Record<string, unknown>;
  v7Juice.cardFlipSpeed = 1.4;
  v7Juice.cardFlipFoilIntensity = 1.1;
  delete v7Juice.cardFlipEdgeThickness;
  delete v7Juice.cardFlipLiftPx;
  delete v7Juice.cardTiltStrength;
  delete v7Juice.mergeAscensionIntensity;
  delete v7Juice.overtimeEdgeIntensity;
  const v7Campaign = v7.campaign as Record<string, unknown>;
  v7Campaign.leyLineSpeed = 2.1;
  delete v7Campaign.riverGlow;
  delete v7Campaign.portalVortexSpeed;
  const v7CombatUi = v7.combatUi as Record<string, unknown>;
  v7CombatUi.deckGridColumns = 5;
  v7CombatUi.mobileTouchScale = 1.2;
  delete v7CombatUi.cancelZoneEnabled;
  delete v7CombatUi.longPressPreviewSec;
  delete v7CombatUi.ultCutinCooldownSec;
  const migratedV7 = migrateRuleModule({ id: 'presentation', schemaVersion: 7, data: v7 });
  assert.equal(migratedV7.schemaVersion, 9);
  const p7 = migratedV7.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p7.environment.themePreset, 'void_nebula');
  assert.equal(p7.environment.bastionPortalGlow, 2.05);
  assert.equal(p7.environment.draftTableGlow, 1.45);
  assert.equal(p7.environment.draftTableSpeed, 1.25);
  assert.equal(p7.environment.resultPodiumGlow, 1.55);
  assert.equal(p7.juice.cardFlipSpeed, 1.4);
  assert.equal(p7.juice.cardFlipFoilIntensity, 1.1);
  assert.equal(p7.juice.cardFlipEdgeThickness, 0.032);
  assert.equal(p7.juice.cardFlipLiftPx, 10.0);
  assert.equal(p7.juice.cardTiltStrength, 0.2);
  assert.equal(p7.juice.mergeAscensionIntensity, 1.25);
  assert.equal(p7.juice.overtimeEdgeIntensity, 1.25);
  assert.equal(p7.campaign.leyLineSpeed, 2.1);
  assert.equal(p7.campaign.riverGlow, 1.15);
  assert.equal(p7.campaign.portalVortexSpeed, 1.15);
  assert.equal(p7.combatUi.deckGridColumns, 5);
  assert.equal(p7.combatUi.mobileTouchScale, 1.2);
  assert.equal(p7.combatUi.cancelZoneEnabled, true);
  assert.equal(p7.combatUi.longPressPreviewSec, 0.42);
  assert.equal(p7.combatUi.ultCutinCooldownSec, 4.5);
  assert.doesNotThrow(() => validatePresentation(p7));

  // v8 -> v9 migration preserves custom v8 fields and backfills all 8 v26 keys (theme-aware)
  const v8 = structuredClone(defaultPresentation()) as unknown as Record<string, unknown>;
  const v8Env = v8.environment as Record<string, unknown>;
  Object.assign(v8Env, structuredClone(ENVIRONMENT_PRESETS.frost_aurora));
  v8Env.draftTableGlow = 1.95;
  delete v8Env.abyssMistIntensity;
  delete v8Env.abyssEmberCount;
  delete v8Env.phaseAtmosphereShift;
  const v8Juice = v8.juice as Record<string, unknown>;
  v8Juice.overtimeEdgeIntensity = 2.15;
  delete v8Juice.unitDissolveDuration;
  delete v8Juice.unitDissolveEdgeGlow;
  delete v8Juice.collapseVfxScale;
  delete v8Juice.vsIntroSlamScale;
  const v8CombatUi = v8.combatUi as Record<string, unknown>;
  v8CombatUi.ultCutinCooldownSec = 6.2;
  delete v8CombatUi.sceneTransitionSec;
  const migratedV8 = migrateRuleModule({ id: 'presentation', schemaVersion: 8, data: v8 });
  assert.equal(migratedV8.schemaVersion, 9);
  const p8 = migratedV8.data as ReturnType<typeof defaultPresentation>;
  assert.equal(p8.environment.themePreset, 'frost_aurora');
  assert.equal(p8.environment.draftTableGlow, 1.95);
  assert.equal(p8.environment.abyssMistIntensity, 1.15);
  assert.equal(p8.environment.abyssEmberCount, 14);
  assert.equal(p8.environment.phaseAtmosphereShift, 0.95);
  assert.equal(p8.juice.overtimeEdgeIntensity, 2.15);
  assert.equal(p8.juice.unitDissolveDuration, 0.65);
  assert.equal(p8.juice.unitDissolveEdgeGlow, 2.2);
  assert.equal(p8.juice.collapseVfxScale, 1.0);
  assert.equal(p8.juice.vsIntroSlamScale, 1.0);
  assert.equal(p8.combatUi.ultCutinCooldownSec, 6.2);
  assert.equal(p8.combatUi.sceneTransitionSec, 0.18);
  assert.doesNotThrow(() => validatePresentation(p8));

  // Partial spellVfx & combatUi backfill via normalizePresentation
  const partialNorm = normalizePresentation({
    spellVfx: { fire: { scale: 1.35 } },
    combatUi: { allyHpColor: '#1D4ED8' },
  });
  assert.equal(partialNorm.spellVfx.fire.scale, 1.35);
  assert.equal(partialNorm.spellVfx.fire.launchArc, false);
  assert.equal(partialNorm.spellVfx.ice.trauma, 0.26);
  assert.equal(partialNorm.combatUi.allyHpColor, '#1D4ED8');
  assert.equal(partialNorm.combatUi.enemyHpColor, '#DC2626');
  assert.doesNotThrow(() => validatePresentation(partialNorm));

  const dir = mkdtempSync(join(tmpdir(), 'kora-pres-v4-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const oldContent = defaultContent();
  (oldContent as unknown as { presentation: unknown }).presentation = v4;
  (oldContent as unknown as { audio: unknown }).audio = {
    master: 0.55,
    effects: 0.8,
    ui: 0.6,
    maxVoices: 10,
    cues: {},
    heroes: {},
  };
  const oldJson = JSON.stringify(oldContent);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(oldJson, oldJson);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=4, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v4));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const pub = db.config().published;
  assert.equal(pub.presentation!.environment.themePreset, 'void_nebula');
  assert.equal(pub.presentation!.environment.sanctumGodRayIntensity, 0.95);
  assert.equal(pub.presentation!.environment.sanctumCarpetColor, '#3B1554');
  assert.equal(pub.presentation!.environment.lavaBounceEnergy, 1.55);
  assert.equal(pub.presentation!.juice.star3AuraIntensity, 2.4);
  assert.equal(pub.presentation!.juice.unitAuraIntensity, 1.28);
  assert.equal(pub.presentation!.juice.towerRuneGlow, 1.75);
  assert.equal(pub.presentation!.spellVfx.fire.scale, 1.4);
  assert.equal(pub.presentation!.combatUi.allyHpColor, '#0284C7');
  assert.equal(pub.audio!.master, 0.55);
  assert.equal(pub.audio!.bgmVolume, 0.7);
  assert.equal(pub.audio!.x2TempoMult, 1.25);
  assert.equal(pub.audio!.adaptiveBgmIntensity, 1.0);
  assert.equal(pub.presentation!.environment.bastionPortalGlow, 1.75);
  assert.equal(pub.presentation!.juice.coreAstrolabeSpeed, 1.25);
  assert.equal(pub.presentation!.juice.cardFlipSpeed, 1.0);
  assert.equal(pub.presentation!.combatUi.manaBarGlow, 1.15);
  assert.equal(pub.presentation!.combatUi.deckGridColumns, 0);
  assert.equal(pub.presentation!.combatUi.mobileTouchScale, 1.0);
  assert.equal(pub.presentation!.combatUi.sceneTransitionSec, 0.18);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 9);

  // SQLite v5 -> v8 auto-upgrade sentinel check on config draft/published
  const oldV5Content = defaultContent();
  (oldV5Content as unknown as { presentation: unknown }).presentation = v5;
  const oldV5Json = JSON.stringify(oldV5Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(oldV5Json, oldV5Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=5, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v5));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const cfgV6 = db.config();
  for (const side of [cfgV6.draft, cfgV6.published]) {
    assert.equal(side.presentation!.environment.themePreset, 'frost_aurora');
    assert.equal(side.presentation!.environment.lavaBounceEnergy, 2.15);
    assert.equal(side.presentation!.environment.bastionPortalGlow, 1.55);
    assert.equal(side.presentation!.environment.bastionTurretsEnabled, true);
    assert.equal(side.presentation!.environment.sanctumVaultArchesEnabled, true);
    assert.equal(side.presentation!.environment.chest3dCeremonyEnabled, true);
    assert.equal(side.presentation!.juice.towerRuneGlow, 2.65);
    assert.equal(side.presentation!.juice.coreAstrolabeSpeed, 1.25);
    assert.equal(side.presentation!.juice.groundScorchIntensity, 1.0);
    assert.equal(side.presentation!.juice.portraitOriginTintStrength, 0.85);
    assert.equal(side.presentation!.juice.portraitBackdropVignette, 0.48);
    assert.equal(side.presentation!.juice.cardFlipSpeed, 1.0);
    assert.equal(side.presentation!.combatUi.hpTickStep, 400);
    assert.equal(side.presentation!.combatUi.manaBarGlow, 1.15);
    assert.equal(side.presentation!.combatUi.sidePillarDetail, 1.0);
    assert.equal(side.presentation!.combatUi.deckGridColumns, 0);
    assert.equal(side.presentation!.combatUi.mobileTouchScale, 1.0);
  }
  assert.equal(db.ruleModules.read('draft').find((m) => m.id === 'presentation')!.schemaVersion, 9);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 9);

  // SQLite v6 -> v9 auto-upgrade sentinel check on config draft/published
  const oldV6Content = defaultContent();
  (oldV6Content as unknown as { presentation: unknown }).presentation = v6;
  const oldV6Json = JSON.stringify(oldV6Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(oldV6Json, oldV6Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=6, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v6));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const cfgV7 = db.config();
  for (const side of [cfgV7.draft, cfgV7.published]) {
    assert.equal(side.presentation!.juice.coreAstrolabeSpeed, 2.1);
    assert.equal(side.presentation!.juice.portraitBackdropVignette, 0.62);
    assert.equal(side.presentation!.juice.cardFlipSpeed, 1.0);
    assert.equal(side.presentation!.juice.cardFlipPerspective, 0.38);
    assert.equal(side.presentation!.juice.cardFlipFoilIntensity, 0.78);
    assert.equal(side.presentation!.combatUi.manaBarGlow, 1.85);
    assert.equal(side.presentation!.combatUi.sidePillarDetail, 1.25);
    assert.equal(side.presentation!.combatUi.deckGridColumns, 0);
    assert.equal(side.presentation!.combatUi.mobileTouchScale, 1.0);
  }
  assert.equal(db.ruleModules.read('draft').find((m) => m.id === 'presentation')!.schemaVersion, 9);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 9);

  // SQLite v7 -> v9 auto-upgrade sentinel check on config draft/published
  const oldV7Content = defaultContent();
  (oldV7Content as unknown as { presentation: unknown }).presentation = v7;
  const oldV7Json = JSON.stringify(oldV7Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(oldV7Json, oldV7Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=7, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v7));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const cfgV8 = db.config();
  for (const side of [cfgV8.draft, cfgV8.published]) {
    assert.equal(side.presentation!.environment.themePreset, 'void_nebula');
    assert.equal(side.presentation!.environment.bastionPortalGlow, 2.05);
    assert.equal(side.presentation!.environment.draftTableGlow, 1.45);
    assert.equal(side.presentation!.environment.draftTableSpeed, 1.25);
    assert.equal(side.presentation!.environment.resultPodiumGlow, 1.55);
    assert.equal(side.presentation!.juice.cardFlipSpeed, 1.4);
    assert.equal(side.presentation!.juice.cardFlipEdgeThickness, 0.032);
    assert.equal(side.presentation!.juice.cardFlipLiftPx, 10.0);
    assert.equal(side.presentation!.juice.cardTiltStrength, 0.2);
    assert.equal(side.presentation!.juice.mergeAscensionIntensity, 1.25);
    assert.equal(side.presentation!.juice.overtimeEdgeIntensity, 1.25);
    assert.equal(side.presentation!.campaign.leyLineSpeed, 2.1);
    assert.equal(side.presentation!.campaign.riverGlow, 1.15);
    assert.equal(side.presentation!.campaign.portalVortexSpeed, 1.15);
    assert.equal(side.presentation!.combatUi.deckGridColumns, 5);
    assert.equal(side.presentation!.combatUi.cancelZoneEnabled, true);
    assert.equal(side.presentation!.combatUi.longPressPreviewSec, 0.42);
    assert.equal(side.presentation!.combatUi.ultCutinCooldownSec, 4.5);
  }
  assert.equal(db.ruleModules.read('draft').find((m) => m.id === 'presentation')!.schemaVersion, 9);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 9);

  // SQLite v8 -> v9 auto-upgrade sentinel check (presentation v8 + legacy audio without adaptiveBgmIntensity)
  const oldV8Content = defaultContent();
  (oldV8Content as unknown as { presentation: unknown }).presentation = v8;
  delete oldV8Content.audio!.adaptiveBgmIntensity;
  const oldV8Json = JSON.stringify(oldV8Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(oldV8Json, oldV8Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=8, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v8));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const cfgV9 = db.config();
  for (const side of [cfgV9.draft, cfgV9.published]) {
    assert.equal(side.presentation!.environment.themePreset, 'frost_aurora');
    assert.equal(side.presentation!.environment.draftTableGlow, 1.95);
    assert.equal(side.presentation!.environment.abyssMistIntensity, 1.15);
    assert.equal(side.presentation!.environment.abyssEmberCount, 14);
    assert.equal(side.presentation!.environment.phaseAtmosphereShift, 0.95);
    assert.equal(side.presentation!.juice.overtimeEdgeIntensity, 2.15);
    assert.equal(side.presentation!.juice.unitDissolveDuration, 0.65);
    assert.equal(side.presentation!.juice.unitDissolveEdgeGlow, 2.2);
    assert.equal(side.presentation!.juice.collapseVfxScale, 1.0);
    assert.equal(side.presentation!.juice.vsIntroSlamScale, 1.0);
    assert.equal(side.presentation!.combatUi.ultCutinCooldownSec, 6.2);
    assert.equal(side.presentation!.combatUi.sceneTransitionSec, 0.18);
    assert.equal(side.audio!.adaptiveBgmIntensity, 1.0);
  }
  assert.equal(db.ruleModules.read('draft').find((m) => m.id === 'presentation')!.schemaVersion, 9);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 9);
});

test('AudioProfile extended fields validate ranges, backfill via upgradeAudio/upgradeContent, and export to content.json', () => {
  const defAudio = defaultAudio();
  assert.equal(defAudio.bgmVolume, 0.7);
  assert.equal(defAudio.voiceVolume, 0.85);
  assert.equal(defAudio.duckDipDb, -6.5);
  assert.equal(defAudio.duckHoldSec, 0.32);
  assert.equal(defAudio.x2TempoMult, 1.25);
  assert.equal(defAudio.announcerCooldownMs, 800);
  assert.equal(defAudio.ttsPitch, 1.0);
  assert.equal(defAudio.ttsRate, 1.05);
  assert.equal(defAudio.adaptiveBgmIntensity, 1.0);

  const upgraded = upgradeAudio({ master: 0.5 });
  assert.equal(upgraded.master, 0.5);
  assert.equal(upgraded.duckDipDb, -6.5);
  assert.equal(upgraded.adaptiveBgmIntensity, 1.0);

  const legacyAudioCfg = defaultContent();
  delete legacyAudioCfg.audio!.adaptiveBgmIntensity;
  assert.doesNotThrow(() => validateContent(legacyAudioCfg));
  assert.equal(upgradeContent(legacyAudioCfg).audio!.adaptiveBgmIntensity, 1.0);

  const c = defaultContent();
  delete (c as unknown as { presentation?: unknown }).presentation;
  const upC = upgradeContent(c);
  assert.deepEqual(upC.presentation, upgradePresentation(undefined));

  for (const mutate of [
    (cfg: ContentConfig) => {
      cfg.audio!.bgmVolume = 1.5;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.duckDipDb = 2;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.x2TempoMult = 2.5;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.announcerCooldownMs = 800.5;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.ttsPitch = 0.2;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.adaptiveBgmIntensity = 9;
    },
    (cfg: ContentConfig) => {
      cfg.audio!.adaptiveBgmIntensity = -0.1;
    },
  ]) {
    const bad = defaultContent();
    mutate(bad);
    assert.throws(() => validateContent(bad), /Audio/);
  }

  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const canonicalPayload = buildGodotContentPayload(defaultContent());
  assert.equal(raw, `${JSON.stringify(canonicalPayload, null, 2)}\n`);
  const exported = JSON.parse(raw) as { audio?: unknown; presentation?: unknown };
  const built = JSON.parse(JSON.stringify(canonicalPayload)) as {
    audio?: unknown;
    presentation?: unknown;
  };
  assert.deepEqual(exported.audio, built.audio);
  assert.deepEqual(exported.presentation, built.presentation);

  const customModelsContent = defaultContent();
  customModelsContent.models.solan = {
    assetId: 'solan_glb',
    height: 2.45,
    yaw: 15,
    clips: { idle: 'Idle_Custom', attack: 'Attack_Custom' },
  };
  const builtWithModels = buildGodotContentPayload(customModelsContent);
  assert.deepEqual(builtWithModels.models, customModelsContent.models);
});

test('v20 hero identity editing and draft.aiThinkSeconds validate cleanly', () => {
  const edited = defaultContent();
  edited.heroes[0].name = 'Solan Thái Dương';
  edited.heroes[0].title = 'Thủ Lĩnh Ánh Sáng';
  edited.heroes[0].origin = 'storm';
  edited.heroes[0].role = 'guardian';
  edited.heroes[0].weapon = 'hammer';
  edited.gameplay!.arena!.draft.aiThinkSeconds = 0.45;
  assert.doesNotThrow(() => validateContent(edited));

  const legacyDraft = defaultContent();
  delete legacyDraft.gameplay!.arena!.draft.aiThinkSeconds;
  assert.doesNotThrow(() => validateContent(legacyDraft));

  for (const mutate of [
    (c: ContentConfig) => {
      c.heroes[0].id = 'custom_hero';
    },
    (c: ContentConfig) => {
      c.heroes[0].name = '   ';
    },
    (c: ContentConfig) => {
      (c.heroes[0] as { origin: string }).origin = 'plasma';
    },
    (c: ContentConfig) => {
      (c.heroes[0] as { role: string }).role = 'assassin';
    },
    (c: ContentConfig) => {
      (c.heroes[0] as { weapon: string }).weapon = 'laser';
    },
    (c: ContentConfig) => {
      c.gameplay!.arena!.draft.aiThinkSeconds = 0.01;
    },
    (c: ContentConfig) => {
      c.gameplay!.arena!.draft.aiThinkSeconds = 8;
    },
  ]) {
    const bad = defaultContent();
    mutate(bad);
    assert.throws(() => validateContent(bad));
  }
});
