import test from 'node:test';
import assert from 'node:assert/strict';
import { defaultContent } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
import { DAILY_MODIFIER_IDS } from '../src/data/meta';
import { RULE_MODULES } from '../src/data/rule-modules';
import { SPELLS } from '../src/data/spells';
import { gameplayEditor } from '../src/admin/gameplay-editor';
import { metaEditor } from '../src/admin/meta-editor';
import {
  computeDraftDiff,
  extractImportedContent,
  renderDiffDrawer,
  renderStudioToolbar,
} from '../src/admin/studio-tools';
import { sections, type State } from '../src/admin/types';
import { renderStudioPage } from '../src/admin/views';

test('gameplayEditor renders pacing phases, spellStructureMultiplier, arena.spells overrides, percentMaxHp/capPercentMaxHp, and combat.levelGrowth', () => {
  const c = defaultContent();
  const modules = RULE_MODULES.map((m) => ({
    id: m.id,
    name: m.name,
    schemaVersion: m.schemaVersion,
    draftVersion: 1,
    publishedVersion: 1,
    changed: false,
  }));
  const html = gameplayEditor(c, modules);

  // Rule modules manifest & combat.levelGrowth & shared deck badge
  assert.ok(html.includes('id="config-modules"'));
  assert.ok(html.includes('<code>meta</code>'));
  assert.ok(html.includes('data-path="gameplay.combat.levelGrowth"'));
  assert.ok(html.includes('data-deck-status="gameplay.deck.defaultCards"'));
  assert.ok(html.includes('data-deck-status="gameplay.deck.aiCards"'));
  assert.ok(html.includes('Hợp lệ ✓'));
  assert.ok(html.includes('Mana TB'));

  const invalidDeckConfig = defaultContent();
  invalidDeckConfig.gameplay!.deck.defaultCards = ['solan'];
  const invalidHtml = gameplayEditor(invalidDeckConfig);
  assert.ok(invalidHtml.includes('deck-badge invalid'));
  assert.ok(invalidHtml.includes('⚠'));

  // Arena structure multiplier & pacing phases
  assert.ok(html.includes('data-path="gameplay.arena.spellStructureMultiplier"'));
  for (let i = 0; i < c.gameplay!.arena!.pacing!.phases.length; i++) {
    for (const key of ['id', 'label', 'fromSec', 'manaPerSecond', 'cardCooldown']) {
      assert.ok(
        html.includes(`data-path="gameplay.arena.pacing.phases.${i}.${key}"`),
        `missing pacing field ${i}.${key}`,
      );
    }
  }
  assert.ok(html.includes('data-arena-phase-add'));
  assert.ok(html.includes('data-arena-phase-remove="0"'));

  // Arena spell overrides & percentMaxHp/capPercentMaxHp
  for (const id of Object.keys(SPELLS)) {
    for (const key of ['name', 'description', 'icon', 'color', 'cost', 'cooldown', 'radius', 'warning', 'duration', 'target']) {
      assert.ok(
        html.includes(`data-path="gameplay.arena.spells.${id}.${key}"`),
        `missing arena spell override field ${id}.${key}`,
      );
    }
    assert.ok(html.includes(`data-opt-bool="gameplay.arena.spells.${id}.enabled"`));
  }
  assert.ok(html.includes('data-path="gameplay.arena.spells.heal.effects.0.percentMaxHp"'));
  assert.ok(html.includes('data-path="gameplay.arena.spells.shield.effects.0.percentMaxHp"'));
  assert.ok(html.includes('data-path="gameplay.arena.spells.shield.effects.0.capPercentMaxHp"'));
  assert.ok(html.includes('data-path="gameplay.spells.fire.effects.0.percentMaxHp"'));
  assert.ok(html.includes('data-path="gameplay.spells.fire.effects.0.capPercentMaxHp"'));

  // Legacy arena config without pacing exposes init button
  const legacy = defaultContent();
  delete legacy.gameplay!.arena!.pacing;
  assert.ok(gameplayEditor(legacy).includes('data-arena-init-pacing'));
});

test('studio sections and renderStudioPage wire Meta & Chiến dịch cleanly', () => {
  const metaTab = sections.find(([id]) => id === 'meta');
  assert.ok(metaTab);
  assert.equal(metaTab[2], 'Meta & Chiến dịch');

  const c = defaultContent();
  const state: State = {
    version: 1,
    revision: 1,
    draft: c,
    published: structuredClone(c),
    assets: [],
    players: [],
    audit: [],
    revisions: [],
  };
  const page = renderStudioPage(state, 'meta', 'solan', '');
  assert.ok(page.includes('<h2>Meta &amp; Chiến dịch</h2>') || page.includes('<h2>Meta & Chiến dịch</h2>'));
  assert.ok(page.includes('data-path="meta.matchRewards.win.gold"'));
});

test('metaEditor renders every MetaConfig field, preserves 10-stage note and fixed daily modifier IDs, and escapes HTML', () => {
  const c = defaultContent();
  c.meta!.quests[0].title = '<script>alert(1)</script>';
  c.meta!.rankTiers[0].name = '<img src=x onerror=alert(2)>';
  c.meta!.events.title = '<b>Sự kiện</b>';
  c.meta!.events.modeTitle = '<script>mode</script>';
  c.meta!.events.milestones[0].label = '<svg onload=alert(3)>';
  c.meta!.vault.title = '<img src=v onerror=alert(4)>';
  c.meta!.clan.seedMessages[0].text = '<i>clan</i>';
  c.meta!.news[0].title = '<script>news</script>';
  c.meta!.news[0].body = '<u>body</u>';
  const html = metaEditor(c);

  assert.ok(!html.includes('<script>alert(1)</script>'));
  assert.ok(html.includes('&lt;script&gt;alert(1)&lt;/script&gt;'));
  assert.ok(!html.includes('<img src=x onerror=alert(2)>'));
  assert.ok(html.includes('&lt;img src=x onerror=alert(2)&gt;'));
  assert.ok(!html.includes('<b>Sự kiện</b>'));
  assert.ok(html.includes('&lt;b&gt;Sự kiện&lt;/b&gt;'));
  assert.ok(!html.includes('<script>mode</script>'));
  assert.ok(html.includes('&lt;script&gt;mode&lt;/script&gt;'));
  assert.ok(!html.includes('<svg onload=alert(3)>'));
  assert.ok(html.includes('&lt;svg onload=alert(3)&gt;'));
  assert.ok(!html.includes('<img src=v onerror=alert(4)>'));
  assert.ok(html.includes('&lt;img src=v onerror=alert(4)&gt;'));
  assert.ok(!html.includes('<i>clan</i>'));
  assert.ok(html.includes('&lt;i&gt;clan&lt;/i&gt;'));
  assert.ok(!html.includes('<script>news</script>'));
  assert.ok(html.includes('&lt;script&gt;news&lt;/script&gt;'));
  assert.ok(!html.includes('<u>body</u>'));
  assert.ok(html.includes('&lt;u&gt;body&lt;/u&gt;'));

  // 0. starterProfile, castleLevel, rankTiers
  for (const k of ['gold', 'gems', 'xp', 'rankPoints']) {
    assert.ok(html.includes(`data-path="meta.starterProfile.${k}"`));
  }
  for (const k of ['baseLevel', 'xpPerLevel', 'maxLevel']) {
    assert.ok(html.includes(`data-path="meta.castleLevel.${k}"`));
  }
  assert.ok(html.includes('data-meta-rank-add'));
  assert.ok(html.includes('data-meta-rank-remove="0"'));
  for (let i = 0; i < c.meta!.rankTiers.length; i++) {
    for (const k of ['id', 'name', 'minPoints', 'color']) {
      assert.ok(html.includes(`data-path="meta.rankTiers.${i}.${k}"`), `missing rankTiers ${i}.${k}`);
    }
  }

  // 1. matchRewards
  for (const outcome of ['win', 'loss'] as const) {
    for (const k of ['gold', 'gems', 'xp', 'rankPoints']) {
      assert.ok(html.includes(`data-path="meta.matchRewards.${outcome}.${k}"`));
    }
  }

  // 2. chests (including v2 victoryCrowns & cardBonusCopies)
  for (let i = 0; i < 3; i++) {
    assert.ok(html.includes(`data-path="meta.chests.initialUnlockSeconds.${i}"`));
    assert.ok(html.includes(`data-path="meta.chests.resetUnlockSeconds.${i}"`));
    assert.ok(html.includes(`data-path="meta.chests.cardBonusCopies.${i}"`));
  }
  assert.ok(html.includes('data-path="meta.chests.readyOpenGems"'));
  assert.ok(html.includes('data-path="meta.chests.victoryCrowns"'));
  for (const k of ['secondsPerGem', 'minGems', 'maxGems']) {
    assert.ok(html.includes(`data-path="meta.chests.speedup.${k}"`));
  }
  for (const k of ['gold', 'gems', 'xp']) {
    assert.ok(html.includes(`data-path="meta.chests.openReward.${k}"`));
  }

  // 2b. vault, clan, events & milestones, news (v3)
  assert.ok(html.includes('data-bool="meta.vault.enabled"'));
  for (const k of [
    'title',
    'maxTier',
    'baseCapacityGold',
    'goldCapacityPerTier',
    'baseCapacityXp',
    'xpCapacityPerTier',
    'baseGemCost',
    'gemCostPerTier',
    'bonusCardCopies',
    'minCrackRatio',
  ]) {
    assert.ok(html.includes(`data-path="meta.vault.${k}"`), `missing vault.${k}`);
  }
  for (const bk of ['bankPerWin', 'bankPerLoss'] as const) {
    for (const k of ['gold', 'xp', 'fillPoints']) {
      assert.ok(html.includes(`data-path="meta.vault.${bk}.${k}"`), `missing vault.${bk}.${k}`);
    }
  }

  for (const k of [
    'defaultName',
    'tag',
    'description',
    'memberCount',
    'maxMembers',
    'minRankPoints',
    'requestCooldownSec',
    'requestCardCopies',
    'requestXpBonus',
    'donateGoldReward',
    'donateXpReward',
  ]) {
    assert.ok(html.includes(`data-path="meta.clan.${k}"`), `missing clan.${k}`);
  }
  assert.ok(html.includes('data-meta-clan-msg-add'));
  assert.ok(html.includes('data-meta-clan-msg-remove="0"'));
  for (let i = 0; i < c.meta!.clan.seedMessages.length; i++) {
    for (const k of ['sender', 'role', 'text', 'color', 'timeLabel']) {
      assert.ok(html.includes(`data-path="meta.clan.seedMessages.${i}.${k}"`));
    }
  }

  for (const k of ['seasonId', 'title', 'subtitle', 'resetLabel', 'modeBadge', 'modeTitle']) {
    assert.ok(html.includes(`data-path="meta.events.${k}"`), `missing events.${k}`);
  }
  assert.ok(html.includes('data-meta-milestone-add'));
  assert.ok(html.includes('data-meta-milestone-remove="0"'));
  for (let i = 0; i < c.meta!.events.milestones.length; i++) {
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.id"`));
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.iconKey"`));
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.label"`));
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.requiredWins"`));
    assert.ok(html.includes(`data-bool="meta.events.milestones.${i}.highlight"`));
    for (const rk of ['gold', 'gems', 'xp', 'cardCopies']) {
      assert.ok(html.includes(`data-path="meta.events.milestones.${i}.reward.${rk}"`));
    }
  }

  assert.ok(html.includes('data-meta-news-add'));
  assert.ok(html.includes('data-meta-news-remove="0"'));
  for (let i = 0; i < c.meta!.news.length; i++) {
    assert.ok(html.includes(`data-path="meta.news.${i}.title"`));
    assert.ok(html.includes(`data-path="meta.news.${i}.body"`));
  }

  // 3. forge
  for (const k of ['maxLevel', 'levelStatGrowth', 'costPerMana', 'costPerLevel', 'xpPerMana']) {
    assert.ok(html.includes(`data-path="meta.forge.${k}"`));
  }
  for (let i = 0; i < c.meta!.forge.dailyDeals.length; i++) {
    for (const k of ['heroId', 'goldCost', 'xpGain']) {
      assert.ok(html.includes(`data-path="meta.forge.dailyDeals.${i}.${k}"`));
    }
  }

  // 4. deckPresets
  for (let i = 0; i < c.meta!.deckPresets.length; i++) {
    for (const k of ['id', 'name', 'tag', 'color']) {
      assert.ok(html.includes(`data-path="meta.deckPresets.${i}.${k}"`));
    }
    assert.ok(html.includes(`data-card-list="meta.deckPresets.${i}.cards"`));
  }

  // 5. quests (including all 3 categories)
  assert.ok(html.includes('<option value="daily"'));
  assert.ok(html.includes('<option value="achieve"'));
  assert.ok(html.includes('<option value="achievement"'));
  for (let i = 0; i < c.meta!.quests.length; i++) {
    for (const k of ['id', 'category', 'title', 'desc', 'iconGroup', 'iconKey', 'stat', 'target', 'gold', 'gems', 'xp']) {
      assert.ok(html.includes(`data-path="meta.quests.${i}.${k}"`), `missing quest ${i}.${k}`);
    }
  }

  // 6. campaign stages: fixed 10-stage note, no stage add/remove, all stage fields
  assert.ok(html.includes('10 ải gắn cố định với bản đồ 10 node trong client Godot, nên chỉnh sửa tại chỗ không thêm/xoá ải'));
  assert.ok(!html.includes('data-stage-add'));
  assert.ok(!html.includes('data-stage-remove'));
  for (let i = 0; i < 10; i++) {
    assert.ok(!html.includes(`data-path="meta.campaign.stages.${i}.index"`));
    for (const k of ['id', 'chapter', 'name', 'bossHero', 'bossName', 'bossStar', 'bossHpMult', 'bossAtkMult', 'towerHpMult', 'difficulty']) {
      assert.ok(html.includes(`data-path="meta.campaign.stages.${i}.${k}"`), `missing stage ${i}.${k}`);
    }
    assert.ok(html.includes(`data-bool="meta.campaign.stages.${i}.isMajorBoss"`));
    assert.ok(html.includes(`data-card-list="meta.campaign.stages.${i}.enemyDeck"`));
    for (const r of ['gold', 'gems', 'xp']) {
      assert.ok(html.includes(`data-path="meta.campaign.stages.${i}.rewards.${r}"`));
    }
    for (let pi = 0; pi < c.meta!.campaign.stages[i].phases.length; pi++) {
      for (const pk of ['atHpRatio', 'kind', 'label']) {
        assert.ok(html.includes(`data-path="meta.campaign.stages.${i}.phases.${pi}.${pk}"`));
      }
    }
  }

  // 7. starThresholds, repeatRewardRatio, nightmare
  assert.ok(html.includes('data-path="meta.campaign.starThresholds.0"'));
  assert.ok(html.includes('data-path="meta.campaign.starThresholds.1"'));
  assert.ok(html.includes('data-path="meta.campaign.repeatRewardRatio"'));
  for (const k of ['bossHpMult', 'bossAtkMult', 'towerHpMult', 'difficulty', 'bossStar']) {
    assert.ok(html.includes(`data-path="meta.campaign.nightmare.${k}"`));
  }
  for (const k of ['atHpRatio', 'kind', 'label']) {
    assert.ok(html.includes(`data-path="meta.campaign.nightmare.extraPhase.${k}"`));
  }
  for (const k of ['gold', 'gems', 'xp']) {
    assert.ok(html.includes(`data-path="meta.campaign.nightmare.rewardMult.${k}"`));
  }

  // 8. daily rewards & 6 fixed modifier IDs
  for (const k of ['gold', 'gems', 'xp']) {
    assert.ok(html.includes(`data-path="meta.campaign.daily.rewards.${k}"`));
  }
  for (let i = 0; i < DAILY_MODIFIER_IDS.length; i++) {
    assert.ok(html.includes(`>${DAILY_MODIFIER_IDS[i]}</code>`));
    assert.ok(!html.includes(`data-path="meta.campaign.daily.modifiers.${i}.id"`));
    for (const k of ['label', 'desc', 'value']) {
      assert.ok(html.includes(`data-path="meta.campaign.daily.modifiers.${i}.${k}"`));
    }
  }

  // 9. boss tuning
  for (const k of [
    'spawnX',
    'enrageAttackMult',
    'enrageSpeedMult',
    'summonCount',
    'shockwaveRadius',
    'shockwaveHpRatio',
    'defeatCoreDamageRatio',
    'twinHpRatio',
    'visualScale',
  ]) {
    assert.ok(html.includes(`data-path="meta.campaign.boss.${k}"`));
  }
});

test('studio-tools computes structural diffs, renders toolbar/drawer safely, and imports both ContentConfig and Godot JSON', () => {
  const live = defaultContent();
  const draft = structuredClone(live);
  assert.deepEqual(computeDraftDiff(live, draft), []);

  draft.meta!.vault.title = 'Kho <Moi>';
  draft.gameplay!.startingMana = 6;
  draft.meta!.news.push({ title: 'Tin moi', body: 'Chi tiet' });

  const diffs = computeDraftDiff(live, draft);
  assert.equal(diffs.length, 3);
  assert.ok(diffs.some((d) => d.path === 'meta.vault.title' && d.after === 'Kho <Moi>'));
  assert.ok(diffs.some((d) => d.path === 'gameplay.startingMana' && d.before === '4' && d.after === '6'));

  const toolbarClean = renderStudioToolbar(0, false, '');
  assert.ok(toolbarClean.includes('id="studio-search"'));
  assert.ok(toolbarClean.includes('id="export-godot"'));
  assert.ok(toolbarClean.includes('id="import-json-btn"'));
  assert.ok(toolbarClean.includes('id="discard-draft" disabled'));
  assert.ok(toolbarClean.includes('✓ Đồng bộ với bản Live'));

  const toolbarDirty = renderStudioToolbar(diffs.length, true, 'vault');
  assert.ok(toolbarDirty.includes('3 thay đổi chờ phát hành'));
  assert.ok(!toolbarDirty.includes('id="discard-draft" disabled'));
  assert.ok(toolbarDirty.includes('value="vault"'));

  assert.equal(renderDiffDrawer(diffs, false), '');
  const drawer = renderDiffDrawer(diffs, true);
  assert.ok(drawer.includes('id="diff-drawer"'));
  assert.ok(drawer.includes('meta.vault.title'));
  assert.ok(!drawer.includes('Kho <Moi>'));
  assert.ok(drawer.includes('Kho &lt;Moi&gt;'));

  const manyDiffs = Array.from({ length: 120 }, (_, i) => ({
    path: `field.${i}`,
    before: String(i),
    after: String(i + 1),
  }));
  const cappedDrawer = renderDiffDrawer(manyDiffs, true);
  assert.ok(cappedDrawer.includes('Hiển thị 100 / 120'));
  assert.ok(!cappedDrawer.includes('field.105'));

  const godotPayload = buildGodotContentPayload(draft);
  const importedFromGodot = extractImportedContent(godotPayload, live);
  assert.equal(importedFromGodot.meta!.vault.title, 'Kho <Moi>');
  assert.equal(importedFromGodot.gameplay!.startingMana, 6);

  const importedFull = extractImportedContent(draft, live);
  assert.equal(importedFull.meta!.news.length, draft.meta!.news.length);

  assert.throws(() => extractImportedContent('not-an-object', live), /không hợp lệ/);
});
