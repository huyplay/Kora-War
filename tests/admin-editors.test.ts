import test from 'node:test';
import assert from 'node:assert/strict';
import { defaultContent, validateContent } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';
import { DAILY_MODIFIER_IDS, ORIGIN_IDS, ROLE_IDS } from '../src/data/meta';
import { ENVIRONMENT_PRESETS, JUICE_PRESETS, SPELL_VFX_IDS } from '../src/data/presentation';
import { RULE_MODULES } from '../src/data/rule-modules';
import { SPELLS } from '../src/data/spells';
import { abilityEditor } from '../src/admin/ability-editor';
import { audioEditor } from '../src/admin/audio-editor';
import { communicationEditor } from '../src/admin/communication-editor';
import { deckCardsEditor } from '../src/admin/deck-editor';
import {
  computeCumulativeMana,
  gameplayEditor,
  renderArenaSpellCalcHtml,
} from '../src/admin/gameplay-editor';
import { cameraAndJuiceEditor, mapEnvironmentEditor } from '../src/admin/graphics-editor';
import { intColorInput, rangeInput, resetButton } from '../src/admin/html';
import { formatDurationHint, metaEditor } from '../src/admin/meta-editor';
import {
  PACING_PRESETS,
  applyEnvironmentPreset,
  applyJuicePreset,
  applyPacingPreset,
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
    for (const key of [
      'name',
      'description',
      'icon',
      'color',
      'cost',
      'cooldown',
      'radius',
      'warning',
      'duration',
      'target',
    ]) {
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

  // v21 Pacing SVG chart, cumulative mana readout & 3 one-click pacing presets
  assert.ok(html.includes('id="arena-pacing-svg"'));
  for (const preset of ['castle_crush', 'classic', 'blitz'] as const) {
    assert.ok(html.includes(`data-pacing-preset="${preset}"`), `missing pacing preset ${preset}`);
  }
  assert.equal(computeCumulativeMana(4, PACING_PRESETS.castle_crush, 0), 4);
  assert.equal(computeCumulativeMana(4, PACING_PRESETS.castle_crush, 60), 46);
  assert.equal(computeCumulativeMana(4, PACING_PRESETS.castle_crush, 120), 109);
  assert.equal(computeCumulativeMana(4, PACING_PRESETS.castle_crush, 180), 235);
  assert.ok(html.includes('Tổng 46.0 mana'));
  assert.ok(html.includes('Tổng 109.0 mana'));
  assert.ok(html.includes('Tổng 235.0 mana'));

  // v21 Arena Spell Calculator & color picker buttons + Draft Turn Order Chips
  for (const id of Object.keys(SPELLS)) {
    assert.ok(html.includes(`data-spell-calc="${id}"`), `missing spell calculator for ${id}`);
    assert.ok(html.includes(`data-color-picker-for="gameplay.arena.spells.${id}.color"`));
    assert.ok(html.includes(`data-color-pick-btn="gameplay.arena.spells.${id}.color"`));
  }
  const fireCalc = renderArenaSpellCalcHtml(c, 'fire');
  assert.ok(fireCalc.includes('1★ (1000 HP)'));
  assert.ok(fireCalc.includes('2★ (1800 HP)'));
  assert.ok(fireCalc.includes('3★ (3240 HP)'));
  assert.ok(fireCalc.includes('210 ST'));
  assert.ok(fireCalc.includes('73.5 ST'));
  const healCalc = renderArenaSpellCalcHtml(c, 'heal');
  assert.ok(healCalc.includes('+360 HP'));
  assert.ok(healCalc.includes('+600 HP'));
  assert.ok(healCalc.includes('+1032 HP'));
  const shieldCalc = renderArenaSpellCalcHtml(c, 'shield');
  assert.ok(shieldCalc.includes('+310 Khiên'));
  assert.ok(shieldCalc.includes('+510 Khiên'));
  assert.ok(shieldCalc.includes('+870 Khiên'));

  assert.ok(html.includes('id="draft-order-chips"'));
  for (let idx = 0; idx < c.gameplay!.arena!.draft.order.length; idx++) {
    assert.ok(html.includes(`data-draft-turn-toggle="${idx}"`));
  }
  assert.ok(html.includes('Team 0 (Xanh)'));
  assert.ok(html.includes('Team 1 (Đỏ)'));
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
    for (const k of [
      'id',
      'category',
      'title',
      'desc',
      'iconGroup',
      'iconKey',
      'stat',
      'target',
      'gold',
      'gems',
      'xp',
    ]) {
      assert.ok(html.includes(`data-path="meta.quests.${i}.${k}"`), `missing quest ${i}.${k}`);
    }
  }

  // 6. campaign stages: fixed 10-stage note, no stage add/remove, all stage fields
  assert.ok(
    html.includes(
      '10 ải gắn cố định với bản đồ 10 node trong client Godot, nên chỉnh sửa tại chỗ không thêm/xoá ải',
    ),
  );
  assert.ok(!html.includes('data-stage-add'));
  assert.ok(!html.includes('data-stage-remove'));
  for (let i = 0; i < 10; i++) {
    assert.ok(!html.includes(`data-path="meta.campaign.stages.${i}.index"`));
    for (const k of [
      'id',
      'chapter',
      'name',
      'bossHero',
      'bossName',
      'bossStar',
      'bossHpMult',
      'bossAtkMult',
      'towerHpMult',
      'difficulty',
    ]) {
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

  // 10. v21 meta v5: arenaDecks, traits, copy, chapterTitles, campaign summary table, quest icon selects & duration hints
  assert.ok(html.includes('id="meta-arena-decks"'));
  assert.ok(html.includes('data-card-list="meta.arenaDecks.defaultPlayerDeck"'));
  assert.ok(html.includes('data-card-list="meta.arenaDecks.defaultEnemyDeck"'));
  assert.ok(html.includes('data-reset-section="meta:arenaDecks"'));

  assert.ok(html.includes('id="meta-traits"'));
  assert.ok(html.includes('data-reset-section="meta:traits"'));
  for (const oid of ORIGIN_IDS) {
    for (const k of ['name', 'title', 'summary', 'color']) {
      assert.ok(html.includes(`data-path="meta.traits.origins.${oid}.${k}"`), `missing origin ${oid}.${k}`);
    }
  }
  for (const rid of ROLE_IDS) {
    for (const k of ['name', 'title', 'summary', 'color']) {
      assert.ok(html.includes(`data-path="meta.traits.roles.${rid}.${k}"`), `missing role ${rid}.${k}`);
    }
  }

  assert.ok(html.includes('id="meta-copy"'));
  assert.ok(html.includes('data-reset-section="meta:copy"'));
  for (const k of [
    'playerDefaultName',
    'mulliganTitle',
    'mulliganBanner',
    'mulliganHint',
    'mulliganReadyCta',
    'doubleManaBanner',
    'overtimeBanner',
  ]) {
    assert.ok(html.includes(`data-path="meta.copy.${k}"`), `missing meta.copy.${k}`);
  }

  assert.ok(html.includes('data-path="meta.campaign.chapterTitles.0"'));
  assert.ok(html.includes('data-path="meta.campaign.chapterTitles.1"'));
  assert.ok(html.includes('id="campaign-power-summary"'));
  assert.ok(html.includes('Ải 1 ·'));
  assert.ok(html.includes('Ải 10 ·'));

  assert.ok(html.includes('<select data-path="meta.quests.0.iconGroup">'));
  assert.ok(html.includes('<select data-path="meta.quests.0.iconKey">'));
  assert.equal(formatDurationHint(7200), '2h 00p');
  assert.equal(formatDurationHint(14400), '4h 00p');
  assert.equal(formatDurationHint(600), '10p');
  assert.ok(html.includes('data-duration-for="meta.chests.resetUnlockSeconds.0"'));
  assert.ok(html.includes('≈ 2h 00p'));
  assert.ok(html.includes('data-duration-for="meta.clan.requestCooldownSec"'));
  assert.ok(html.includes('≈ 4h 00p'));

  for (const sub of ['starter', 'forge', 'news', 'presets', 'quests', 'arenaDecks', 'traits', 'copy']) {
    assert.ok(html.includes(`data-reset-section="meta:${sub}"`), `missing granular reset button meta:${sub}`);
  }

  // Non-standard quest iconGroup/iconKey preserved as custom fallback option
  const customIconCfg = defaultContent();
  customIconCfg.meta!.quests[0].iconGroup = 'legacy_grp';
  customIconCfg.meta!.quests[0].iconKey = 'legacy_key';
  const customQuestHtml = metaEditor(customIconCfg);
  assert.ok(customQuestHtml.includes('<option value="legacy_grp" selected>'));
  assert.ok(customQuestHtml.includes('<option value="legacy_key" selected>'));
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
  for (const boolKey of [
    'fogEnabled',
    'glowEnabled',
    'battlementsEnabled',
    'vistaRuinsEnabled',
    'bastionTurretsEnabled',
    'sanctumVaultArchesEnabled',
    'chest3dCeremonyEnabled',
  ]) {
    assert.ok(
      mapEnvHtml.includes(`data-bool="presentation.environment.${boolKey}"`),
      `missing env bool ${boolKey}`,
    );
  }
  assert.ok(mapEnvHtml.includes('id="arena-atmosphere-preview"'));
  assert.ok(mapEnvHtml.includes('--abyss-mist:1'));
  assert.ok(mapEnvHtml.includes('--sanctum-carpet:#6D1D3A'));
  assert.ok(mapEnvHtml.includes('--bastion-portal:1.45'));
  for (const key of Object.keys(c.presentation!.environment)) {
    if (
      [
        'themePreset',
        'fogEnabled',
        'glowEnabled',
        'battlementsEnabled',
        'vistaRuinsEnabled',
        'bastionTurretsEnabled',
        'sanctumVaultArchesEnabled',
        'chest3dCeremonyEnabled',
      ].includes(key)
    )
      continue;
    assert.ok(
      mapEnvHtml.includes(`data-path="presentation.environment.${key}"`),
      `missing environment field ${key}`,
    );
  }
  for (const label of [
    'Ánh hắt dung nham gầm cầu',
    'Độ sáng cổng Rune xuất quân',
    'Độ sáng cổng vòm Thành Lũy',
    'Hiển thị phế tích cầu cổ đằng xa',
    'Hiển thị tháp canh bên sườn Thành Lũy',
    'Độ sáng kính màu Gothic',
    'Cường độ luồng sáng God-Ray',
    'Màu thảm hoàng gia Thánh Điện',
    'Hiển thị vòm cuốn Gothic trần Thánh Điện',
    'Bật nghi thức mở Rương 3D tại Thánh Điện',
    'Độ sáng bàn chiến thuật Draft',
    'Tốc độ vân cổ ngữ bàn Draft',
    'Độ sáng bục vinh danh Kết Quả',
    'Cường độ sương mù đáy vực',
    'Số tàn lửa bay từ vực',
    'Độ chuyển sắc khí quyển theo pha',
  ]) {
    assert.ok(mapEnvHtml.includes(label), `missing v22/v23/v25/v26 environment label "${label}"`);
  }
  for (const rangeKey of [
    'lavaBounceEnergy',
    'spawnPortalGlow',
    'bastionPortalGlow',
    'sanctumWindowGlow',
    'sanctumGodRayIntensity',
    'draftTableGlow',
    'draftTableSpeed',
    'resultPodiumGlow',
    'abyssMistIntensity',
    'abyssEmberCount',
    'phaseAtmosphereShift',
  ]) {
    assert.ok(mapEnvHtml.includes(`data-range-for="presentation.environment.${rangeKey}"`));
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
  assert.ok(cjHtml.includes('data-bool="presentation.juice.towerBannersEnabled"'));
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
    'towerRuneGlow',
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
  ]) {
    assert.ok(cjHtml.includes(`data-path="presentation.juice.${key}"`), `missing juice field ${key}`);
  }
  for (const rangeKey of [
    'towerRuneGlow',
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
  ]) {
    assert.ok(cjHtml.includes(`data-range-for="presentation.juice.${rangeKey}"`));
  }
  for (const label of [
    'Độ sáng rãnh Rune thân trụ',
    'Hiển thị cờ hiệu &amp; gờ đồng trên Trụ',
    'Độ sáng vòng hào quang chân tướng',
    'Tỷ lệ hiệu ứng đòn đánh vũ khí',
    'Tốc độ vòng thiên văn Lõi (Astrolabe)',
    'Độ đậm vết cháy sém mặt đất',
    'Cường độ ánh màu Tộc nền chân dung',
    'Độ tối viền Vignette chân dung 3D',
    'Tốc độ lật thẻ 3D',
    'Độ sâu phối cảnh lật thẻ 3D',
    'Độ rực ánh kim lật thẻ (Foil)',
    'Độ dày cạnh thẻ khi lật 3D',
    'Độ nhấc thẻ khi lật (Lift)',
    'Độ nghiêng thẻ 3D theo cảm ứng (Tilt)',
    'Cường độ thăng hoa ghép sao (Ascension)',
    'Cường độ viền rực lửa Hiệp Phụ (Overtime)',
    'Thời lượng tan biến tướng tử trận',
    'Độ rực viền tan biến (Dissolve Glow)',
    'Tỷ lệ hiệu ứng sụp đổ Trụ &amp; Lõi',
    'Cường độ va chạm mở màn VS Intro',
  ]) {
    assert.ok(cjHtml.includes(label), `missing v22/v23/v24/v25/v26 juice label "${label}"`);
  }
  for (const key of [
    'chapter1Tint',
    'chapter2Tint',
    'leyLineSpeed',
    'bossAuraIntensity',
    'riverGlow',
    'portalVortexSpeed',
  ]) {
    assert.ok(
      cjHtml.includes(`data-path="presentation.campaign.${key}"`),
      `missing campaign pres field ${key}`,
    );
  }
  for (const rangeKey of ['leyLineSpeed', 'bossAuraIntensity', 'riverGlow', 'portalVortexSpeed']) {
    assert.ok(cjHtml.includes(`data-range-for="presentation.campaign.${rangeKey}"`));
  }
  assert.ok(cjHtml.includes('Độ phát sáng dòng sông Aether bản đồ'));
  assert.ok(cjHtml.includes('Tốc độ xoáy cổng dịch chuyển Chiến dịch'));

  // v21 presentation v4: #graphics-spell-vfx (all 8 spells × 8 fields) & #graphics-combat-ui (all 11 fields)
  assert.ok(cjHtml.includes('id="graphics-spell-vfx"'));
  assert.ok(cjHtml.includes('data-reset-section="vfx:spells"'));
  for (const id of SPELL_VFX_IDS) {
    assert.ok(
      cjHtml.includes(`data-bool="presentation.spellVfx.${id}.launchArc"`),
      `missing spellVfx ${id}.launchArc`,
    );
    for (const k of ['arcApex', 'scale', 'trauma', 'hitStopSec', 'cameraPunch', 'sfxDb', 'duckDb']) {
      assert.ok(
        cjHtml.includes(`data-path="presentation.spellVfx.${id}.${k}"`),
        `missing spellVfx ${id}.${k}`,
      );
      assert.ok(
        cjHtml.includes(`data-range-for="presentation.spellVfx.${id}.${k}"`),
        `missing spellVfx slider ${id}.${k}`,
      );
    }
  }

  assert.ok(cjHtml.includes('id="graphics-combat-ui"'));
  assert.ok(cjHtml.includes('data-reset-section="vfx:combatUi"'));
  for (const colorKey of [
    'allyHpColor',
    'enemyHpColor',
    'shieldBarColor',
    'deployValidColor',
    'deployInvalidColor',
    'laneHighlightColor',
  ]) {
    assert.ok(
      cjHtml.includes(`data-path="presentation.combatUi.${colorKey}"`),
      `missing combatUi.${colorKey}`,
    );
  }
  for (const rangeKey of [
    'hpTickStep',
    'heroCalloutMax',
    'heroCalloutCooldownSec',
    'manaBarGlow',
    'sidePillarDetail',
    'deckGridColumns',
    'mobileTouchScale',
    'longPressPreviewSec',
    'ultCutinCooldownSec',
    'sceneTransitionSec',
  ]) {
    assert.ok(
      cjHtml.includes(`data-path="presentation.combatUi.${rangeKey}"`),
      `missing combatUi.${rangeKey}`,
    );
    assert.ok(
      cjHtml.includes(`data-range-for="presentation.combatUi.${rangeKey}"`),
      `missing combatUi slider ${rangeKey}`,
    );
  }
  assert.ok(cjHtml.includes('Độ phát sáng thanh Mana chất lỏng'));
  assert.ok(cjHtml.includes('Độ chi tiết cột trụ viền HUD hai bên'));
  assert.ok(cjHtml.includes('Số cột Kho Thẻ Bộ Bài (0 = Tự động Mobile)'));
  assert.ok(cjHtml.includes('Tỷ lệ vùng chạm &amp; nút Mobile'));
  assert.ok(cjHtml.includes('Thời gian nhấn giữ xem thông tin thẻ'));
  assert.ok(cjHtml.includes('Hồi chiêu khung cắt cảnh Tuyệt Kỹ (Cut-in)'));
  assert.ok(cjHtml.includes('Thời lượng chuyển cảnh mượt'));
  assert.ok(cjHtml.includes('Hiển thị vùng hủy kéo-thả thẻ bài (cancelZoneEnabled)'));
  assert.ok(cjHtml.includes('data-bool="presentation.combatUi.showSkillBars"'));
  assert.ok(cjHtml.includes('data-bool="presentation.combatUi.showStatusIcons"'));
  assert.ok(cjHtml.includes('data-bool="presentation.combatUi.cancelZoneEnabled"'));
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
    'adaptiveBgmIntensity',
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
  assert.ok(audioHtml.includes('Cường độ nhạc nền thích ứng'));

  // Communication formation sliders + reset + v21 reaction add/remove/kind
  const commHtml = communicationEditor(c);
  assert.ok(commHtml.includes('data-reset-section="communication"'));
  assert.ok(commHtml.includes('data-comm-add'));
  assert.ok(commHtml.includes('data-comm-remove="0"'));
  assert.ok(commHtml.includes('data-path="communication.reactions.0.kind"'));
  for (const k of ['radius', 'laneRows', 'spacing', 'smoothing', 'modelScale']) {
    assert.ok(commHtml.includes(`data-range-for="presentation.formation.${k}"`));
  }

  // Heroes tab: filter, origin pills, unlocked identity fields, DPS badge, card preview, 1★/2★/3★ strip, 5×5 matrix & bulk table
  c.meta!.traits.origins.dawn.name = 'Thánh Quang V21';
  const heroesHtml = renderStudioPage(state, 'heroes', 'solan', '');
  assert.ok(heroesHtml.includes('Thánh Quang V21'));
  c.meta!.traits.origins.dawn.name = 'Bình Minh';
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
  assert.ok(heroesHtml.includes('id="hero-star-strip"'));
  assert.ok(heroesHtml.includes('data-star-tier="1"'));
  assert.ok(heroesHtml.includes('data-star-tier="2"'));
  assert.ok(heroesHtml.includes('data-star-tier="3"'));
  assert.ok(heroesHtml.includes('id="hero-synergy-matrix"'));
  for (const oid of ORIGIN_IDS) {
    for (const rid of ROLE_IDS) {
      assert.ok(heroesHtml.includes(`data-matrix-cell="${oid}-${rid}"`), `missing matrix cell ${oid}-${rid}`);
    }
  }
  assert.ok(heroesHtml.includes('id="hero-bulk-table"'));
  assert.ok(heroesHtml.includes('data-path="heroes.19.hp"'));

  // Deck editor grouped Card ×N stack pills, live synergy badges & collapsed quick ID details
  const deckHtml = deckCardsEditor(
    'meta.deckPresets.0.cards',
    'Bộ bài thử nghiệm',
    c.meta!.deckPresets[0].cards,
    c,
    true,
  );
  assert.ok(deckHtml.includes('class="muted-details"'));
  assert.ok(deckHtml.includes('<summary>Nhập/xuất danh sách ID nhanh</summary>'));
  assert.ok(deckHtml.includes('data-card-list="meta.deckPresets.0.cards"'));
  assert.ok(deckHtml.includes('data-card-pick="meta.deckPresets.0.cards"'));
  assert.ok(deckHtml.includes('data-card-add="meta.deckPresets.0.cards"'));
  assert.ok(deckHtml.includes('data-card-remove="meta.deckPresets.0.cards"'));
  assert.ok(deckHtml.includes('data-deck-status="meta.deckPresets.0.cards"'));
  assert.ok(deckHtml.includes('×3'));
  assert.ok(deckHtml.includes('☀ Bình Minh 4'));
  assert.ok(deckHtml.includes('⚔ Tiên Phong 2'));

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
  assert.ok(econHtml.includes('Gói Vật Phẩm'));
  assert.ok(econHtml.includes('Daily Deals'));

  // Ability conditional fields, templates (including v21 aoe_slow) & reorder/duplicate buttons
  const dmgConfig = structuredClone(c);
  dmgConfig.abilities.solan.trigger = 'enemy';
  dmgConfig.abilities.solan.effects = [{ kind: 'damage', amount: 85, targets: { group: 'nearEnemies' } }];
  const dmgHtml = abilityEditor(dmgConfig, 'solan');
  assert.ok(dmgHtml.includes('data-effect-template="single_damage"'));
  assert.ok(dmgHtml.includes('data-effect-template="aoe_damage"'));
  assert.ok(dmgHtml.includes('data-effect-template="aoe_stun"'));
  assert.ok(dmgHtml.includes('data-effect-template="aoe_slow"'));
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

  for (const envPreset of ['volcanic_citadel', 'elyndra_sunlit', 'void_nebula', 'frost_aurora'] as const) {
    applyEnvironmentPreset(c, envPreset);
    assert.equal(c.presentation!.environment.themePreset, envPreset);
    assert.equal(c.presentation!.environment.sunColor, ENVIRONMENT_PRESETS[envPreset].sunColor);
    assert.equal(
      c.presentation!.environment.lavaBounceEnergy,
      ENVIRONMENT_PRESETS[envPreset].lavaBounceEnergy,
    );
    assert.equal(
      c.presentation!.environment.sanctumGodRayIntensity,
      ENVIRONMENT_PRESETS[envPreset].sanctumGodRayIntensity,
    );
    assert.equal(
      c.presentation!.environment.sanctumCarpetColor,
      ENVIRONMENT_PRESETS[envPreset].sanctumCarpetColor,
    );
    assert.equal(
      c.presentation!.environment.bastionPortalGlow,
      ENVIRONMENT_PRESETS[envPreset].bastionPortalGlow,
    );
    assert.equal(
      c.presentation!.environment.bastionTurretsEnabled,
      ENVIRONMENT_PRESETS[envPreset].bastionTurretsEnabled,
    );
    assert.equal(
      c.presentation!.environment.sanctumVaultArchesEnabled,
      ENVIRONMENT_PRESETS[envPreset].sanctumVaultArchesEnabled,
    );
    assert.equal(
      c.presentation!.environment.chest3dCeremonyEnabled,
      ENVIRONMENT_PRESETS[envPreset].chest3dCeremonyEnabled,
    );
    assert.equal(c.presentation!.environment.draftTableGlow, ENVIRONMENT_PRESETS[envPreset].draftTableGlow);
    assert.equal(c.presentation!.environment.draftTableSpeed, ENVIRONMENT_PRESETS[envPreset].draftTableSpeed);
    assert.equal(
      c.presentation!.environment.resultPodiumGlow,
      ENVIRONMENT_PRESETS[envPreset].resultPodiumGlow,
    );
    assert.equal(
      c.presentation!.environment.abyssMistIntensity,
      ENVIRONMENT_PRESETS[envPreset].abyssMistIntensity,
    );
    assert.equal(
      c.presentation!.environment.abyssEmberCount,
      ENVIRONMENT_PRESETS[envPreset].abyssEmberCount,
    );
    assert.equal(
      c.presentation!.environment.phaseAtmosphereShift,
      ENVIRONMENT_PRESETS[envPreset].phaseAtmosphereShift,
    );
    assert.doesNotThrow(() => validateContent(c));
  }

  for (const juicePreset of ['cinematic', 'balanced', 'esports_light'] as const) {
    applyJuicePreset(c, juicePreset);
    assert.equal(c.presentation!.camera.shakeScale, JUICE_PRESETS[juicePreset].camera.shakeScale);
    assert.equal(c.presentation!.juice.hitStopScale, JUICE_PRESETS[juicePreset].juice.hitStopScale);
    assert.equal(c.presentation!.juice.towerRuneGlow, JUICE_PRESETS[juicePreset].juice.towerRuneGlow);
    assert.equal(
      c.presentation!.juice.towerBannersEnabled,
      JUICE_PRESETS[juicePreset].juice.towerBannersEnabled,
    );
    assert.equal(c.presentation!.juice.unitAuraIntensity, JUICE_PRESETS[juicePreset].juice.unitAuraIntensity);
    assert.equal(c.presentation!.juice.weaponVfxScale, JUICE_PRESETS[juicePreset].juice.weaponVfxScale);
    assert.equal(
      c.presentation!.juice.coreAstrolabeSpeed,
      JUICE_PRESETS[juicePreset].juice.coreAstrolabeSpeed,
    );
    assert.equal(
      c.presentation!.juice.groundScorchIntensity,
      JUICE_PRESETS[juicePreset].juice.groundScorchIntensity,
    );
    assert.equal(
      c.presentation!.juice.portraitOriginTintStrength,
      JUICE_PRESETS[juicePreset].juice.portraitOriginTintStrength,
    );
    assert.equal(
      c.presentation!.juice.portraitBackdropVignette,
      JUICE_PRESETS[juicePreset].juice.portraitBackdropVignette,
    );
    assert.equal(c.presentation!.juice.cardFlipSpeed, JUICE_PRESETS[juicePreset].juice.cardFlipSpeed);
    assert.equal(
      c.presentation!.juice.cardFlipPerspective,
      JUICE_PRESETS[juicePreset].juice.cardFlipPerspective,
    );
    assert.equal(
      c.presentation!.juice.cardFlipFoilIntensity,
      JUICE_PRESETS[juicePreset].juice.cardFlipFoilIntensity,
    );
    assert.equal(
      c.presentation!.juice.cardFlipEdgeThickness,
      JUICE_PRESETS[juicePreset].juice.cardFlipEdgeThickness,
    );
    assert.equal(c.presentation!.juice.cardFlipLiftPx, JUICE_PRESETS[juicePreset].juice.cardFlipLiftPx);
    assert.equal(c.presentation!.juice.cardTiltStrength, JUICE_PRESETS[juicePreset].juice.cardTiltStrength);
    assert.equal(
      c.presentation!.juice.mergeAscensionIntensity,
      JUICE_PRESETS[juicePreset].juice.mergeAscensionIntensity,
    );
    assert.equal(
      c.presentation!.juice.overtimeEdgeIntensity,
      JUICE_PRESETS[juicePreset].juice.overtimeEdgeIntensity,
    );
    assert.equal(
      c.presentation!.juice.unitDissolveDuration,
      JUICE_PRESETS[juicePreset].juice.unitDissolveDuration,
    );
    assert.equal(
      c.presentation!.juice.unitDissolveEdgeGlow,
      JUICE_PRESETS[juicePreset].juice.unitDissolveEdgeGlow,
    );
    assert.equal(
      c.presentation!.juice.collapseVfxScale,
      JUICE_PRESETS[juicePreset].juice.collapseVfxScale,
    );
    assert.equal(
      c.presentation!.juice.vsIntroSlamScale,
      JUICE_PRESETS[juicePreset].juice.vsIntroSlamScale,
    );
    assert.doesNotThrow(() => validateContent(c));
  }

  delete c.gameplay!.arena!.pacing;
  for (const pacingId of ['blitz', 'classic', 'castle_crush'] as const) {
    assert.equal(applyPacingPreset(c, pacingId), true);
    assert.deepEqual(c.gameplay!.arena!.pacing!.phases, PACING_PRESETS[pacingId]);
    assert.doesNotThrow(() => validateContent(c));
  }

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
  c.presentation!.spellVfx.fire.trauma = 0.99;
  c.presentation!.combatUi.hpTickStep = 750;
  c.presentation!.combatUi.manaBarGlow = 2.4;
  c.presentation!.combatUi.sidePillarDetail = 0.35;
  c.presentation!.combatUi.deckGridColumns = 6;
  c.presentation!.combatUi.mobileTouchScale = 1.25;
  c.presentation!.combatUi.cancelZoneEnabled = false;
  c.presentation!.combatUi.longPressPreviewSec = 0.85;
  c.presentation!.combatUi.ultCutinCooldownSec = 8.0;
  c.presentation!.combatUi.sceneTransitionSec = 0.3;
  c.presentation!.environment.bastionPortalGlow = 3.2;
  c.presentation!.environment.draftTableGlow = 2.4;
  c.presentation!.environment.abyssMistIntensity = 2.1;
  c.presentation!.environment.abyssEmberCount = 36;
  c.presentation!.environment.phaseAtmosphereShift = 1.65;
  c.presentation!.juice.coreAstrolabeSpeed = 4.5;
  c.presentation!.juice.cardFlipSpeed = 2.1;
  c.presentation!.juice.cardTiltStrength = 0.45;
  c.presentation!.juice.unitDissolveDuration = 1.1;
  c.presentation!.juice.unitDissolveEdgeGlow = 3.4;
  c.presentation!.juice.collapseVfxScale = 1.75;
  c.presentation!.juice.vsIntroSlamScale = 1.6;
  c.presentation!.campaign.riverGlow = 2.2;
  c.audio!.master = 0.1;
  c.audio!.adaptiveBgmIntensity = 1.8;
  c.communication!.cooldownSeconds = 9;
  c.gameplay!.startingMana = 7;
  c.meta!.starterProfile.gold = 12345;
  c.meta!.vault.title = 'Edited';
  c.meta!.forge.maxLevel = 35;
  c.meta!.news[0].title = 'Edited News';
  c.meta!.deckPresets[0].name = 'Edited Preset';
  c.meta!.arenaDecks.defaultPlayerDeck = [...c.meta!.deckPresets[1].cards];
  c.meta!.traits.origins.dawn.name = 'Edited Dawn';
  c.meta!.copy.mulliganTitle = 'Edited Mulligan';
  c.meta!.quests[0].title = 'Edited Quest';
  c.meta!.campaign.chapterTitles[0] = 'Edited Chapter 1';
  c.economy.winGold = 999;

  for (const key of [
    'heroes:solan',
    'map',
    'vfx:spells',
    'vfx:combatUi',
    'vfx',
    'audio',
    'communication',
    'gameplay',
    'meta:starter',
    'meta:chests',
    'meta:vault',
    'meta:clan',
    'meta:events',
    'meta:news',
    'meta:forge',
    'meta:presets',
    'meta:arenaDecks',
    'meta:traits',
    'meta:copy',
    'meta:quests',
    'meta:ranks',
    'meta:campaign',
    'meta:boss',
    'meta:tutorial',
    'meta',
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
  assert.equal(c.presentation!.spellVfx.fire.trauma, def.presentation!.spellVfx.fire.trauma);
  assert.equal(c.presentation!.combatUi.hpTickStep, def.presentation!.combatUi.hpTickStep);
  assert.equal(c.presentation!.combatUi.manaBarGlow, def.presentation!.combatUi.manaBarGlow);
  assert.equal(c.presentation!.combatUi.sidePillarDetail, def.presentation!.combatUi.sidePillarDetail);
  assert.equal(c.presentation!.combatUi.deckGridColumns, def.presentation!.combatUi.deckGridColumns);
  assert.equal(c.presentation!.combatUi.mobileTouchScale, def.presentation!.combatUi.mobileTouchScale);
  assert.equal(c.presentation!.combatUi.cancelZoneEnabled, def.presentation!.combatUi.cancelZoneEnabled);
  assert.equal(c.presentation!.combatUi.longPressPreviewSec, def.presentation!.combatUi.longPressPreviewSec);
  assert.equal(c.presentation!.combatUi.ultCutinCooldownSec, def.presentation!.combatUi.ultCutinCooldownSec);
  assert.equal(c.presentation!.combatUi.sceneTransitionSec, def.presentation!.combatUi.sceneTransitionSec);
  assert.equal(
    c.presentation!.environment.bastionPortalGlow,
    def.presentation!.environment.bastionPortalGlow,
  );
  assert.equal(c.presentation!.environment.draftTableGlow, def.presentation!.environment.draftTableGlow);
  assert.equal(
    c.presentation!.environment.abyssMistIntensity,
    def.presentation!.environment.abyssMistIntensity,
  );
  assert.equal(c.presentation!.environment.abyssEmberCount, def.presentation!.environment.abyssEmberCount);
  assert.equal(
    c.presentation!.environment.phaseAtmosphereShift,
    def.presentation!.environment.phaseAtmosphereShift,
  );
  assert.equal(c.presentation!.juice.coreAstrolabeSpeed, def.presentation!.juice.coreAstrolabeSpeed);
  assert.equal(c.presentation!.juice.cardFlipSpeed, def.presentation!.juice.cardFlipSpeed);
  assert.equal(c.presentation!.juice.cardTiltStrength, def.presentation!.juice.cardTiltStrength);
  assert.equal(c.presentation!.juice.unitDissolveDuration, def.presentation!.juice.unitDissolveDuration);
  assert.equal(c.presentation!.juice.unitDissolveEdgeGlow, def.presentation!.juice.unitDissolveEdgeGlow);
  assert.equal(c.presentation!.juice.collapseVfxScale, def.presentation!.juice.collapseVfxScale);
  assert.equal(c.presentation!.juice.vsIntroSlamScale, def.presentation!.juice.vsIntroSlamScale);
  assert.equal(c.presentation!.campaign.riverGlow, def.presentation!.campaign.riverGlow);
  assert.equal(c.audio!.master, def.audio!.master);
  assert.equal(c.audio!.adaptiveBgmIntensity, def.audio!.adaptiveBgmIntensity);
  assert.equal(c.communication!.cooldownSeconds, def.communication!.cooldownSeconds);
  assert.equal(c.gameplay!.startingMana, def.gameplay!.startingMana);
  assert.equal(c.meta!.starterProfile.gold, def.meta!.starterProfile.gold);
  assert.equal(c.meta!.vault.title, def.meta!.vault.title);
  assert.equal(c.meta!.traits.origins.dawn.name, def.meta!.traits.origins.dawn.name);
  assert.equal(c.meta!.copy.mulliganTitle, def.meta!.copy.mulliganTitle);
  assert.equal(c.meta!.campaign.chapterTitles[0], def.meta!.campaign.chapterTitles[0]);
  assert.equal(c.economy.winGold, def.economy.winGold);

  // Verify granular meta:boss reset preserves campaign stages
  c.meta!.campaign.stages[0].name = 'Edited Stage 1';
  c.meta!.campaign.boss.spawnX = 11.1;
  assert.equal(applySectionReset(c, 'meta:boss'), true);
  assert.equal(c.meta!.campaign.boss.spawnX, def.meta!.campaign.boss.spawnX);
  assert.equal(c.meta!.campaign.stages[0].name, 'Edited Stage 1');
});
