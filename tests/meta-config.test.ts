import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';
import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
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
    (c) => {
      c.meta!.vault.minCrackRatio = 1.5;
    },
    (c) => {
      c.meta!.clan.maxMembers = c.meta!.clan.memberCount - 1;
    },
    (c) => {
      c.meta!.clan.seedMessages[0].color = 'green';
    },
    (c) => {
      c.meta!.events.milestones[1].id = c.meta!.events.milestones[0].id;
    },
    (c) => {
      c.meta!.events.milestones[0].requiredWins = 0;
    },
    (c) => {
      c.meta!.news = [];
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

test('meta v1 -> v3 and v2 -> v3 migrations preserve custom fields while backfilling v17/v18 defaults', (t) => {
  const v16Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v16Meta.starterProfile;
  delete v16Meta.castleLevel;
  delete v16Meta.rankTiers;
  delete v16Meta.events;
  delete v16Meta.vault;
  delete v16Meta.clan;
  delete v16Meta.news;
  const v16Chests = v16Meta.chests as Record<string, unknown>;
  delete v16Chests.victoryCrowns;
  delete v16Chests.cardBonusCopies;
  ((v16Meta.matchRewards as Record<string, Record<string, number>>).win).gold = 175;
  ((v16Meta.campaign as { stages: { name: string }[] }).stages[0]).name = 'Custom Stage 1';

  const migrated = migrateRuleModule({ id: 'meta', schemaVersion: 1, data: v16Meta });
  assert.equal(migrated.schemaVersion, 3);
  const m = migrated.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m.matchRewards.win.gold, 175);
  assert.equal(m.campaign.stages[0].name, 'Custom Stage 1');
  assert.deepEqual(m.starterProfile, defaultContent().meta!.starterProfile);
  assert.deepEqual(m.castleLevel, { baseLevel: 5, xpPerLevel: 3000, maxLevel: 15 });
  assert.equal(m.rankTiers.length, 8);
  assert.equal(m.chests.victoryCrowns, 8);
  assert.deepEqual(m.chests.cardBonusCopies, [2, 3, 1]);
  assert.equal(m.events.milestones.length, 7);
  assert.equal(m.vault.title, 'Kho Tinh Hoa');
  assert.equal(m.clan.defaultName, 'Viet Nam No.1');
  assert.equal(m.news.length, 3);

  // v2 -> v3 migration preserves custom v17 events/rankTiers/starterProfile
  const v17Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v17Meta.vault;
  delete v17Meta.clan;
  delete v17Meta.news;
  const v17Events = v17Meta.events as Record<string, unknown>;
  delete v17Events.seasonId;
  delete v17Events.modeBadge;
  delete v17Events.modeTitle;
  v17Events.title = 'Custom Weekly Event';
  v17Events.milestones = (v17Events.milestones as Record<string, unknown>[]).map((ms, i) => ({
    iconKey: ms.iconKey,
    label: i === 0 ? '2x' : ms.label,
    highlight: ms.highlight,
  }));
  ((v17Meta.starterProfile as Record<string, number>)).gold = 9000;

  const migratedV2 = migrateRuleModule({ id: 'meta', schemaVersion: 2, data: v17Meta });
  assert.equal(migratedV2.schemaVersion, 3);
  const m2 = migratedV2.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m2.starterProfile.gold, 9000);
  assert.equal(m2.events.title, 'Custom Weekly Event');
  assert.equal(m2.events.seasonId, 'elyndra-w1');
  assert.equal(m2.events.modeBadge, '5★');
  assert.equal(m2.events.milestones[0].id, 'ev_m1');
  assert.equal(m2.events.milestones[0].label, '2x');
  assert.equal(m2.events.milestones[0].requiredWins, 1);
  assert.equal(m2.vault.bankPerWin.gold, 180);
  assert.equal(m2.clan.seedMessages.length, 4);

  // Also test DB startup migration from schemaVersion 2 meta row
  const dir = mkdtempSync(join(tmpdir(), 'kora-meta-v3-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const v17Content = defaultContent();
  (v17Content as unknown as { meta: unknown }).meta = v17Meta;
  const v17Json = JSON.stringify(v17Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(v17Json, v17Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=2, payload=? WHERE module_id='meta'")
    .run(JSON.stringify(v17Meta));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const pubMeta = db.config().published.meta!;
  assert.equal(pubMeta.starterProfile.gold, 9000);
  assert.equal(pubMeta.events.title, 'Custom Weekly Event');
  assert.equal(pubMeta.vault.baseGemCost, 120);
  assert.equal(pubMeta.clan.tag, 'VN1');
  assert.equal(pubMeta.news.length, 3);
  assert.equal(db.ruleModules.read('published').find((mod) => mod.id === 'meta')!.schemaVersion, 3);
});

test('buildGodotContentPayload matches exported godot/data/content.json identically', () => {
  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const parsed = JSON.parse(raw) as Record<string, unknown>;
  const built = JSON.parse(JSON.stringify(buildGodotContentPayload(defaultContent()))) as Record<string, unknown>;
  assert.deepEqual(parsed, built);
});
