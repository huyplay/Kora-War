import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';
import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../src/data/content';
import { migrateRuleModule, RULE_MODULES } from '../src/data/rule-modules';

test('meta config validation enforces 10 stages, valid arena decks, quests, bossHero, phases, and daily modifier IDs', () => {
  const valid = defaultContent();
  assert.doesNotThrow(() => validateContent(valid));
  assert.equal(valid.meta!.campaign.stages.length, 10);

  const mutations: ((c: ContentConfig) => void)[] = [
    (c) => {
      c.meta!.matchRewards.win.gold = -1;
    },
    (c) => {
      c.meta!.quests[1].id = c.meta!.quests[0].id;
    },
    (c) => {
      (c.meta!.quests[0] as { category: string }).category = 'weekly';
    },
    (c) => {
      c.meta!.campaign.stages.pop();
    },
    (c) => {
      c.meta!.campaign.stages[0].enemyDeck = ['solan', 'solan', 'solan', 'solan', ...c.meta!.campaign.stages[0].enemyDeck.slice(4)];
    },
    (c) => {
      c.meta!.deckPresets[0].cards = ['invalid_card'];
    },
    (c) => {
      c.meta!.campaign.stages[0].bossHero = 'unknown_hero';
    },
    (c) => {
      (c.meta!.campaign.stages[0].phases[0] as { kind: string }).kind = 'meteor';
    },
    (c) => {
      c.meta!.campaign.stages[0].phases[0].atHpRatio = 1;
    },
    (c) => {
      (c.meta!.campaign.stages[0] as { difficulty: string }).difficulty = 'impossible';
    },
    (c) => {
      (c.meta!.campaign.daily.modifiers[0] as { id: string }).id = 'custom_mod';
    },
    (c) => {
      c.meta!.starterProfile.gold = -1;
    },
    (c) => {
      c.meta!.castleLevel.maxLevel = c.meta!.castleLevel.baseLevel - 1;
    },
    (c) => {
      c.meta!.rankTiers = [c.meta!.rankTiers[0]];
    },
    (c) => {
      c.meta!.rankTiers[0].minPoints = 10;
    },
    (c) => {
      c.meta!.rankTiers[2].minPoints = c.meta!.rankTiers[1].minPoints;
    },
    (c) => {
      c.meta!.rankTiers[0].color = 'bad';
    },
    (c) => {
      c.meta!.chests.victoryCrowns = 0;
    },
    (c) => {
      c.meta!.chests.cardBonusCopies = [2, 0, 1];
    },
    (c) => {
      c.meta!.events.milestones = [];
    },
  ];

  for (const mutate of mutations) {
    const c = defaultContent();
    mutate(c);
    assert.throws(() => validateContent(c), /Meta/);
  }
});

test('upgradeContent seeds missing meta and preserves existing meta fields', () => {
  const old = defaultContent();
  delete old.meta;
  const upgraded = upgradeContent(old);
  assert.ok(upgraded.meta);
  assert.equal(upgraded.meta.campaign.stages.length, 10);
  assert.doesNotThrow(() => validateContent(upgraded));
});

test('SQLite startup non-destructively migrates existing DB missing meta module and serves meta via /api/content', async (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'kora-meta-migrate-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });

  // Simulate an existing v15 database (18 modules, no 'meta' module and no 'meta' key in config)
  const v15 = defaultContent();
  v15.gameplay!.startingMana = 6;
  delete v15.meta;
  const v15Json = JSON.stringify(v15);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(v15Json, v15Json);
  db.db.prepare("DELETE FROM rule_modules WHERE module_id='meta'").run();
  db.db.prepare("DELETE FROM rule_module_revisions WHERE module_id='meta'").run();
  db.db.prepare("UPDATE rule_modules SET payload=? WHERE module_id='mana'").run('{"startingMana":6}');
  db.close();

  db = new GameDatabase(dir, 'test-password');
  assert.equal(db.ruleModules.read('published').length, RULE_MODULES.length);
  assert.ok(db.config().published.meta);
  assert.equal(db.config().published.gameplay!.startingMana, 6);
  assert.ok(
    (db.db.prepare("SELECT count(*) AS n FROM audit WHERE action='gameplay.migrate'").get() as { n: number })
      .n >= 1,
  );

  const server = createGameServer(db);
  await new Promise<void>((r) => server.listen(0, '127.0.0.1', r));
  t.after(async () => {
    await new Promise<void>((r) => server.close(() => r()));
  });
  const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;
  const res = await fetch(`${base}/api/content`);
  assert.equal(res.status, 200);
  const packet = (await res.json()) as { revision: number; content: ContentConfig };
  assert.ok(packet.revision >= 1);
  assert.deepEqual(packet.content.meta, defaultContent().meta);
});

test('meta v1 -> v2 migration preserves custom v1 fields while backfilling v17 defaults', (t) => {
  const v16Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v16Meta.starterProfile;
  delete v16Meta.castleLevel;
  delete v16Meta.rankTiers;
  delete v16Meta.events;
  const v16Chests = v16Meta.chests as Record<string, unknown>;
  delete v16Chests.victoryCrowns;
  delete v16Chests.cardBonusCopies;
  ((v16Meta.matchRewards as Record<string, Record<string, number>>).win).gold = 175;
  ((v16Meta.campaign as { stages: { name: string }[] }).stages[0]).name = 'Custom Stage 1';

  const migrated = migrateRuleModule({ id: 'meta', schemaVersion: 1, data: v16Meta });
  assert.equal(migrated.schemaVersion, 2);
  const m = migrated.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m.matchRewards.win.gold, 175);
  assert.equal(m.campaign.stages[0].name, 'Custom Stage 1');
  assert.deepEqual(m.starterProfile, defaultContent().meta!.starterProfile);
  assert.deepEqual(m.castleLevel, { baseLevel: 5, xpPerLevel: 3000, maxLevel: 15 });
  assert.equal(m.rankTiers.length, 8);
  assert.equal(m.chests.victoryCrowns, 8);
  assert.deepEqual(m.chests.cardBonusCopies, [2, 3, 1]);
  assert.equal(m.events.milestones.length, 7);

  // Also test DB startup migration from schemaVersion 1 meta row
  const dir = mkdtempSync(join(tmpdir(), 'kora-meta-v2-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const v16Content = defaultContent();
  (v16Content as unknown as { meta: unknown }).meta = v16Meta;
  const v16Json = JSON.stringify(v16Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(v16Json, v16Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=1, payload=? WHERE module_id='meta'")
    .run(JSON.stringify(v16Meta));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const pubMeta = db.config().published.meta!;
  assert.equal(pubMeta.matchRewards.win.gold, 175);
  assert.equal(pubMeta.campaign.stages[0].name, 'Custom Stage 1');
  assert.equal(pubMeta.chests.victoryCrowns, 8);
  assert.equal(pubMeta.rankTiers.length, 8);
  assert.equal(db.ruleModules.read('published').find((mod) => mod.id === 'meta')!.schemaVersion, 2);
});

test('exported godot/data/content.json contains exact meta, items, communication, and presentation parity', () => {
  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const parsed = JSON.parse(raw) as {
    meta?: unknown;
    items?: unknown;
    communication?: unknown;
    presentation?: unknown;
  };
  const def = defaultContent();
  assert.deepEqual(parsed.meta, def.meta);
  assert.deepEqual(parsed.items, def.items);
  assert.deepEqual(parsed.communication, def.communication);
  assert.deepEqual(parsed.presentation, def.presentation);
});
