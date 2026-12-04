import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';
import { defaultContent, upgradeContent, validateContent, type ContentConfig } from '../src/data/content';
import { RULE_MODULES } from '../src/data/rule-modules';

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

test('exported godot/data/content.json contains exact meta parity with defaultContent()', () => {
  const raw = readFileSync(resolve('godot/data/content.json'), 'utf8');
  const parsed = JSON.parse(raw) as { meta?: unknown };
  assert.deepEqual(parsed.meta, defaultContent().meta);
});
