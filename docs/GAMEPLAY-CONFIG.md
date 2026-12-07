# Cấu hình gameplay từ database — 14/10/2026

Phạm vi được người dùng chọn: giữ gameplay đã chốt, đưa các thông số và cơ chế hiện có vào Content Studio. Mặc định vẫn là deck 14 thẻ duy nhất, tay 6, mở đầu ít nhất 4 tướng/1 phép, đổi tối đa 2 thẻ, mana 4/10, hồi 1,05/s và Băng đóng băng 2 giây.

## Nguồn dữ liệu và phát hành

Backend Node lưu từng [module rule](RULE-MODULES.md) trong SQLite `rule_modules` (draft/published) và `rule_module_revisions`. `config`/`revisions` giữ content snapshot tương thích; runtime ghép các module thành `ContentConfig`. Trận luyện tập lưu content snapshot trong `matches`; phòng PvP khóa content trong Battle của phòng. Không có file JSON ngoài database ghi đè cân bằng sau khi nạp API. ASP.NET/PostgreSQL vẫn phục vụ metadata asset/snapshot theo giai đoạn migration hiện tại.

Mở `/admin` → **Gameplay** → chỉnh trường → **Lưu bản nháp** → **Phát hành**. Lưu chưa làm thay đổi published. Publish validate cấu hình/asset, kiểm tra version và tạo revision/audit. Nạp lại game để nhận revision mới; trận đang chạy và replay dùng bản sao cũ. **Phiên bản → Đưa về bản nháp** rồi phát hành để rollback. Không cần restart backend khi chỉnh cấu hình.

Lần khởi động bản nâng cấp, database cũ được bổ sung profile vào draft/published trong transaction, tạo revision và audit `gameplay.migrate`. Nội dung revision/matches cũ được giữ nguyên. Preset TypeScript chỉ khởi tạo database, chạy demo offline và phát lại content cũ thiếu profile. Sao lưu SQLite nhất quán qua backup API trước khi cập nhật môi trường đang chạy.

## Các nhóm có thể chỉnh

| Nhóm trong content | Phạm vi |
|---|---|
| `gameplay.deck` | Số thẻ, tay bài, thành phần mở đầu, giới hạn bản sao, đổi bài, xáo/recycle, deck mặc định và AI |
| `gameplay.startingMana`, `rules` | Mana đầu/tối đa/hồi, cooldown tướng, máu và đòn trụ, lõi, quá tải, giới hạn quân |
| `gameplay.spells` | Bật/tắt từng phép, tên/mô tả/màu, mana, cooldown, bán kính/cảnh báo/thời lượng, phe tác động và chuỗi hiệu ứng |
| `gameplay.synergies` | Ngưỡng tướng khác nhau, toàn đội/thành viên và các buff |
| `gameplay.resonance` | Bật/tắt, trần/tốc độ tích năng lượng, thưởng hạ gục/sát thương, sát thương/hồi máu/choáng |
| `gameplay.board`, `gameplay.combat` | Biên/vùng thả, gọi quân nhanh/AI, vị trí trụ/lõi, tầm lane/tìm mục tiêu và chờ đánh/kỹ năng |
| `gameplay.ai` | Nhịp theo độ khó, độ dao động, trọng số lane/thẻ, chọn đội hình/hồi máu/nhóm địch |
| `gameplay.match` | Chốt bài PvP, reconnect, giới hạn thời gian và phân định khi bằng điểm |
| `gameplay.collection`, `economy`, `items` | Vàng mới, cấp/mảnh nâng cấp, số thẻ rương, giá/phần thưởng/cửa hàng |
| `heroes`, `abilities` | Chỉ số, điều kiện/truy vấn/chuỗi kỹ năng, truy vấn hậu tuyến và khoảng áp sát |
| `models`, `map`, `vfx`, `audio` | Model/clip, vật liệu/props, atlas/màu và âm thanh theo các editor hiện có |

Phép hỗ trợ damage/heal/shield/push/slow/stun/freeze/weaken/haste. Vùng có `duration > 0` áp dụng damage/heal/shield/push theo giây; hiệu ứng trạng thái áp thời hạn từ lần tác động. `refresh` cập nhật thời hạn; `ignore-active` bỏ qua hiệu ứng đang còn hiệu lực. Băng freeze bảo vệ thời hạn đóng băng trước các lần choáng ngắn hơn; slow giữ mức mạnh nhất còn hiệu lực. Shield có `cap` tùy chọn.

Synergy hỗ trợ shield/health/attack/attackSpeed/skillCooldown/mana/regeneration/slowOnHit. Buff hệ số nhân kết hợp bằng phép nhân, buff cộng bằng phép cộng; ngưỡng đếm ID tướng khác nhau, không đếm bản sao. `members` chỉ tác động tướng đúng tộc/hệ; `team` tác động toàn đội. Mana là tài nguyên chung: buff `members` không có đối tượng quân nên không tăng mana đội.

Deck có thể cấu hình 2–54 thẻ, tay 2–10 và tối đa 1–3 bản sao. Validator bắt buộc đủ tướng/phép cho tay mở đầu, số đổi không vượt tay/chồng chưa rút, deck mặc định/AI hợp lệ và không chứa phép bị tắt. Nếu deck đã lưu trên thiết bị không còn hợp lệ, game dùng deck mặc định đã được validate. Tắt recycle tạo chồng hữu hạn; không tự tạo thẻ thay thế khi hết chồng.

## Ranh giới kỹ thuật

- Giữ ba lane, tick xác định 20 Hz, catalog 10 tướng/8 phép và giới hạn renderer 100 quân. Board phải đối xứng, nằm trong mặt sân hiện có; mana tối đa 30. Giá trị không hợp lệ, NaN, khóa lạ và deck không thể chia bị từ chối trước khi lưu/phát hành.
- Cấp sưu tập không tăng chỉ số cycle/PvP. `rules.startingMana` và `gameplay.combat.levelGrowth` là dữ liệu tương thích legacy; editor live dùng `gameplay.startingMana` và không hiển thị levelGrowth.
- Engine diễn giải các loại hiệu ứng/truy vấn đã hỗ trợ. Một loại cơ chế hoàn toàn mới vẫn cần code và test; không thực thi JavaScript từ database.
- PvP phòng riêng còn nằm trong bộ nhớ một process; restart mất phòng. Guest/deck lựa chọn và thiết lập máy giữ mô hình lưu hiện tại; đợt này chuyển cấu hình gameplay, không bổ sung tài khoản đa thiết bị.

## Kiểm thử

`tests/gameplay-config.test.ts` kiểm tra deck/UID/bản sao, chồng hữu hạn, phép cấu hình, synergy/áp sát, AI, giới hạn trận, economy, validation, migration giữ content cũ, API admin và dữ liệu HUD/VFX. Bộ regression tiếp tục kiểm replay/golden fixture gốc; không tạo lại baseline.

QA Chrome trên server riêng 8788 và database riêng: đổi tay 6 → 4, mở đầu 3 tướng/1 phép, đổi tối đa 1, mana 4 → 7; lưu/reload thấy giá trị giữ nguyên, phát hành và vào luyện tập thấy tay 4/mana 7/chồng rút 10. Khôi phục revision mặc định rồi publish; trận đã mở vẫn giữ profile cũ. Đã sửa lưu form theo input/đọc lại khi lưu và menu sidebar cuộn được ở màn hình thấp. Các giá trị QA không ghi vào database chính.

Kiểm tra cuối: `npm run check` vượt qua 148/148 test, kiểm tra ranh giới kiến trúc, TypeScript server/client và production build. QA form kỹ năng xác nhận giá trị số 87 và JSON 88 lưu được qua reload, kể cả tướng chưa gán model; sau đó khôi phục draft QA. Bản mặc định mới hiển thị tay 6/mana 4/chồng rút 8, được đổi 2 thẻ.

Database chính đã được sao lưu bằng SQLite backup API trước migration; published lên revision 12. Đối chiếu toàn bộ dòng cũ của players/cards/ledger/matches/assets/revisions với backup: giữ nguyên, chỉ bổ sung revision mới. Content Studio chính hiển thị đủ 10 tướng/51 asset và profile 14/6/4. Ảnh kiểm chứng local: `.data/gameplay-config-admin.png`. Không commit database, ảnh QA, upload hoặc build output.

---

## Bổ sung `arena-v2` Pacing & Spell Balance (v14 — 04/12/2026)

Để giữ nhịp chiến thuật chậm ở đầu trận và bùng nổ ở phút cuối kiểu *Castle Crush* mà vẫn bảo toàn `cycle-v1` / `legacyGameplay` nguyên vẹn, module `arena` (nâng lên `schemaVersion = 2` kèm migration tự động `1 -> 2` trong `src/data/rule-modules.ts`) hỗ trợ thêm 3 khóa tùy chọn dưới `gameplay.arena`:

- **`gameplay.arena.pacing`:** `{ "phases": [{ fromSec, manaPerSecond, cardCooldown, id, label }] }` — mặc định 3 giai đoạn:
  - `0s`: `opening` (*KHAI CUỘC*) — hồi mana `0.7/s`, hồi thẻ tướng `2.6s`
  - `60s`: `clash` (*GIAO TRANH*) — hồi mana `1.05/s`, hồi thẻ tướng `2.0s`
  - `120s`: `double` (*MANA X2*) — hồi mana `2.1/s`, hồi thẻ tướng `1.4s`
- **`gameplay.arena.spellStructureMultiplier`:** mặc định `0.35` — trong trận `arena-v2`, hiệu ứng `damage` của phép đồng thời gây `amount * scale * spellStructureMultiplier` sát thương lên trụ cùng làn và lõi chính đối phương trong bán kính phép (dùng chung đường gây sát thương công trình với lính; các hiệu ứng khống chế không tác động công trình).
- **`gameplay.arena.spells`:** bảng ghi đè từng phần lên `gameplay.spells` khi khởi tạo trận `arena-v2` (hiệu ứng phép hỗ trợ bổ sung tùy chọn `percentMaxHp` cho `heal`/`shield` và `capPercentMaxHp` cho trần `shield`). Trận `cycle-v1` và `tactical-v1` bỏ qua các khóa này để bảo toàn 100% hash baseline cũ.

---

## Cấu hình đầy đủ từ Web Admin & Đồng bộ Godot (`v16`–`v19` — 07/12/2026)

Toàn bộ thông số cân bằng trận đấu, Đồ hoạ 3D, Ánh sáng/Shader môi trường, Camera, Cảm giác chiến đấu, Âm thanh và tiến trình Meta/Chiến dịch đều chỉnh được trực tiếp và trực quan từ `/admin` bằng thanh trượt (`rangeInput`), bộ chọn màu, và Preset 1 chạm (không cần sửa mã hay gõ JSON thủ công):

### 1. Bộ công cụ Power-User & Đồ hoạ / Âm thanh / Tướng trên `/admin`
- **Thanh công cụ nhanh (`src/admin/studio-tools.ts`, `src/admin/deck-editor.ts`, `src/admin/html.ts`):**
  - **Tìm kiếm thời gian thực (`#studio-search`):** Lọc nhanh mọi ô nhập, tướng, phép, nhiệm vụ, ải và tự mở thẻ `<details>` khớp từ khóa.
  - **So sánh Bản nháp vs Bản Live (`#toggle-diff` / `#diff-drawer`):** Hiển thị chính xác danh sách các đường dẫn thay đổi (`path: cũ → mới`) trước khi bấm `Phát hành ↗`, kèm nút `↺ Hủy nháp` và nút **`↺ Khôi phục mặc định`** riêng cho từng mục (`heroes:<id>`, `map`, `vfx`, `audio`, `communication`, `gameplay`, `meta`, `economy`).
  - **Xuất / Nhập JSON 1 chạm (`#export-godot`, `#import-json-btn`):** Tải xuống tệp `content.json` chuẩn Godot (dùng chung `buildGodotContentPayload()` với `tools/export-godot-data.ts`, bao gồm cả `presentation` v2 và `audio`) hoặc nhập lại tệp JSON đã kiểm tra hợp lệ.
  - **Trình chỉnh Đồ hoạ 3D, Camera & Juice (`src/admin/graphics-editor.ts` trong tab `Màn chơi` & `Hiệu ứng`):**
    - **4 Preset Bầu không khí 3D 1 chạm (`ENVIRONMENT_PRESETS`):** `volcanic_citadel` (*Thành Cổ Dung Nham*), `elyndra_sunlit` (*Thánh Địa Bình Minh*), `void_nebula` (*Đêm Hư Không*), `frost_aurora` (*Cực Quang Băng Giá*), điều khiển đồng bộ ánh sáng Mặt trời/Rim Light, Sương mù, AgX Bloom, shader Vực Aether (`abyss_lava.gdshader`), thanh phân làn Rune (`lane_conduit.gdshader`), đuốc lửa động (`torch_flame.gdshader`), tinh thể Aether và Thánh điện 3D Sảnh/Kết quả (`presentation.environment`, `schemaVersion = 2`).
    - **3 Preset Camera & Cảm giác Chiến đấu 1 chạm (`JUICE_PRESETS`):** `cinematic`, `balanced`, `esports_light`, điều khiển đầy đủ `presentation.camera` (`baseDistance`, `pitchDeg`, `fovDeg`, `zoomMin`, `zoomMax`, `panLimitX`, `autoFocusWeight`, `shakeScale`, `punchFovKickDeg`, `victoryZoom`, `victoryPitchDeg`) và `presentation.juice` (`hitStopScale`, `critThreshold`, `critColor`, `floatingTextScale`, `contactShadowEnabled`, `contactShadowAlpha`, `starScales`, ngưỡng khói/nứt Trụ & báo nguy Lõi, `spellEdgeTintAlpha`).
  - **Trình chỉnh Tướng, Kỹ năng & Âm thanh trực quan (`views.ts`, `ability-editor.ts`, `audio-editor.ts`):**
    - Lọc nhanh 20 tướng theo tên/Tộc, chỉnh danh hiệu `title` và màu sắc `color`/`accent` bằng bảng chọn màu (`data-int-color`).
    - Chuỗi kỹ năng tự ẩn/hiện trường theo `effect.kind`, hỗ trợ sắp xếp `↑` / `↓` và `⧉ Nhân bản` hiệu ứng không cần sửa JSON.
    - Bàn trộn `AudioProfile` điều khiển trực tiếp `AudioBus` trên Godot (`master`, `effects`, `ui`, `bgmVolume`, `voiceVolume`, `maxVoices`, `x2TempoMult`, `duckDipDb`, `duckHoldSec`, `announcerCooldownMs`, `ttsPitch`, `ttsRate`).
  - **Trình dựng bộ bài dùng chung (`deckCardsEditor`):** Kèm huy hiệu kiểm tra trực tiếp số bản sao, tỷ lệ Tướng/Phép và trung bình Mana cho cả `gameplay.deck` và `meta`.
- **Pacing (`gameplay.arena.pacing.phases`):** Thêm/xoá/chỉnh trực tiếp từng giai đoạn thời gian (`fromSec`, `manaPerSecond`, `cardCooldown`, `id`, `label`).
- **Hệ số sát thương công trình (`gameplay.arena.spellStructureMultiplier`)** và **bảng ghi đè phép (`gameplay.arena.spells`)**: Chỉnh riêng từng phép cho `arena-v2` (kế thừa từ `gameplay.spells` khi để trống, hỗ trợ `enabled` kế thừa/bật/tắt, `#hex` màu, bán kính/cảnh báo/thời lượng, và `effects` với `percentMaxHp`, `capPercentMaxHp`).
- **`gameplay.arena.draft.bans`:** Client Godot (`draft.gd`) đọc đồng bộ trực tiếp `bans` (tự sinh số ô cấm động theo cấu hình).
- **`gameplay.combat.levelGrowth`:** Cho phép chỉnh trực tiếp trong mục số liệu chiến đấu.

### 2. Module quy tắc `meta` (`RULE_MODULES`, `schemaVersion = 3`) & mục `"Meta & Chiến dịch"` (`/admin`)
Module `meta` lưu cùng `rule_modules` (tổng cộng **19 module**) và tự động migrate không mất dữ liệu từ `draft`/`published` cũ (`v1 -> v2 -> v3`) khi khởi động server (`gameplay.migrate` trong audit log). Danh sách khóa dưới `content.meta`:
- **`starterProfile`:** Tiền tệ & điểm xếp hạng khởi đầu cho hồ sơ mới (`gold`, `gems`, `xp`, `rankPoints`).
- **`castleLevel`:** Công thức cấp Thành chính (`baseLevel`, `xpPerLevel`, `maxLevel`).
- **`rankTiers`:** Bảng bậc xếp hạng hợp nhất (2..16 bậc `{ id, name, minPoints, color }`, mặc định 8 bậc từ `Đồng` tới `Thách Đấu`) dùng chung cho Sảnh, Bảng Xếp Hạng và màn Kết quả.
- **`matchRewards`:** Phần thưởng `win` / `loss` (`gold`, `gems`, `xp`, `rankPoints`).
- **`chests`:** `initialUnlockSeconds` (3 ô ban đầu), `resetUnlockSeconds` (3 ô đặt lại), `readyOpenGems`, `speedup` (`secondsPerGem`, `minGems`, `maxGems`), `openReward` (`gold`, `gems`, `xp`), `victoryCrowns` (số vương miện mở Rương Thắng, mặc định `8`), `cardBonusCopies` (số mảnh thưởng 3 ô thẻ khi mở rương lưu vào `cardCopies`, mặc định `[2, 3, 1]`).
- **`vault` (Kho Tinh Hoa):** `enabled`, `title`, `maxTier`, `baseCapacityGold`, `goldCapacityPerTier`, `baseCapacityXp`, `xpCapacityPerTier`, `baseGemCost`, `gemCostPerTier`, `bonusCardCopies`, `minCrackRatio`, `bankPerWin` & `bankPerLoss` (`gold`, `xp`, `fillPoints`).
- **`clan` (Bang Hội):** `defaultName`, `tag`, `description`, `memberCount`, `maxMembers`, `minRankPoints`, `requestCooldownSec`, `requestCardCopies`, `requestXpBonus`, `donateGoldReward`, `donateXpReward`, và `seedMessages`.
- **`forge`:** `maxLevel`, `levelStatGrowth`, `costPerMana`, `costPerLevel`, `xpPerMana`, `dailyDeals` (`heroId`, `goldCost`, `xpGain`; Cửa hàng tự fallback sang `content.items` khi `dailyDeals` để trống).
- **`events`:** Cấu hình Sự kiện & mốc thưởng tuần nhận được thật (`seasonId` đổi mùa tự reset tiến độ, `title`, `subtitle`, `resetLabel`, `modeBadge`, `modeTitle`, và `milestones` 1..12 mốc `{ id, iconKey, label, highlight, requiredWins, reward: { gold, gems, xp, cardCopies } }`).
- **`news`:** Bản tin cập nhật hiển thị trong hộp thoại Thư/Tin tức (`title`, `body`).
- **`deckPresets`:** Bộ bài gợi ý khởi tạo (`id`, `name`, `tag`, `color`, `cards` đúng 14 lá hợp lệ).
- **`quests`:** Danh sách nhiệm vụ (`id`, `category`: `daily` | `achieve` | `achievement`, `title`, `desc`, `iconGroup`, `iconKey`, `stat`, `target`, `gold`, `gems`, `xp`).
- **`campaign`:**
  - `stages`: **Cố định đúng 10 ải** gắn với bản đồ 10 node cố định trong client Godot (`id`, `index` `0..9`, `chapter`, `name`, `bossHero`, `bossName`, `bossStar`, `isMajorBoss`, `bossHpMult`, `bossAtkMult`, `towerHpMult`, `difficulty`, `enemyDeck` 14 lá hợp lệ, `phases`: `atHpRatio`/`kind`/`label`, `rewards`: `gold`/`gems`/`xp`). Validator reject bằng HTTP 400 nếu khác 10 ải.
  - `starThresholds` (`[0.5, 0.9]`), `repeatRewardRatio` (`0.3`).
  - `nightmare`: `bossHpMult`, `bossAtkMult`, `towerHpMult`, `difficulty`, `bossStar`, `extraPhase`, `rewardMult` (`gold`, `gems`, `xp`).
  - `daily`: `rewards` (`gold`, `gems`, `xp`) và 6 `modifiers` có ID cố định (`iron_towers`, `berserk_boss`, `swift_foes`, `mana_surge`, `fragile_core`, `twin_boss` — chỉnh được `label`, `desc`, `value`).
  - `boss`: `spawnX`, `enrageAttackMult`, `enrageSpeedMult`, `summonCount`, `shockwaveRadius`, `shockwaveHpRatio`, `defeatCoreDamageRatio`, `twinHpRatio`, `visualScale`.

### 3. Đồng bộ trực tiếp, Nút `"🔄 ĐỒNG BỘ"` & Cache ngoại tuyến trên Godot (`GameData`)
- `tools/export-godot-data.ts` và `GameData.ALLOWED_REMOTE_KEYS` đồng bộ trọn bộ `rules`, `heroes`, `abilities`, `gameplay`, `economy`, `items`, `meta`, `communication` (biểu cảm & thoại nhanh trong trận), `presentation`, `vfx`, và `map`.
- Khi khởi động tại màn hình Boot (`boot.gd`), client hiển thị `"Đồng bộ cấu hình…"` và gọi `GameData.sync_remote(base_url, 2.5)` (`GET /api/content`, header `x-kora-request: 1`, tự động bỏ qua khi chạy headless hoặc chế độ `--qa`).
- Trong hộp thoại **Cài đặt (`settings_popup.gd`)**, người chơi / quản trị viên có thể xem nguồn cấu hình đang hoạt động (`Mặc định` / `Cache · vN` / `Máy chủ · vN`) và bấm **`"🔄 ĐỒNG BỘ"`** để kéo ngay bản vừa xuất bản từ `/admin` mà không cần khởi động lại ứng dụng.
- Dữ liệu từ xa được trộn có kiểm duyệt qua `GameData.merge_remote_content()` (từ chối dữ liệu lỗi/rỗng mà không làm hỏng cấu hình gốc). Khi hợp lệ, `GameData` áp dụng ngay qua `_apply_content()`, phát tín hiệu `content_reloaded(revision)`, và lưu xuống `user://content_cache.json`. Khi ngoại tuyến, client fallback tuần tự sang `user://content_cache.json` hoặc bản đóng gói mặc định `res://data/content.json`.


