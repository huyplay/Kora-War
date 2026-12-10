import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';
import { DEFAULT_ARENA_DECK, ENEMY_ARENA_DECK } from '../src/data/card-decks';
import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
import { normalizeMeta, ORIGIN_IDS, ROLE_IDS } from '../src/data/meta';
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
    (c) => {
      c.meta!.chests.tierRewards.silver.gold = -1;
    },
    (c) => {
      c.meta!.forge.dailyDeals[0].copies = 0;
    },
    (c) => {
      c.meta!.forge.dailyDeals[0].copies = 51;
    },
    (c) => {
      c.meta!.aiOpponentName = '   ';
    },
    (c) => {
      c.meta!.leaderboardBots = [];
    },
    (c) => {
      c.meta!.leaderboardBots[0].color = 'gold';
    },
    (c) => {
      c.meta!.tutorial.reward.gold = -5;
    },
    (c) => {
      (c.meta!.tutorial.steps as string[]).pop();
    },
    (c) => {
      c.meta!.arenaDecks.defaultPlayerDeck = ['solan'];
    },
    (c) => {
      c.meta!.arenaDecks.defaultEnemyDeck = [
        'nyx',
        'nyx',
        'nyx',
        'nyx',
        ...c.meta!.arenaDecks.defaultEnemyDeck.slice(4),
      ];
    },
    (c) => {
      c.meta!.arenaDecks.defaultPlayerDeck = [
        ...c.meta!.arenaDecks.defaultPlayerDeck.slice(0, 12),
        'wind',
        'wind',
      ];
    },
    (c) => {
      c.meta!.traits.origins.dawn.name = '';
    },
    (c) => {
      c.meta!.traits.origins.dawn.name = 'x'.repeat(33);
    },
    (c) => {
      c.meta!.traits.origins.void.title = 'x'.repeat(49);
    },
    (c) => {
      c.meta!.traits.origins.frost.summary = 'x'.repeat(161);
    },
    (c) => {
      c.meta!.traits.origins.storm.color = 'yellow';
    },
    (c) => {
      c.meta!.traits.roles.vanguard.color = '#12345';
    },
    (c) => {
      delete (c.meta!.traits.roles as Record<string, unknown>).support;
    },
    (c) => {
      c.meta!.campaign.chapterTitles = ['CHƯƠNG 1'] as unknown as [string, string];
    },
    (c) => {
      c.meta!.campaign.chapterTitles[0] = '   ';
    },
    (c) => {
      c.meta!.campaign.chapterTitles[1] = 'X'.repeat(61);
    },
    (c) => {
      c.meta!.copy.playerDefaultName = 'X'.repeat(25);
    },
    (c) => {
      c.meta!.copy.mulliganTitle = '';
    },
    (c) => {
      c.meta!.copy.mulliganBanner = 'X'.repeat(65);
    },
    (c) => {
      c.meta!.copy.mulliganHint = 'X'.repeat(121);
    },
    (c) => {
      c.meta!.copy.mulliganReadyCta = 'X'.repeat(37);
    },
    (c) => {
      c.meta!.copy.doubleManaBanner = 'X'.repeat(49);
    },
    (c) => {
      c.meta!.copy.overtimeBanner = 'X'.repeat(65);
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

test('meta v1/v2/v3/v4 -> v5 migrations preserve custom fields while backfilling v17..v21 defaults', (t) => {
  const v16Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v16Meta.starterProfile;
  delete v16Meta.castleLevel;
  delete v16Meta.rankTiers;
  delete v16Meta.events;
  delete v16Meta.vault;
  delete v16Meta.clan;
  delete v16Meta.news;
  delete v16Meta.aiOpponentName;
  delete v16Meta.leaderboardBots;
  delete v16Meta.tutorial;
  delete v16Meta.arenaDecks;
  delete v16Meta.traits;
  delete v16Meta.copy;
  delete (v16Meta.campaign as Record<string, unknown>).chapterTitles;
  const v16Chests = v16Meta.chests as Record<string, unknown>;
  delete v16Chests.victoryCrowns;
  delete v16Chests.cardBonusCopies;
  delete v16Chests.tierRewards;
  ((v16Meta.forge as { dailyDeals: Record<string, unknown>[] }).dailyDeals).forEach((d) => delete d.copies);
  ((v16Meta.matchRewards as Record<string, Record<string, number>>).win).gold = 175;
  ((v16Meta.campaign as { stages: { name: string }[] }).stages[0]).name = 'Custom Stage 1';

  const migrated = migrateRuleModule({ id: 'meta', schemaVersion: 1, data: v16Meta });
  assert.equal(migrated.schemaVersion, 5);
  const m = migrated.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m.matchRewards.win.gold, 175);
  assert.equal(m.campaign.stages[0].name, 'Custom Stage 1');
  assert.deepEqual(m.starterProfile, defaultContent().meta!.starterProfile);
  assert.deepEqual(m.castleLevel, { baseLevel: 5, xpPerLevel: 3000, maxLevel: 15 });
  assert.equal(m.rankTiers.length, 8);
  assert.equal(m.chests.victoryCrowns, 8);
  assert.deepEqual(m.chests.cardBonusCopies, [2, 3, 1]);
  assert.deepEqual(m.chests.tierRewards, defaultContent().meta!.chests.tierRewards);
  assert.deepEqual(
    m.forge.dailyDeals.map((d) => d.copies),
    [1, 2, 3],
  );
  assert.equal(m.aiOpponentName, 'Azael · AI Cao Thủ');
  assert.equal(m.leaderboardBots.length, 5);
  assert.equal(m.tutorial.steps.length, 4);
  assert.equal(m.events.milestones.length, 7);
  assert.equal(m.vault.title, 'Kho Tinh Hoa');
  assert.equal(m.clan.defaultName, 'Viet Nam No.1');
  assert.equal(m.news.length, 3);
  assert.deepEqual(m.arenaDecks.defaultPlayerDeck, DEFAULT_ARENA_DECK);
  assert.deepEqual(m.arenaDecks.defaultEnemyDeck, ENEMY_ARENA_DECK);
  assert.deepEqual(m.campaign.chapterTitles, [
    'CHƯƠNG 1 · RỪNG THÌ THẦM',
    'CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG',
  ]);
  assert.equal(m.copy.playerDefaultName, 'Chiến Tướng');

  // v2 -> v5 migration preserves custom v17 events/rankTiers/starterProfile
  const v17Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v17Meta.vault;
  delete v17Meta.clan;
  delete v17Meta.news;
  delete v17Meta.aiOpponentName;
  delete v17Meta.leaderboardBots;
  delete v17Meta.tutorial;
  delete v17Meta.arenaDecks;
  delete v17Meta.traits;
  delete v17Meta.copy;
  delete (v17Meta.campaign as Record<string, unknown>).chapterTitles;
  delete (v17Meta.chests as Record<string, unknown>).tierRewards;
  ((v17Meta.forge as { dailyDeals: Record<string, unknown>[] }).dailyDeals).forEach((d) => delete d.copies);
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
  assert.equal(migratedV2.schemaVersion, 5);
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
  assert.equal(m2.chests.tierRewards.magic.gold, 420);
  assert.equal(m2.tutorial.reward.gold, 200);

  // v3 -> v5 migration preserves custom v18 vault/clan/news while backfilling v20/v21 fields
  const v18Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v18Meta.aiOpponentName;
  delete v18Meta.leaderboardBots;
  delete v18Meta.tutorial;
  delete v18Meta.arenaDecks;
  delete v18Meta.traits;
  delete v18Meta.copy;
  delete (v18Meta.campaign as Record<string, unknown>).chapterTitles;
  delete (v18Meta.chests as Record<string, unknown>).tierRewards;
  ((v18Meta.forge as { dailyDeals: Record<string, unknown>[] }).dailyDeals).forEach((d) => delete d.copies);
  ((v18Meta.vault as Record<string, unknown>)).title = 'Kho Riêng';
  ((v18Meta.clan as Record<string, unknown>)).tag = 'VIP';

  const migratedV3 = migrateRuleModule({ id: 'meta', schemaVersion: 3, data: v18Meta });
  assert.equal(migratedV3.schemaVersion, 5);
  const m3 = migratedV3.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m3.vault.title, 'Kho Riêng');
  assert.equal(m3.clan.tag, 'VIP');
  assert.equal(m3.leaderboardBots[0].name, 'DragonKing VN');
  assert.equal(m3.tutorial.enabled, true);

  // v4 -> v5 migration preserves custom v20 tutorial/aiOpponentName/campaign stages while backfilling v21 keys
  const v20Meta = structuredClone(defaultContent().meta!) as unknown as Record<string, unknown>;
  delete v20Meta.arenaDecks;
  delete v20Meta.traits;
  delete v20Meta.copy;
  delete (v20Meta.campaign as Record<string, unknown>).chapterTitles;
  v20Meta.aiOpponentName = 'Vesper · Trùm Cuối';
  ((v20Meta.campaign as { stages: { name: string }[] }).stages[9]).name = 'Đỉnh Tinh Vân Tối Thượng';

  const migratedV4 = migrateRuleModule({ id: 'meta', schemaVersion: 4, data: v20Meta });
  assert.equal(migratedV4.schemaVersion, 5);
  const m4 = migratedV4.data as NonNullable<ContentConfig['meta']>;
  assert.equal(m4.aiOpponentName, 'Vesper · Trùm Cuối');
  assert.equal(m4.campaign.stages[9].name, 'Đỉnh Tinh Vân Tối Thượng');
  assert.deepEqual(m4.campaign.chapterTitles, [
    'CHƯƠNG 1 · RỪNG THÌ THẦM',
    'CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG',
  ]);
  assert.deepEqual(Object.keys(m4.traits.origins), [...ORIGIN_IDS]);
  assert.deepEqual(Object.keys(m4.traits.roles), [...ROLE_IDS]);
  assert.equal(m4.copy.mulliganReadyCta, 'XUẤT TRẬN NGAY!');

  // Partial normalizeMeta preserves overridden subkeys
  const norm = normalizeMeta({
    traits: { origins: { dawn: { name: 'Thái Dương', color: '#FACC15' } } },
    copy: { doubleManaBanner: '⚡ MANA NHÂN ĐÔI!' },
  });
  assert.equal(norm.traits.origins.dawn.name, 'Thái Dương');
  assert.equal(norm.traits.origins.dawn.color, '#FACC15');
  assert.equal(norm.traits.origins.void.name, 'Hư Không');
  assert.equal(norm.copy.doubleManaBanner, '⚡ MANA NHÂN ĐÔI!');
  assert.equal(norm.copy.overtimeBanner, '🔥 QUÁ TẢI LÕI AETHER!');

  // Also test DB startup migration from schemaVersion 4 meta row
  const dir = mkdtempSync(join(tmpdir(), 'kora-meta-v5-'));
  let db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const v20Content = defaultContent();
  (v20Content as unknown as { meta: unknown }).meta = v20Meta;
  const v20Json = JSON.stringify(v20Content);
  db.db.prepare('UPDATE config SET draft=?,published=? WHERE id=1').run(v20Json, v20Json);
  db.db
    .prepare("UPDATE rule_modules SET schema_version=4, payload=? WHERE module_id='meta'")
    .run(JSON.stringify(v20Meta));
  db.close();

  db = new GameDatabase(dir, 'test-password');
  const pubMeta = db.config().published.meta!;
  assert.equal(pubMeta.aiOpponentName, 'Vesper · Trùm Cuối');
  assert.equal(pubMeta.campaign.stages[9].name, 'Đỉnh Tinh Vân Tối Thượng');
  assert.deepEqual(pubMeta.arenaDecks.defaultPlayerDeck, DEFAULT_ARENA_DECK);
  assert.deepEqual(pubMeta.campaign.chapterTitles, [
    'CHƯƠNG 1 · RỪNG THÌ THẦM',
    'CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG',
  ]);
  assert.equal(pubMeta.copy.mulliganTitle, 'CHUẨN BỊ XUẤT TRẬN');
  assert.equal(db.ruleModules.read('published').find((mod) => mod.id === 'meta')!.schemaVersion, 5);
});

test('buildGodotContentPayload matches exported godot/data/content.json identically and reflects meta.arenaDecks & meta.traits', () => {
  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const parsed = JSON.parse(raw) as Record<string, unknown>;
  const built = JSON.parse(JSON.stringify(buildGodotContentPayload(defaultContent()))) as Record<string, unknown>;
  assert.deepEqual(parsed, built);

  const custom = defaultContent();
  const altPlayerDeck = custom.meta!.deckPresets[1].cards.slice();
  const altEnemyDeck = custom.meta!.deckPresets[2].cards.slice();
  custom.meta!.arenaDecks.defaultPlayerDeck = altPlayerDeck;
  custom.meta!.arenaDecks.defaultEnemyDeck = altEnemyDeck;
  custom.meta!.traits.origins.dawn = {
    name: 'Thái Dương',
    title: 'Thái Dương · Rạng Đông',
    summary: 'Hào quang Thái Dương bảo hộ toàn quân.',
    color: '#F59E0B',
  };
  custom.meta!.traits.roles.vanguard = {
    name: 'Xung Phong',
    title: 'Đột Kích · Xung Phong',
    summary: 'Tăng mạnh tốc độ áp sát mục tiêu.',
    color: '#EF4444',
  };
  validateContent(custom);

  const payload = buildGodotContentPayload(custom);
  assert.deepEqual(payload.decks.defaultArenaDeck, altPlayerDeck);
  assert.deepEqual(payload.decks.enemyArenaDeck, altEnemyDeck);
  assert.deepEqual(payload.decks.defaultArena, altPlayerDeck);
  assert.deepEqual(payload.decks.enemyArena, altEnemyDeck);
  assert.equal(payload.traits.origins.dawn.id, 'dawn');
  assert.equal(payload.traits.origins.dawn.name, 'Thái Dương');
  assert.equal(payload.traits.origins.dawn.title, 'Thái Dương · Rạng Đông');
  assert.equal(payload.traits.origins.dawn.summary, 'Hào quang Thái Dương bảo hộ toàn quân.');
  assert.equal(payload.traits.origins.dawn.color, 0xf59e0b);
  assert.equal(payload.traits.origins.dawn.colorHex, '#F59E0B');
  assert.equal(payload.traits.roles.vanguard.id, 'vanguard');
  assert.equal(payload.traits.roles.vanguard.name, 'Xung Phong');
  assert.equal(payload.traits.roles.vanguard.color, 0xef4444);
  assert.equal(payload.traits.roles.vanguard.colorHex, '#EF4444');
});
