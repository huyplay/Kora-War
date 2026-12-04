import test from 'node:test';
import assert from 'node:assert/strict';
import { defaultContent } from '../src/data/content';
import { DAILY_MODIFIER_IDS } from '../src/data/meta';
import { RULE_MODULES } from '../src/data/rule-modules';
import { SPELLS } from '../src/data/spells';
import { gameplayEditor } from '../src/admin/gameplay-editor';
import { metaEditor } from '../src/admin/meta-editor';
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

  // Rule modules manifest & combat.levelGrowth
  assert.ok(html.includes('id="config-modules"'));
  assert.ok(html.includes('<code>meta</code>'));
  assert.ok(html.includes('data-path="gameplay.combat.levelGrowth"'));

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
  c.meta!.events.milestones[0].label = '<svg onload=alert(3)>';
  const html = metaEditor(c);

  assert.ok(!html.includes('<script>alert(1)</script>'));
  assert.ok(html.includes('&lt;script&gt;alert(1)&lt;/script&gt;'));
  assert.ok(!html.includes('<img src=x onerror=alert(2)>'));
  assert.ok(html.includes('&lt;img src=x onerror=alert(2)&gt;'));
  assert.ok(!html.includes('<b>Sự kiện</b>'));
  assert.ok(html.includes('&lt;b&gt;Sự kiện&lt;/b&gt;'));
  assert.ok(!html.includes('<svg onload=alert(3)>'));
  assert.ok(html.includes('&lt;svg onload=alert(3)&gt;'));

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

  // 2b. events & milestones
  for (const k of ['title', 'subtitle', 'resetLabel']) {
    assert.ok(html.includes(`data-path="meta.events.${k}"`));
  }
  assert.ok(html.includes('data-meta-milestone-add'));
  assert.ok(html.includes('data-meta-milestone-remove="0"'));
  for (let i = 0; i < c.meta!.events.milestones.length; i++) {
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.iconKey"`));
    assert.ok(html.includes(`data-path="meta.events.milestones.${i}.label"`));
    assert.ok(html.includes(`data-bool="meta.events.milestones.${i}.highlight"`));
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
