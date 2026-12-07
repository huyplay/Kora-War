import test from 'node:test';
import assert from 'node:assert/strict';
import { defaultContent, validateContent } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
import { DAILY_MODIFIER_IDS } from '../src/data/meta';
import { ENVIRONMENT_PRESETS, JUICE_PRESETS } from '../src/data/presentation';
import { RULE_MODULES } from '../src/data/rule-modules';
import { SPELLS } from '../src/data/spells';
import { abilityEditor } from '../src/admin/ability-editor';
import { audioEditor } from '../src/admin/audio-editor';
import { communicationEditor } from '../src/admin/communication-editor';
import { gameplayEditor } from '../src/admin/gameplay-editor';
import { cameraAndJuiceEditor, mapEnvironmentEditor } from '../src/admin/graphics-editor';
import { intColorInput, rangeInput, resetButton } from '../src/admin/html';
import { metaEditor } from '../src/admin/meta-editor';
import {
  applyEnvironmentPreset,
  applyJuicePreset,
  applySectionReset,
  computeDraftDiff,
  extractImportedContent,
  renderDiffDrawer,
  renderStudioToolbar,
  syncItemsToDailyDeals,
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

  // Arena structure multiplier, draft.aiThinkSeconds & pacing phases
  assert.ok(html.includes('data-path="gameplay.arena.spellStructureMultiplier"'));
  assert.ok(html.includes('data-path="gameplay.arena.draft.aiThinkSeconds"'));
  assert.ok(html.includes('data-range-for="gameplay.arena.draft.aiThinkSeconds"'));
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

  // 2. chests (including v2 victoryCrowns, cardBonusCopies, and v4 tierRewards)
  for (let i = 0; i < 3; i++) {
    assert.ok(html.includes(`data-path="meta.chests.initialUnlockSeconds.${i}"`));
    assert.ok(html.includes(`data-path="meta.chests.resetUnlockSeconds.${i}"`));
    assert.ok(html.includes(`data-path="meta.chests.cardBonusCopies.${i}"`));
  }
  assert.ok(html.includes('data-path="meta.chests.readyOpenGems"'));
  assert.ok(html.includes('data-path="meta.chests.victoryCrowns"'));
  for (const tier of ['silver', 'gold', 'magic'] as const) {
    for (const k of ['gold', 'gems', 'xp']) {
      assert.ok(html.includes(`data-path="meta.chests.tierRewards.${tier}.${k}"`));
    }
  }
  for (const k of ['secondsPerGem', 'minGems', 'maxGems']) {
    assert.ok(html.includes(`data-path="meta.chests.speedup.${k}"`));
  }
  for (const k of ['gold', 'gems', 'xp']) {
    assert.ok(html.includes(`data-path="meta.chests.openReward.${k}"`));
  }

  // 2a. v4 aiOpponentName, leaderboardBots, tutorial, visual strips & granular resets
  assert.ok(html.includes('data-path="meta.aiOpponentName"'));
  assert.ok(html.includes('data-meta-bot-add'));
  assert.ok(html.includes('data-meta-bot-remove="0"'));
  for (let i = 0; i < c.meta!.leaderboardBots.length; i++) {
    for (const k of ['name', 'clan', 'points', 'color']) {
      assert.ok(html.includes(`data-path="meta.leaderboardBots.${i}.${k}"`));
    }
  }
  assert.ok(html.includes('data-bool="meta.tutorial.enabled"'));
  for (const k of ['gold', 'gems', 'xp']) {
    assert.ok(html.includes(`data-path="meta.tutorial.reward.${k}"`));
  }
  for (let i = 0; i < 4; i++) {
    assert.ok(html.includes(`data-path="meta.tutorial.steps.${i}"`));
  }
  assert.ok(html.includes('class="trophy-road-strip"'));
  assert.ok(html.includes('class="event-track-strip"'));
  for (const sub of ['chests', 'vault', 'clan', 'events', 'ranks', 'campaign', 'boss', 'tutorial']) {
    assert.ok(html.includes(`data-reset-section="meta:${sub}"`), `missing granular reset meta:${sub}`);
  }
  for (let i = 0; i < c.meta!.forge.dailyDeals.length; i++) {
    assert.ok(html.includes(`data-path="meta.forge.dailyDeals.${i}.copies"`));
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

test('html primitives render synced rangeInput, 24-bit intColorInput, and section resetButton', () => {
  const slider = rangeInput('presentation.camera.fovDeg', 'FOV', 40, 25, 70, 0.5, '°');
  assert.ok(slider.includes('type="range" data-range-for="presentation.camera.fovDeg"'));
  assert.ok(slider.includes('type="number" data-path="presentation.camera.fovDeg"'));
  assert.ok(slider.includes('min="25" max="70" step="0.5"'));

  const picker = intColorInput('heroes.0.color', 'Màu', 0xfacc15);
  assert.ok(picker.includes('type="color" data-int-color="heroes.0.color" value="#facc15"'));

  const reset = resetButton('map');
  assert.ok(reset.includes('data-reset-section="map"'));
});

test('graphics-editor renders all 3D environment presets/fields, camera sliders, and juice sliders', () => {
  const c = defaultContent();
  const mapEnvHtml = mapEnvironmentEditor(c);
  for (const presetId of ['volcanic_citadel', 'elyndra_sunlit', 'void_nebula', 'frost_aurora'] as const) {
    assert.ok(mapEnvHtml.includes(`data-env-preset="${presetId}"`), `missing env preset ${presetId}`);
  }
  assert.ok(mapEnvHtml.includes('data-path="map.exposure"'));
  assert.ok(mapEnvHtml.includes('data-range-for="map.exposure"'));
  for (const boolKey of ['fogEnabled', 'glowEnabled', 'battlementsEnabled']) {
    assert.ok(mapEnvHtml.includes(`data-bool="presentation.environment.${boolKey}"`));
  }
  assert.ok(mapEnvHtml.includes('id="arena-atmosphere-preview"'));
  for (const key of Object.keys(c.presentation!.environment)) {
    if (['themePreset', 'fogEnabled', 'glowEnabled', 'battlementsEnabled'].includes(key)) continue;
    assert.ok(
      mapEnvHtml.includes(`data-path="presentation.environment.${key}"`),
      `missing environment field ${key}`,
    );
  }

  const cjHtml = cameraAndJuiceEditor(c);
  for (const presetId of ['cinematic', 'balanced', 'esports_light'] as const) {
    assert.ok(cjHtml.includes(`data-juice-preset="${presetId}"`), `missing juice preset ${presetId}`);
  }
  for (const key of Object.keys(c.presentation!.camera)) {
    assert.ok(cjHtml.includes(`data-path="presentation.camera.${key}"`), `missing camera field ${key}`);
    assert.ok(cjHtml.includes(`data-range-for="presentation.camera.${key}"`), `missing camera slider ${key}`);
  }
  assert.ok(cjHtml.includes('data-bool="presentation.juice.contactShadowEnabled"'));
  assert.ok(cjHtml.includes('data-bool="presentation.juice.cardFoilEpicEnabled"'));
  for (const i of [0, 1, 2]) {
    assert.ok(cjHtml.includes(`data-path="presentation.juice.starScales.${i}"`));
    assert.ok(cjHtml.includes(`data-range-for="presentation.juice.starScales.${i}"`));
  }
  for (const key of [
    'hitStopScale',
    'critThreshold',
    'critColor',
    'floatingTextScale',
    'contactShadowAlpha',
    'towerSmokeHpRatio',
    'towerCrackHpRatio',
    'coreDangerHpRatio',
    'spellEdgeTintAlpha',
    'towerHaloSpeed',
    'crystalFresnelPower',
    'crystalPulseSpeed',
    'coreGlowEnergy',
    'portraitRimIntensity',
    'cardHoloStrength',
    'cardFoilSpeed',
    'star3AuraIntensity',
  ]) {
    assert.ok(cjHtml.includes(`data-path="presentation.juice.${key}"`), `missing juice field ${key}`);
  }
  for (const key of ['chapter1Tint', 'chapter2Tint', 'leyLineSpeed', 'bossAuraIntensity']) {
    assert.ok(cjHtml.includes(`data-path="presentation.campaign.${key}"`), `missing campaign pres field ${key}`);
  }
});

test('audio, communication, hero, ability, map, vfx, and economy editors expose v19 controls and conditional fields', () => {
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

  // Audio BGM, ducking, and TTS
  const audioHtml = audioEditor(state);
  assert.ok(audioHtml.includes('data-reset-section="audio"'));
  for (const k of [
    'master',
    'effects',
    'ui',
    'maxVoices',
    'bgmVolume',
    'x2TempoMult',
    'duckDipDb',
    'duckHoldSec',
    'voiceVolume',
    'announcerCooldownMs',
    'ttsPitch',
    'ttsRate',
  ]) {
    assert.ok(audioHtml.includes(`data-path="audio.${k}"`), `missing audio.${k}`);
    assert.ok(audioHtml.includes(`data-range-for="audio.${k}"`), `missing audio slider ${k}`);
  }

  // Communication formation sliders + reset
  const commHtml = communicationEditor(c);
  assert.ok(commHtml.includes('data-reset-section="communication"'));
  for (const k of ['radius', 'laneRows', 'spacing', 'smoothing', 'modelScale']) {
    assert.ok(commHtml.includes(`data-range-for="presentation.formation.${k}"`));
  }

  // Heroes tab: filter, origin pills, unlocked identity fields, DPS badge, card preview & bulk table
  const heroesHtml = renderStudioPage(state, 'heroes', 'solan', '');
  assert.ok(heroesHtml.includes('id="hero-filter"'));
  assert.ok(heroesHtml.includes('data-hero-origin="dawn"'));
  assert.ok(heroesHtml.includes('data-reset-section="heroes:solan"'));
  assert.ok(heroesHtml.includes('data-int-color="heroes.0.color"'));
  assert.ok(heroesHtml.includes('data-int-color="heroes.0.accent"'));
  assert.ok(heroesHtml.includes('data-path="heroes.0.title"'));
  assert.ok(heroesHtml.includes('data-path="heroes.0.name"'));
  assert.ok(heroesHtml.includes('data-path="heroes.0.origin"'));
  assert.ok(heroesHtml.includes('data-path="heroes.0.role"'));
  assert.ok(heroesHtml.includes('data-path="heroes.0.weapon"'));
  assert.ok(heroesHtml.includes('id="hero-dps-badge"'));
  assert.ok(heroesHtml.includes('id="hero-card-preview"'));
  assert.ok(heroesHtml.includes('id="hero-bulk-table"'));
  assert.ok(heroesHtml.includes('data-path="heroes.19.hp"'));

  // Map, VFX (4-swatch), Economy tabs
  const mapHtml = renderStudioPage(state, 'map', 'solan', '');
  assert.ok(mapHtml.includes('data-reset-section="map"'));
  assert.ok(mapHtml.includes('data-env-preset="volcanic_citadel"'));
  assert.equal(mapHtml.match(/data-path="map\.exposure"/g)?.length ?? 0, 1);

  const vfxHtml = renderStudioPage(state, 'vfx', 'solan', '');
  assert.ok(vfxHtml.includes('data-reset-section="vfx"'));
  assert.ok(vfxHtml.includes('data-range-for="vfx.intensity"'));
  assert.ok(vfxHtml.includes('data-juice-preset="cinematic"'));
  assert.ok(vfxHtml.includes('id="vfx-swatches-bar"'));
  assert.ok(vfxHtml.includes('data-vfx-swatch="crit"'));

  const econHtml = renderStudioPage(state, 'economy', 'solan', '');
  assert.ok(econHtml.includes('data-reset-section="economy"'));
  assert.ok(econHtml.includes('id="sync-items-deals"'));

  // Ability conditional fields, templates & reorder/duplicate buttons
  const dmgConfig = structuredClone(c);
  dmgConfig.abilities.solan.trigger = 'enemy';
  dmgConfig.abilities.solan.effects = [{ kind: 'damage', amount: 85, targets: { group: 'nearEnemies' } }];
  const dmgHtml = abilityEditor(dmgConfig, 'solan');
  assert.ok(dmgHtml.includes('data-effect-template="single_damage"'));
  assert.ok(dmgHtml.includes('data-effect-template="aoe_damage"'));
  assert.ok(dmgHtml.includes('data-effect-template="aoe_stun"'));
  assert.ok(dmgHtml.includes('data-effect-template="ally_heal"'));
  assert.ok(dmgHtml.includes('data-effect-template="ally_shield"'));
  assert.ok(dmgHtml.includes('data-move-effect-up="0"'));
  assert.ok(dmgHtml.includes('data-move-effect-down="0"'));
  assert.ok(dmgHtml.includes('data-dup-effect="0"'));
  assert.ok(!dmgHtml.includes('abilities.solan.missingHp'));
  assert.ok(dmgHtml.includes('abilities.solan.effects.0.amount'));
  assert.ok(!dmgHtml.includes('abilities.solan.effects.0.duration'));
  assert.ok(!dmgHtml.includes('abilities.solan.effects.0.cap'));

  const shieldStunConfig = structuredClone(c);
  shieldStunConfig.abilities.solan.trigger = 'woundedAllies';
  shieldStunConfig.abilities.solan.effects = [
    { kind: 'shield', amount: 70, cap: 140, targets: { group: 'allies' } },
    { kind: 'stun', amount: 0, duration: 1.2, targets: { group: 'nearEnemies' } },
  ];
  const shieldStunHtml = abilityEditor(shieldStunConfig, 'solan');
  assert.ok(shieldStunHtml.includes('abilities.solan.missingHp'));
  assert.ok(shieldStunHtml.includes('abilities.solan.effects.0.cap'));
  assert.ok(!shieldStunHtml.includes('abilities.solan.effects.1.amount'));
  assert.ok(shieldStunHtml.includes('abilities.solan.effects.1.duration'));
});

test('presets, item->deal sync, and per-section resets produce valid ContentConfig', () => {
  const c = defaultContent();

  applyEnvironmentPreset(c, 'frost_aurora');
  assert.equal(c.presentation!.environment.themePreset, 'frost_aurora');
  assert.equal(c.presentation!.environment.sunColor, ENVIRONMENT_PRESETS.frost_aurora.sunColor);
  assert.doesNotThrow(() => validateContent(c));

  applyJuicePreset(c, 'esports_light');
  assert.equal(c.presentation!.camera.shakeScale, JUICE_PRESETS.esports_light.camera.shakeScale);
  assert.equal(c.presentation!.juice.hitStopScale, JUICE_PRESETS.esports_light.juice.hitStopScale);
  assert.doesNotThrow(() => validateContent(c));

  c.items[0].price = 444;
  c.items[0].copies = 4;
  assert.equal(syncItemsToDailyDeals(c), 3);
  assert.equal(c.meta!.forge.dailyDeals[0].goldCost, 444);
  assert.equal(c.meta!.forge.dailyDeals[0].xpGain, 120);
  assert.doesNotThrow(() => validateContent(c));

  c.heroes[0].hp = 9999;
  c.abilities.solan.effects[0].amount = 999;
  c.map.name = 'Custom';
  c.vfx.intensity = 2.5;
  c.audio!.master = 0.1;
  c.communication!.cooldownSeconds = 9;
  c.gameplay!.startingMana = 7;
  c.meta!.vault.title = 'Edited';
  c.economy.winGold = 999;

  for (const key of [
    'heroes:solan',
    'map',
    'vfx',
    'audio',
    'communication',
    'gameplay',
    'meta',
    'meta:chests',
    'meta:vault',
    'meta:clan',
    'meta:events',
    'meta:ranks',
    'meta:campaign',
    'meta:boss',
    'meta:tutorial',
    'economy',
  ]) {
    assert.equal(applySectionReset(c, key), true, `reset failed for ${key}`);
    assert.doesNotThrow(() => validateContent(c), `validation failed after reset ${key}`);
  }
  const def = defaultContent();
  assert.equal(c.heroes[0].hp, def.heroes[0].hp);
  assert.equal(c.abilities.solan.effects[0].amount, def.abilities.solan.effects[0].amount);
  assert.equal(c.map.name, def.map.name);
  assert.equal(c.vfx.intensity, def.vfx.intensity);
  assert.equal(c.audio!.master, def.audio!.master);
  assert.equal(c.communication!.cooldownSeconds, def.communication!.cooldownSeconds);
  assert.equal(c.gameplay!.startingMana, def.gameplay!.startingMana);
  assert.equal(c.meta!.vault.title, def.meta!.vault.title);
  assert.equal(c.economy.winGold, def.economy.winGold);

  // Verify granular meta:boss reset preserves campaign stages
  c.meta!.campaign.stages[0].name = 'Edited Stage 1';
  c.meta!.campaign.boss.spawnX = 11.1;
  assert.equal(applySectionReset(c, 'meta:boss'), true);
  assert.equal(c.meta!.campaign.boss.spawnX, def.meta!.campaign.boss.spawnX);
  assert.equal(c.meta!.campaign.stages[0].name, 'Edited Stage 1');
});
