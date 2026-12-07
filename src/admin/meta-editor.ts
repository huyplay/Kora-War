import type { ContentConfig } from '../data/content';
import { metaOf, type BossPhaseDef, type RewardBundle } from '../data/meta';
import type { RuleModuleStatus } from '../data/rule-modules';
import { deckCardsEditor } from './deck-editor';
import { ruleModulesManifest, selectField } from './gameplay-editor';
import { esc, input, resetButton } from './html';

const DIFFICULTIES: Record<string, string> = {
  story: 'Cốt truyện (story)',
  normal: 'Thường (normal)',
  hard: 'Khó (hard)',
};

const PHASE_KINDS: Record<string, string> = {
  enrage: 'Cuồng nộ (enrage)',
  summon: 'Triệu hồi (summon)',
  shockwave: 'Sóng chấn động (shockwave)',
};

const QUEST_CATEGORIES: Record<string, string> = {
  daily: 'Nhiệm vụ ngày (daily)',
  achieve: 'Thành tựu (achieve)',
  achievement: 'Thành tựu (achievement)',
};

const QUEST_STATS: Record<string, string> = {
  matchesPlayed: 'Trận đã đấu (matchesPlayed)',
  wins: 'Chiến thắng (wins)',
  towersDestroyed: 'Trụ đã phá (towersDestroyed)',
  merges2Star: 'Hợp nhất 2★ (merges2Star)',
  merges3Star: 'Hợp nhất 3★ (merges3Star)',
  cardsForged: 'Thẻ đã rèn (cardsForged)',
  chestsOpened: 'Rương đã mở (chestsOpened)',
  sandboxTested: 'Thử nghiệm Sandbox (sandboxTested)',
};

const EVENT_ICON_KEYS: Record<string, string> = {
  silver: 'Rương Bạc (silver)',
  gold: 'Rương Vàng (gold)',
  magic: 'Rương Ma Thuật (magic)',
  coin: 'Tiền Vàng (coin)',
  card: 'Thẻ Thường (card)',
  card_gold: 'Thẻ Vàng (card_gold)',
  card_epic: 'Thẻ Sử Thi (card_epic)',
};

const check = (path: string, label: string, value: boolean) =>
  `<label class="checkbox"><input type="checkbox" data-bool="${esc(path)}" ${value ? 'checked' : ''}>${esc(label)}</label>`;

function rewardsGrid(prefix: string, r: RewardBundle, labels = { gold: 'Vàng', gems: 'Đá quý', xp: 'XP' }) {
  return `${input(`${prefix}.gold`, labels.gold, r.gold)}${input(`${prefix}.gems`, labels.gems, r.gems)}${input(`${prefix}.xp`, labels.xp, r.xp)}`;
}

function phaseFields(prefix: string, phase: BossPhaseDef) {
  return `<div class="form-grid rules-grid">${input(`${prefix}.atHpRatio`, 'Ngưỡng HP kích hoạt (0–1)', phase.atHpRatio)}${selectField(`${prefix}.kind`, 'Loại phase', phase.kind, PHASE_KINDS)}${input(`${prefix}.label`, 'Nhãn hiển thị', phase.label, 'text')}</div>`;
}

/** Renders the full Meta & Campaign studio editor for `content.meta`. */
export function metaEditor(c: ContentConfig, modules: RuleModuleStatus[] = []): string {
  const m = metaOf(c);
  const heroOptions = Object.fromEntries(c.heroes.map((h) => [h.id, `${h.name} (${h.id})`]));

  return `<article class="panel gameplay-intro"><div class="section-title"><div><span class="eyebrow">DATABASE · META & CAMPAIGN</span><h2>Meta & Chiến dịch</h2></div>${resetButton('meta')}</div><p>Chỉnh toàn bộ hồ sơ khởi đầu, cấp Thành chính, bậc xếp hạng, BXH bot, hướng dẫn tân thủ, phần thưởng trận đấu, rương báu, kho tinh hoa, bang hội, sự kiện tuần, bản tin, lò rèn, bộ bài mẫu, nhiệm vụ, 10 ải chiến dịch, chế độ Ác mộng, Thử thách ngày và thông số Boss.</p><nav class="gameplay-nav"><a href="#meta-starter">Hồ sơ khởi đầu</a><a href="#meta-castle">Thành chính</a><a href="#meta-ranks">Xếp hạng</a><a href="#meta-leaderboard">AI & BXH</a><a href="#meta-tutorial">Hướng dẫn</a><a href="#meta-rewards">Thưởng trận</a><a href="#meta-chests">Rương báu</a><a href="#meta-vault">Kho Tinh Hoa</a><a href="#meta-clan">Bang hội</a><a href="#meta-events">Sự kiện</a><a href="#meta-news">Bản tin</a><a href="#meta-forge">Lò rèn</a><a href="#meta-presets">Bộ bài mẫu</a><a href="#meta-quests">Nhiệm vụ</a><a href="#meta-campaign">Chiến dịch (10 ải)</a><a href="#meta-nightmare">Ác mộng & Ngày</a><a href="#meta-boss">Boss</a></nav></article>
  ${ruleModulesManifest(modules)}
  <article class="panel" id="meta-starter"><h3>Hồ sơ khởi đầu người chơi mới</h3>
    <p class="muted">Tài nguyên và điểm xếp hạng mặc định khi khởi tạo hồ sơ người chơi mới.</p>
    <div class="form-grid rules-grid">
      ${input('meta.starterProfile.gold', 'Vàng khởi đầu (gold)', m.starterProfile.gold)}
      ${input('meta.starterProfile.gems', 'Đá quý khởi đầu (gems)', m.starterProfile.gems)}
      ${input('meta.starterProfile.xp', 'Kinh nghiệm khởi đầu (xp)', m.starterProfile.xp)}
      ${input('meta.starterProfile.rankPoints', 'Điểm xếp hạng khởi đầu (rankPoints)', m.starterProfile.rankPoints)}
    </div>
  </article>
  <article class="panel" id="meta-castle"><h3>Cấp lâu đài / Thành chính</h3>
    <p class="muted">Công thức tính cấp Thành chính từ XP tích lũy (cấp tối đa phải ≥ cấp nền).</p>
    <div class="form-grid rules-grid">
      ${input('meta.castleLevel.baseLevel', 'Cấp nền ban đầu (baseLevel)', m.castleLevel.baseLevel)}
      ${input('meta.castleLevel.xpPerLevel', 'XP mỗi cấp (xpPerLevel)', m.castleLevel.xpPerLevel)}
      ${input('meta.castleLevel.maxLevel', 'Cấp tối đa (maxLevel)', m.castleLevel.maxLevel)}
    </div>
  </article>
  <article class="panel" id="meta-ranks">
    <div class="section-title"><h3>Bậc xếp hạng (${m.rankTiers.length})</h3><div class="effect-actions">${resetButton('meta:ranks', '↺ Mặc định bậc')}<button type="button" data-meta-rank-add ${m.rankTiers.length >= 16 ? 'disabled' : ''}>+ Thêm bậc xếp hạng</button></div></div>
    <p class="muted">Hỗ trợ 2–16 bậc. Bậc đầu tiên bắt buộc có <code>minPoints = 0</code> và điểm tối thiểu các bậc sau phải tăng dần.</p>
    <div class="trophy-road-strip" aria-label="Trophy Road">${m.rankTiers
      .map(
        (rt) => `<div class="trophy-node" style="--tier-color:${esc(rt.color)}"><i></i><b>${esc(rt.name)}</b><span>${rt.minPoints} đ</span></div>`,
      )
      .join('')}</div>
    ${m.rankTiers
      .map(
        (rt, i) => `<div class="effect-editor"><div class="section-title"><strong>Bậc ${i + 1} · ${esc(rt.name)}</strong><button type="button" data-meta-rank-remove="${i}" ${m.rankTiers.length <= 2 ? 'disabled' : ''}>Xoá bậc</button></div><div class="form-grid rules-grid">${input(`meta.rankTiers.${i}.id`, 'ID bậc', rt.id, 'text')}${input(`meta.rankTiers.${i}.name`, 'Tên bậc', rt.name, 'text')}${input(`meta.rankTiers.${i}.minPoints`, i === 0 ? 'Điểm tối thiểu (bậc 1 = 0)' : 'Điểm tối thiểu (tăng dần)', rt.minPoints, 'number', i === 0 ? 'min="0" max="0" readonly' : 'min="1"')}${input(`meta.rankTiers.${i}.color`, 'Màu bậc (#RRGGBB)', rt.color, 'color')}</div></div>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-leaderboard">
    <div class="section-title"><h3>Đối thủ AI & Bảng xếp hạng Bot (${m.leaderboardBots.length} / 20)</h3><button type="button" data-meta-bot-add ${m.leaderboardBots.length >= 20 ? 'disabled' : ''}>+ Thêm Bot BXH</button></div>
    ${input('meta.aiOpponentName', 'Tên đối thủ AI mặc định (aiOpponentName)', m.aiOpponentName, 'text')}
    ${m.leaderboardBots
      .map(
        (bot, i) => `<div class="effect-editor"><div class="section-title"><strong>Bot #${i + 1} · ${esc(bot.name)}</strong><button type="button" data-meta-bot-remove="${i}" ${m.leaderboardBots.length <= 1 ? 'disabled' : ''}>Xoá</button></div><div class="form-grid rules-grid">${input(`meta.leaderboardBots.${i}.name`, 'Tên người chơi', bot.name, 'text')}${input(`meta.leaderboardBots.${i}.clan`, 'Bang hội', bot.clan, 'text')}${input(`meta.leaderboardBots.${i}.points`, 'Điểm xếp hạng', bot.points)}${input(`meta.leaderboardBots.${i}.color`, 'Màu tên', bot.color, 'color')}</div></div>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-tutorial">
    <div class="section-title"><h3>Hướng dẫn tân thủ (Tutorial)</h3>${resetButton('meta:tutorial', '↺ Mặc định hướng dẫn')}</div>
    ${check('meta.tutorial.enabled', 'Bật chuỗi hướng dẫn tân thủ (tutorial.enabled)', m.tutorial.enabled)}
    <h4>Phần thưởng hoàn thành hướng dẫn</h4>
    <div class="form-grid rules-grid">${rewardsGrid('meta.tutorial.reward', m.tutorial.reward)}</div>
    <h4>4 Bước hướng dẫn cố định</h4>
    <div class="form-grid">${m.tutorial.steps
      .map((step, i) => `<label>Bước ${i + 1}<textarea data-path="meta.tutorial.steps.${i}" rows="2">${esc(step)}</textarea></label>`)
      .join('')}</div>
  </article>
  <article class="panel" id="meta-rewards"><h3>Phần thưởng trận đấu</h3>
    <div class="columns">
      <div class="effect-editor"><h4>Thắng trận (win)</h4><div class="form-grid">${rewardsGrid('meta.matchRewards.win', m.matchRewards.win)}${input('meta.matchRewards.win.rankPoints', 'Điểm xếp hạng (+)', m.matchRewards.win.rankPoints)}</div></div>
      <div class="effect-editor"><h4>Thua trận (loss)</h4><div class="form-grid">${rewardsGrid('meta.matchRewards.loss', m.matchRewards.loss)}${input('meta.matchRewards.loss.rankPoints', 'Điểm xếp hạng (−)', m.matchRewards.loss.rankPoints)}</div></div>
    </div>
  </article>
  <article class="panel" id="meta-chests"><div class="section-title"><h3>Rương báu & tăng tốc mở khoá</h3>${resetButton('meta:chests', '↺ Mặc định rương')}</div>
    <div class="form-grid rules-grid">
      ${[0, 1, 2].map((i) => input(`meta.chests.initialUnlockSeconds.${i}`, `Mở khoá ban đầu Ô ${i + 1} (s)`, m.chests.initialUnlockSeconds[i])).join('')}
      ${[0, 1, 2].map((i) => input(`meta.chests.resetUnlockSeconds.${i}`, `Mở khoá reset Ô ${i + 1} (s)`, m.chests.resetUnlockSeconds[i])).join('')}
      ${input('meta.chests.readyOpenGems', 'Gem mở rương sẵn sàng', m.chests.readyOpenGems)}
      ${input('meta.chests.victoryCrowns', 'Số vương miện mở Rương Thắng', m.chests.victoryCrowns, 'number', 'min="1" max="50"')}
      ${[0, 1, 2].map((i) => input(`meta.chests.cardBonusCopies.${i}`, `Bản sao thưởng Ô thẻ ${i + 1}`, m.chests.cardBonusCopies[i], 'number', 'min="1" max="100"')).join('')}
      ${input('meta.chests.speedup.secondsPerGem', 'Giây giảm mỗi Gem', m.chests.speedup.secondsPerGem)}
      ${input('meta.chests.speedup.minGems', 'Gem tăng tốc tối thiểu', m.chests.speedup.minGems)}
      ${input('meta.chests.speedup.maxGems', 'Gem tăng tốc tối đa', m.chests.speedup.maxGems)}
    </div>
    <h4>Phần thưởng mở rương chung</h4>
    <div class="form-grid rules-grid">${rewardsGrid('meta.chests.openReward', m.chests.openReward)}</div>
    <h4>Phần thưởng theo loại Rương (Silver / Gold / Magic)</h4>
    <div class="columns">
      ${(
        [
          ['silver', 'Rương Bạc (silver)'],
          ['gold', 'Rương Vàng (gold)'],
          ['magic', 'Rương Ma Thuật (magic)'],
        ] as const
      )
        .map(
          ([tier, label]) =>
            `<div class="effect-editor"><h4>${label}</h4><div class="form-grid rules-grid">${rewardsGrid(`meta.chests.tierRewards.${tier}`, m.chests.tierRewards[tier])}</div></div>`,
        )
        .join('')}
    </div>
  </article>
  <article class="panel" id="meta-vault"><div class="section-title"><h3>Kho Tinh Hoa (Vault)</h3>${resetButton('meta:vault', '↺ Mặc định kho')}</div>
    ${check('meta.vault.enabled', 'Bật tính năng Kho Tinh Hoa', m.vault.enabled)}
    <div class="form-grid rules-grid">
      ${input('meta.vault.title', 'Tiêu đề Kho', m.vault.title, 'text')}
      ${input('meta.vault.maxTier', 'Cấp kho tối đa (maxTier)', m.vault.maxTier, 'number', 'min="1" max="50"')}
      ${input('meta.vault.bonusCardCopies', 'Mảnh thẻ thưởng khi đập kho', m.vault.bonusCardCopies, 'number', 'min="0" max="50"')}
      ${input('meta.vault.baseCapacityGold', 'Sức chứa vàng cơ bản', m.vault.baseCapacityGold)}
      ${input('meta.vault.goldCapacityPerTier', 'Vàng tăng mỗi cấp', m.vault.goldCapacityPerTier)}
      ${input('meta.vault.baseCapacityXp', 'Sức chứa XP cơ bản', m.vault.baseCapacityXp)}
      ${input('meta.vault.xpCapacityPerTier', 'XP tăng mỗi cấp', m.vault.xpCapacityPerTier)}
      ${input('meta.vault.baseGemCost', 'Giá Gem mở cơ bản', m.vault.baseGemCost)}
      ${input('meta.vault.gemCostPerTier', 'Gem tăng mỗi cấp', m.vault.gemCostPerTier)}
      ${input('meta.vault.minCrackRatio', 'Tỷ lệ tối thiểu để đập (0–1)', m.vault.minCrackRatio)}
    </div>
    <div class="columns">
      <div class="effect-editor"><h4>Tích luỹ khi Thắng (bankPerWin)</h4><div class="form-grid rules-grid">${input('meta.vault.bankPerWin.gold', 'Vàng', m.vault.bankPerWin.gold)}${input('meta.vault.bankPerWin.xp', 'XP', m.vault.bankPerWin.xp)}${input('meta.vault.bankPerWin.fillPoints', 'Điểm nạp', m.vault.bankPerWin.fillPoints)}</div></div>
      <div class="effect-editor"><h4>Tích luỹ khi Thua (bankPerLoss)</h4><div class="form-grid rules-grid">${input('meta.vault.bankPerLoss.gold', 'Vàng', m.vault.bankPerLoss.gold)}${input('meta.vault.bankPerLoss.xp', 'XP', m.vault.bankPerLoss.xp)}${input('meta.vault.bankPerLoss.fillPoints', 'Điểm nạp', m.vault.bankPerLoss.fillPoints)}</div></div>
    </div>
  </article>
  <article class="panel" id="meta-clan"><div class="section-title"><h3>Bang Hội (Clan)</h3>${resetButton('meta:clan', '↺ Mặc định bang hội')}</div>
    <div class="form-grid rules-grid">
      ${input('meta.clan.defaultName', 'Tên bang hội mặc định', m.clan.defaultName, 'text')}
      ${input('meta.clan.tag', 'Tag bang hội', m.clan.tag, 'text')}
      ${input('meta.clan.description', 'Mô tả bang hội', m.clan.description, 'text')}
      ${input('meta.clan.memberCount', 'Số thành viên hiện tại', m.clan.memberCount, 'number', 'min="1" max="100"')}
      ${input('meta.clan.maxMembers', 'Thành viên tối đa', m.clan.maxMembers, 'number', 'min="1" max="100"')}
      ${input('meta.clan.minRankPoints', 'Điểm xếp hạng tối thiểu', m.clan.minRankPoints)}
      ${input('meta.clan.requestCooldownSec', 'Hồi xin thẻ (s)', m.clan.requestCooldownSec, 'number', 'min="60" max="86400"')}
      ${input('meta.clan.requestCardCopies', 'Số mảnh mỗi lần xin', m.clan.requestCardCopies, 'number', 'min="1" max="50"')}
      ${input('meta.clan.requestXpBonus', 'XP thưởng khi xin thẻ', m.clan.requestXpBonus)}
      ${input('meta.clan.donateGoldReward', 'Vàng thưởng khi hiến tặng', m.clan.donateGoldReward)}
      ${input('meta.clan.donateXpReward', 'XP thưởng khi hiến tặng', m.clan.donateXpReward)}
    </div>
    <div class="section-title"><h4>Tin nhắn mẫu Bang hội (${m.clan.seedMessages.length} / 20)</h4><button type="button" data-meta-clan-msg-add ${m.clan.seedMessages.length >= 20 ? 'disabled' : ''}>+ Thêm tin nhắn</button></div>
    ${m.clan.seedMessages
      .map(
        (msg, i) => `<div class="effect-editor"><div class="section-title"><strong>Tin nhắn ${i + 1} · ${esc(msg.sender)}</strong><button type="button" data-meta-clan-msg-remove="${i}" ${m.clan.seedMessages.length <= 1 ? 'disabled' : ''}>Xoá</button></div><div class="form-grid rules-grid">${input(`meta.clan.seedMessages.${i}.sender`, 'Người gửi', msg.sender, 'text')}${input(`meta.clan.seedMessages.${i}.role`, 'Chức vụ', msg.role, 'text')}${input(`meta.clan.seedMessages.${i}.timeLabel`, 'Nhãn thời gian', msg.timeLabel, 'text')}${input(`meta.clan.seedMessages.${i}.color`, 'Màu tên', msg.color, 'color')}${input(`meta.clan.seedMessages.${i}.text`, 'Nội dung', msg.text, 'text')}</div></div>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-events"><div class="section-title"><h3>Sự kiện & mốc thưởng tuần</h3>${resetButton('meta:events', '↺ Mặc định sự kiện')}</div>
    <div class="form-grid rules-grid">
      ${input('meta.events.seasonId', 'Mã mùa giải (seasonId)', m.events.seasonId, 'text')}
      ${input('meta.events.title', 'Tiêu đề sự kiện', m.events.title, 'text')}
      ${input('meta.events.resetLabel', 'Nhãn chu kỳ / làm mới', m.events.resetLabel, 'text')}
      ${input('meta.events.modeBadge', 'Huy hiệu chế độ (modeBadge)', m.events.modeBadge, 'text')}
      ${input('meta.events.modeTitle', 'Tên chế độ (modeTitle)', m.events.modeTitle, 'text')}
      ${input('meta.events.subtitle', 'Mô tả phụ (subtitle)', m.events.subtitle, 'text')}
    </div>
    <div class="event-track-strip" aria-label="Weekly Event Track">${m.events.milestones
      .map(
        (ms, i) => `<div class="event-node ${ms.highlight ? 'highlight' : ''}"><span>#${i + 1} · ${esc(ms.iconKey)}</span><b>${esc(ms.label)}</b><small>${ms.requiredWins} thắng</small></div>`,
      )
      .join('')}</div>
    <div class="section-title"><h4>Các mốc thưởng (${m.events.milestones.length} / 12)</h4><button type="button" data-meta-milestone-add ${m.events.milestones.length >= 12 ? 'disabled' : ''}>+ Thêm mốc thưởng</button></div>
    ${m.events.milestones
      .map((ms, i) => {
        const iconOptions = Object.hasOwn(EVENT_ICON_KEYS, ms.iconKey)
          ? EVENT_ICON_KEYS
          : { ...EVENT_ICON_KEYS, [ms.iconKey]: ms.iconKey };
        return `<div class="effect-editor"><div class="section-title"><strong>Mốc ${i + 1} · ${esc(ms.label)} (${esc(ms.id)})</strong><button type="button" data-meta-milestone-remove="${i}" ${m.events.milestones.length <= 1 ? 'disabled' : ''}>Xoá mốc</button></div><div class="form-grid rules-grid">${input(`meta.events.milestones.${i}.id`, 'ID mốc', ms.id, 'text')}${selectField(`meta.events.milestones.${i}.iconKey`, 'Biểu tượng (iconKey)', ms.iconKey, iconOptions)}${input(`meta.events.milestones.${i}.label`, 'Nhãn mốc', ms.label, 'text')}${input(`meta.events.milestones.${i}.requiredWins`, 'Số thắng yêu cầu', ms.requiredWins, 'number', 'min="1" max="200"')}${input(`meta.events.milestones.${i}.reward.gold`, 'Thưởng Vàng', ms.reward.gold)}${input(`meta.events.milestones.${i}.reward.gems`, 'Thưởng Đá quý', ms.reward.gems)}${input(`meta.events.milestones.${i}.reward.xp`, 'Thưởng XP', ms.reward.xp)}${input(`meta.events.milestones.${i}.reward.cardCopies`, 'Thưởng Mảnh thẻ', ms.reward.cardCopies)}${check(`meta.events.milestones.${i}.highlight`, 'Nổi bật (highlight)', ms.highlight)}</div></div>`;
      })
      .join('')}
  </article>
  <article class="panel" id="meta-news">
    <div class="section-title"><h3>Bản tin cập nhật (${m.news.length} / 12)</h3><button type="button" data-meta-news-add ${m.news.length >= 12 ? 'disabled' : ''}>+ Thêm bản tin</button></div>
    ${m.news
      .map(
        (item, i) => `<div class="effect-editor"><div class="section-title"><strong>Tin ${i + 1} · ${esc(item.title)}</strong><button type="button" data-meta-news-remove="${i}" ${m.news.length <= 1 ? 'disabled' : ''}>Xoá</button></div>${input(`meta.news.${i}.title`, 'Tiêu đề', item.title, 'text')}<label>Nội dung<textarea data-path="meta.news.${i}.body" rows="2">${esc(item.body)}</textarea></label></div>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-forge"><h3>Lò rèn (Forge)</h3>
    <div class="form-grid rules-grid">
      ${input('meta.forge.maxLevel', 'Cấp thẻ tối đa', m.forge.maxLevel)}
      ${input('meta.forge.levelStatGrowth', 'Tăng chỉ số mỗi cấp', m.forge.levelStatGrowth)}
      ${input('meta.forge.costPerMana', 'Vàng cơ bản × Mana', m.forge.costPerMana)}
      ${input('meta.forge.costPerLevel', 'Vàng tăng theo cấp', m.forge.costPerLevel)}
      ${input('meta.forge.xpPerMana', 'XP nhận × Mana', m.forge.xpPerMana)}
    </div>
    <div class="section-title"><h4>Ưu đãi rèn hằng ngày (Daily Deals)</h4><button type="button" data-meta-deal-add ${m.forge.dailyDeals.length >= 10 ? 'disabled' : ''}>+ Thêm deal rèn</button></div>
    ${m.forge.dailyDeals
      .map(
        (deal, i) =>
          `<div class="effect-editor"><div class="section-title"><strong>Deal ${i + 1}</strong><button type="button" data-meta-deal-remove="${i}" ${m.forge.dailyDeals.length <= 1 ? 'disabled' : ''}>Xoá</button></div><div class="form-grid rules-grid">${selectField(`meta.forge.dailyDeals.${i}.heroId`, 'Tướng', deal.heroId, heroOptions)}${input(`meta.forge.dailyDeals.${i}.goldCost`, 'Giá vàng', deal.goldCost)}${input(`meta.forge.dailyDeals.${i}.xpGain`, 'XP nhận', deal.xpGain)}${input(`meta.forge.dailyDeals.${i}.copies`, 'Số mảnh (copies)', deal.copies ?? 1, 'number', 'min="1" max="50"')}</div></div>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-presets">
    <div class="section-title"><h3>Bộ bài mẫu (Deck Presets)</h3><button type="button" data-meta-preset-add ${m.deckPresets.length >= 10 ? 'disabled' : ''}>+ Thêm bộ bài mẫu</button></div>
    ${m.deckPresets
      .map(
        (preset, i) => `<details class="config-card" open>
          <summary>${esc(preset.name)} (${esc(preset.id)}) · ${preset.cards.length} thẻ</summary>
          <div class="form-grid">
            ${input(`meta.deckPresets.${i}.id`, 'ID preset', preset.id, 'text')}
            ${input(`meta.deckPresets.${i}.name`, 'Tên hiển thị', preset.name, 'text')}
            ${input(`meta.deckPresets.${i}.tag`, 'Nhãn tộc/hệ', preset.tag, 'text')}
            ${input(`meta.deckPresets.${i}.color`, 'Màu nhận diện', preset.color, 'color')}
          </div>
          ${deckCardsEditor(`meta.deckPresets.${i}.cards`, 'Danh sách 14 thẻ bài', preset.cards, c, true)}
          <div class="inline-actions"><button type="button" data-meta-preset-remove="${i}" ${m.deckPresets.length <= 1 ? 'disabled' : ''}>Xoá bộ bài mẫu</button></div>
        </details>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-quests">
    <div class="section-title"><h3>Nhiệm vụ & Thành tựu (${m.quests.length})</h3><button type="button" data-meta-quest-add ${m.quests.length >= 50 ? 'disabled' : ''}>+ Thêm nhiệm vụ</button></div>
    ${m.quests
      .map(
        (q, i) => `<details class="config-card">
          <summary>${esc(q.title)} · <code>${esc(q.id)}</code> · ${esc(q.category)} (${q.target})</summary>
          <div class="form-grid rules-grid">
            ${input(`meta.quests.${i}.id`, 'ID nhiệm vụ', q.id, 'text')}
            ${selectField(`meta.quests.${i}.category`, 'Phân loại', q.category, QUEST_CATEGORIES)}
            ${selectField(`meta.quests.${i}.stat`, 'Chỉ số theo dõi', q.stat, QUEST_STATS)}
            ${input(`meta.quests.${i}.title`, 'Tiêu đề', q.title, 'text')}
            ${input(`meta.quests.${i}.desc`, 'Mô tả', q.desc, 'text')}
            ${input(`meta.quests.${i}.target`, 'Mục tiêu', q.target)}
            ${input(`meta.quests.${i}.iconGroup`, 'Nhóm icon', q.iconGroup, 'text')}
            ${input(`meta.quests.${i}.iconKey`, 'Mã icon', q.iconKey, 'text')}
            ${rewardsGrid(`meta.quests.${i}`, q)}
          </div>
          <div class="inline-actions"><button type="button" data-meta-quest-remove="${i}" ${m.quests.length <= 1 ? 'disabled' : ''}>Xoá nhiệm vụ</button></div>
        </details>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-campaign"><div class="section-title"><h3>Chiến dịch · 10 ải cố định</h3>${resetButton('meta:campaign', '↺ Mặc định chiến dịch')}</div>
    <div class="meta-banner"><strong>Lưu ý:</strong> 10 ải gắn cố định với bản đồ 10 node trong client Godot, nên chỉnh sửa tại chỗ không thêm/xoá ải.</div>
    <div class="form-grid rules-grid">
      ${input('meta.campaign.starThresholds.0', 'Ngưỡng 2★ (tỷ lệ máu lõi còn lại)', m.campaign.starThresholds[0])}
      ${input('meta.campaign.starThresholds.1', 'Ngưỡng 3★ (tỷ lệ máu lõi còn lại)', m.campaign.starThresholds[1])}
      ${input('meta.campaign.repeatRewardRatio', 'Tỷ lệ thưởng khi đánh lại (0–1)', m.campaign.repeatRewardRatio)}
    </div>
    ${m.campaign.stages
      .map(
        (s, i) => `<details class="config-card">
          <summary>Ải ${s.index + 1} · ${esc(s.name)} (${esc(s.id)}) · Boss ${esc(s.bossName)} ${s.bossStar}★</summary>
          <div class="form-grid rules-grid">
            ${input(`meta.campaign.stages.${i}.id`, 'ID ải', s.id, 'text')}
            <label>Chỉ số node (cố định)<input type="number" value="${s.index}" readonly disabled></label>
            ${input(`meta.campaign.stages.${i}.chapter`, 'Chương', s.chapter, 'text')}
            ${input(`meta.campaign.stages.${i}.name`, 'Tên ải', s.name, 'text')}
            ${selectField(`meta.campaign.stages.${i}.bossHero`, 'Tướng Boss', s.bossHero, heroOptions)}
            ${input(`meta.campaign.stages.${i}.bossName`, 'Tên Boss', s.bossName, 'text')}
            ${input(`meta.campaign.stages.${i}.bossStar`, 'Sao Boss (1–3)', s.bossStar, 'number', 'min="1" max="3"')}
            ${selectField(`meta.campaign.stages.${i}.difficulty`, 'Độ khó', s.difficulty, DIFFICULTIES)}
            ${input(`meta.campaign.stages.${i}.bossHpMult`, 'Hệ số HP Boss', s.bossHpMult)}
            ${input(`meta.campaign.stages.${i}.bossAtkMult`, 'Hệ số ATK Boss', s.bossAtkMult)}
            ${input(`meta.campaign.stages.${i}.towerHpMult`, 'Hệ số HP Trụ địch', s.towerHpMult)}
            ${rewardsGrid(`meta.campaign.stages.${i}.rewards`, s.rewards)}
          </div>
          ${check(`meta.campaign.stages.${i}.isMajorBoss`, 'Boss lớn cuối chương (isMajorBoss)', s.isMajorBoss)}
          ${deckCardsEditor(`meta.campaign.stages.${i}.enemyDeck`, 'Đội hình 14 thẻ của địch', s.enemyDeck, c, true)}
          <div class="section-title"><h4>Các phase Boss (${s.phases.length})</h4><button type="button" data-stage-phase-add="${i}" ${s.phases.length >= 10 ? 'disabled' : ''}>+ Thêm phase</button></div>
          ${s.phases
            .map(
              (phase, pi) => `<div class="effect-editor"><div class="section-title"><strong>Phase ${pi + 1}</strong><button type="button" data-stage-phase-remove="${i}" data-index="${pi}">Xoá phase</button></div>${phaseFields(`meta.campaign.stages.${i}.phases.${pi}`, phase)}</div>`,
            )
            .join('')}
        </details>`,
      )
      .join('')}
  </article>
  <article class="panel" id="meta-nightmare"><h3>Chế độ Ác mộng & Thử thách hằng ngày</h3>
    <div class="columns">
      <div class="effect-editor">
        <h4>Chế độ Ác mộng (Nightmare)</h4>
        <div class="form-grid">
          ${input('meta.campaign.nightmare.bossHpMult', 'Hệ số HP Boss', m.campaign.nightmare.bossHpMult)}
          ${input('meta.campaign.nightmare.bossAtkMult', 'Hệ số ATK Boss', m.campaign.nightmare.bossAtkMult)}
          ${input('meta.campaign.nightmare.towerHpMult', 'Hệ số HP Trụ', m.campaign.nightmare.towerHpMult)}
          ${selectField('meta.campaign.nightmare.difficulty', 'Độ khó', m.campaign.nightmare.difficulty, DIFFICULTIES)}
          ${input('meta.campaign.nightmare.bossStar', 'Sao Boss (1–3)', m.campaign.nightmare.bossStar, 'number', 'min="1" max="3"')}
        </div>
        <h4>Phase bổ sung (Extra Phase)</h4>
        ${phaseFields('meta.campaign.nightmare.extraPhase', m.campaign.nightmare.extraPhase)}
        <h4>Hệ số nhân phần thưởng Ác mộng</h4>
        <div class="form-grid rules-grid">${rewardsGrid('meta.campaign.nightmare.rewardMult', m.campaign.nightmare.rewardMult, { gold: 'Hệ số Vàng (×)', gems: 'Hệ số Đá quý (×)', xp: 'Hệ số XP (×)' })}</div>
      </div>
      <div class="effect-editor">
        <h4>Thử thách hằng ngày (Daily)</h4>
        <div class="form-grid rules-grid">${rewardsGrid('meta.campaign.daily.rewards', m.campaign.daily.rewards)}</div>
        <h4>6 Biến thể cố định (Modifiers)</h4>
        <p class="muted">ID biến thể được gắn cứng với engine và client; chỉ chỉnh nhãn, mô tả và giá trị.</p>
        ${m.campaign.daily.modifiers
          .map(
            (mod, i) => `<div class="config-card"><div class="section-title"><code class="mod-id-badge">${esc(mod.id)}</code><span class="muted">Cố định ID</span></div><div class="form-grid rules-grid">${input(`meta.campaign.daily.modifiers.${i}.label`, 'Nhãn', mod.label, 'text')}${input(`meta.campaign.daily.modifiers.${i}.desc`, 'Mô tả', mod.desc, 'text')}${input(`meta.campaign.daily.modifiers.${i}.value`, 'Giá trị / hệ số', mod.value)}</div></div>`,
          )
          .join('')}
      </div>
    </div>
  </article>
  <article class="panel" id="meta-boss"><div class="section-title"><h3>Thông số cơ chế Boss</h3>${resetButton('meta:boss', '↺ Mặc định Boss')}</div>
    <div class="form-grid rules-grid">
      ${input('meta.campaign.boss.spawnX', 'Tọa độ xuất trận Boss (spawnX)', m.campaign.boss.spawnX)}
      ${input('meta.campaign.boss.enrageAttackMult', 'Hệ số ATK khi Enrage', m.campaign.boss.enrageAttackMult)}
      ${input('meta.campaign.boss.enrageSpeedMult', 'Hệ số tốc độ khi Enrage', m.campaign.boss.enrageSpeedMult)}
      ${input('meta.campaign.boss.summonCount', 'Số quân triệu hồi (Summon)', m.campaign.boss.summonCount)}
      ${input('meta.campaign.boss.shockwaveRadius', 'Bán kính Shockwave (m)', m.campaign.boss.shockwaveRadius)}
      ${input('meta.campaign.boss.shockwaveHpRatio', 'Sát thương Shockwave (% HP)', m.campaign.boss.shockwaveHpRatio)}
      ${input('meta.campaign.boss.defeatCoreDamageRatio', 'Sát thương Lõi khi Boss ngã', m.campaign.boss.defeatCoreDamageRatio)}
      ${input('meta.campaign.boss.twinHpRatio', 'Tỷ lệ HP bản sao Twin Boss', m.campaign.boss.twinHpRatio)}
      ${input('meta.campaign.boss.visualScale', 'Tỷ lệ hiển thị Boss (scale)', m.campaign.boss.visualScale)}
    </div>
  </article>`;
}
