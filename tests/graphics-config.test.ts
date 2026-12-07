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
  upgradePresentation,
  validatePresentation,
} from '../src/data/presentation';
import { migrateRuleModule } from '../src/data/rule-modules';

test('presentation v2 validates defaults, all ENVIRONMENT_PRESETS, JUICE_PRESETS, and rejects invalid fields', () => {
  const def = defaultPresentation();
  assert.doesNotThrow(() => validatePresentation(def));

  for (const [id, preset] of Object.entries(ENVIRONMENT_PRESETS)) {
    const p = defaultPresentation();
    p.environment = { ...p.environment, ...preset };
    assert.doesNotThrow(() => validatePresentation(p), `ENVIRONMENT_PRESETS.${id} should be valid`);
  }

  for (const [id, preset] of Object.entries(JUICE_PRESETS)) {
    const p = defaultPresentation();
    p.camera = { ...p.camera, ...preset.camera };
    p.juice = { ...p.juice, ...preset.juice };
    assert.doesNotThrow(() => validatePresentation(p), `JUICE_PRESETS.${id} should be valid`);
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
  ];
  for (const mutate of mutations) {
    const p = defaultPresentation();
    mutate(p);
    assert.throws(() => validatePresentation(p), /hiển thị/);
  }
});

test('presentation v1 -> v2 migration preserves custom formation while backfilling environment, camera, and juice', (t) => {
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
  assert.equal(migrated.schemaVersion, 2);
  const p = migrated.data as ReturnType<typeof defaultPresentation>;
  assert.deepEqual(p.formation, v1.formation);
  assert.equal(p.environment.themePreset, 'volcanic_citadel');
  assert.equal(p.camera.baseDistance, 24.0);
  assert.equal(p.juice.critThreshold, 85);
  assert.doesNotThrow(() => validatePresentation(p));

  const dir = mkdtempSync(join(tmpdir(), 'kora-pres-v2-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const oldContent = defaultContent();
  (oldContent as unknown as { presentation: unknown }).presentation = v1;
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
    .prepare("UPDATE rule_modules SET schema_version=1, payload=? WHERE module_id='presentation'")
    .run(JSON.stringify(v1));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const pub = db.config().published;
  assert.deepEqual(pub.presentation!.formation, v1.formation);
  assert.equal(pub.presentation!.environment.sunColor, '#FFF2D6');
  assert.equal(pub.audio!.master, 0.55);
  assert.equal(pub.audio!.bgmVolume, 0.7);
  assert.equal(pub.audio!.x2TempoMult, 1.25);
  assert.equal(db.ruleModules.read('published').find((m) => m.id === 'presentation')!.schemaVersion, 2);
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

  const upgraded = upgradeAudio({ master: 0.5 });
  assert.equal(upgraded.master, 0.5);
  assert.equal(upgraded.duckDipDb, -6.5);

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
  ]) {
    const bad = defaultContent();
    mutate(bad);
    assert.throws(() => validateContent(bad), /Audio/);
  }

  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const exported = JSON.parse(raw) as { audio?: unknown; presentation?: unknown };
  const built = JSON.parse(JSON.stringify(buildGodotContentPayload(defaultContent()))) as {
    audio?: unknown;
    presentation?: unknown;
  };
  assert.deepEqual(exported.audio, built.audio);
  assert.deepEqual(exported.presentation, built.presentation);
});
