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

## Cấu hình đầy đủ từ Web Admin & Đồng bộ Godot (`v16`–`v20` — 07/12/2026)

Toàn bộ thông số cân bằng trận đấu, danh tính & chỉ số 20 Tướng, Đồ hoạ 3D (13 shader), Ánh sáng/Shader môi trường, Camera, Cảm giác chiến đấu, Bản đồ Chiến dịch 2 chương, Âm thanh và tiến trình Meta đều chỉnh được trực tiếp và trực quan từ `/admin` bằng thanh trượt (`rangeInput`), bộ chọn màu, bảng cân bằng nhanh 20 tướng, mẫu hiệu ứng kỹ năng 1 chạm, khung xem trước trực tiếp (Live Preview) và Preset 1 chạm (không cần sửa mã hay gõ JSON thủ công):

### 1. Bộ công cụ Power-User & Đồ hoạ / Âm thanh / Tướng trên `/admin`
- **Thanh công cụ nhanh (`src/admin/studio-tools.ts`, `src/admin/deck-editor.ts`, `src/admin/html.ts`):**
  - **Tìm kiếm thời gian thực (`#studio-search`):** Lọc nhanh mọi ô nhập, tướng, phép, nhiệm vụ, ải và tự mở thẻ `<details>` khớp từ khóa.
  - **So sánh Bản nháp vs Bản Live (`#toggle-diff` / `#diff-drawer`):** Hiển thị chính xác danh sách các đường dẫn thay đổi (`path: cũ → mới`) trước khi bấm `Phát hành ↗`, kèm nút `↺ Hủy nháp` và nút **`↺ Khôi phục mặc định`** chi tiết tới từng thẻ nhỏ (`heroes:<id>`, `map`, `vfx`, `audio`, `communication`, `gameplay`, `economy`, và từng phân mục `meta:starter` / `meta:ranks` / `meta:chests` / `meta:vault` / `meta:clan` / `meta:forge` / `meta:events` / `meta:news` / `meta:decks` / `meta:quests` / `meta:campaign`).
  - **Xuất / Nhập JSON 1 chạm (`#export-godot`, `#import-json-btn`):** Tải xuống tệp `content.json` chuẩn Godot (dùng chung `buildGodotContentPayload()` với `tools/export-godot-data.ts`, bao gồm cả `presentation` v3, `meta` v4 và `audio`) hoặc nhập lại tệp JSON đã kiểm tra hợp lệ.
  - **Trình chỉnh Đồ hoạ 3D, Camera, Juice & Bản đồ Chiến dịch (`src/admin/graphics-editor.ts`, `presentation` `schemaVersion = 3`):**
    - **Khung Xem Trước Bầu Không Khí 3D & 4 Ô VFX Trực Tiếp:** Phản chiếu tức thời bầu trời, sương mù, vách đá bazan lục giác, tinh thể Aether, lõi trụ Aether, sương mù ranh giới chương và màu chí mạng/cảnh báo/viền phép ngay khi kéo thanh trượt hoặc đổi màu.
    - **4 Preset Bầu không khí 3D 1 chạm (`ENVIRONMENT_PRESETS`):** `volcanic_citadel` (*Thành Cổ Dung Nham*), `elyndra_sunlit` (*Thánh Địa Bình Minh*), `void_nebula` (*Đêm Hư Không*), `frost_aurora` (*Cực Quang Băng Giá*), điều khiển đồng bộ ánh sáng Mặt trời/Rim Light, Sương mù, AgX Bloom, vách đá bazan lục giác (`basalt_cliff.gdshader`), tinh thể khúc xạ Fresnel (`crystal_shard.gdshader`), lõi tinh thể Trụ/Thành (`crystal_core.gdshader`), Vực Aether (`abyss_lava.gdshader`), thanh phân làn Rune (`lane_conduit.gdshader`), đuốc lửa động (`torch_flame.gdshader`), lan can & huy hiệu sàn thánh tích, đài vinh danh Khiên Heater + Song Kiếm ở Sảnh và bệ MVP màn Kết quả (`cliffBasaltColor`, `cliffRimStrength`, `bridgeTrimColor`, `towerCrystalColor`, `coreAllyColor`, `coreEnemyColor`, `medallionGlow`, `resultSpotlightEnergy`).
    - **3 Preset Camera & Cảm giác Chiến đấu 1 chạm (`JUICE_PRESETS`):** `cinematic`, `balanced`, `esports_light`, điều khiển đầy đủ `presentation.camera` và `presentation.juice` (bổ sung `holoCardIntensity`, `holoCardSpeed` cho hiệu ứng quét nhũ Holographic `shine_sweep.gdshader` trên thẻ Epic/Legendary & `2★/3★`, `portraitRimStrength`, `calloutDurationSec`, `towerHaloSpeed`, `coreHaloSpeed`, `mergeBeamEnergy`, `victoryMoteCount`, `defeatDesaturation`).
    - **Bản đồ Chiến dịch Sống động (`presentation.campaign`):** Tuỳ chỉnh màu nền 2 chương (`chapter1Tint`, `chapter2Tint`), màu sương mù phân giới (`mistColor`), tốc độ hạt Ley-Line (`leyLineSpeed`), độ sáng vòng cổ ngữ Boss (`bossHaloEnergy`) và mật độ đom đóm/vết nứt Hư Không (`ambientParticleDensity`).
  - **Mở khoá 100% Trình chỉnh 20 Tướng, Bảng Cân Bằng Nhanh & Mẫu Kỹ năng (`views.ts`, `ability-editor.ts`):**
    - Giữ cố định 20 `id` chuẩn (`solan`..`lumi`) để bảo toàn 100% parity mô phỏng, đồng thời mở khoá chỉnh sửa toàn bộ `name`, `title`, `origin` (5 Tộc), `role` (5 Hệ), `weapon` (`sword` / `spear` / `staff` / `bow` / `dagger` / `hammer`), `color`/`accent`, và mọi chỉ số chiến đấu.
    - Tích hợp **Thẻ Tướng Castle Crush Xem Trước Trực Tiếp** kèm huy hiệu `DPS` và `HP / Mana` tự tính thời gian thực, cộng thêm **Bảng Cân Bằng Nhanh 20 Tướng** ngay đầu mục Tướng để cân bằng hàng loạt không cần mở từng thẻ.
    - Bổ sung **6 Mẫu Hiệu ứng Kỹ năng 1 chạm** (*Sát thương đơn*, *Nổ diện rộng AoE*, *Lá chắn bản thân*, *Hồi máu đồng minh*, *Làm choáng*, *Làm chậm*) bên cạnh thao tác sắp xếp `↑` / `↓` và `⧉ Nhân bản`.
    - Bàn trộn `AudioProfile` điều khiển trực tiếp `AudioBus` trên Godot (`master`, `effects`, `ui`, `bgmVolume`, `voiceVolume`, `maxVoices`, `x2TempoMult`, `duckDipDb`, `duckHoldSec`, `announcerCooldownMs`, `ttsPitch`, `ttsRate`).
  - **Trình dựng bộ bài dùng chung (`deckCardsEditor`):** Kèm huy hiệu kiểm tra trực tiếp số bản sao, tỷ lệ Tướng/Phép và trung bình Mana cho cả `gameplay.deck` và `meta`.
- **Pacing (`gameplay.arena.pacing.phases`), `spellStructureMultiplier`, `arena.spells`, `draft.bans` & `draft.aiThinkSeconds`:** Chỉnh trực tiếp từng pha hồi mana/thẻ (HUD trận đấu tự suy ra mốc đếm ngược X2 từ pha cuối), hệ số sát thương công trình, bảng ghi đè phép `arena-v2`, số lượt cấm `bans` và thời gian suy nghĩ Cấm/Chọn của AI (`gameplay.arena.draft.aiThinkSeconds`, `0.05..5s`, mặc định `0.38s`).
- **`gameplay.combat.levelGrowth`:** Cho phép chỉnh trực tiếp trong mục số liệu chiến đấu.

### 2. Module quy tắc `meta` (`RULE_MODULES`, `schemaVersion = 4`) & mục `"Meta & Chiến dịch"` (`/admin`)
Module `meta` lưu cùng `rule_modules` (tổng cộng **19 module**) và tự động migrate không mất dữ liệu từ `draft`/`published` cũ (`v1 -> v2 -> v3 -> v4`) khi khởi động server (`gameplay.migrate` trong audit log). Giao diện `/admin` bổ sung **Thanh Lộ Trình Bậc Rank trực quan** và **Thanh Mốc Sự Kiện Tuần**. Danh sách khóa dưới `content.meta`:
- **`starterProfile`, `aiOpponentName`, `leaderboardBots` & `tutorial`:** Tiền tệ & điểm xếp hạng khởi đầu (`gold`, `gems`, `xp`, `rankPoints`), tên đối thủ AI mặc định (`aiOpponentName`), danh sách `2..12` bot Bảng Xếp Hạng (`{ name, tag, points, wins }`) và cấu hình Hướng dẫn tân thủ (`enabled`, `steps` 1..6 bước, `reward`: `{ gold, gems, xp }`).
- **`castleLevel`:** Công thức cấp Thành chính (`baseLevel`, `xpPerLevel`, `maxLevel`) hiển thị đồng bộ trên cả Sảnh và HUD trong trận (`Session.get_castle_level()`).
- **`rankTiers`:** Bảng bậc xếp hạng hợp nhất (2..16 bậc `{ id, name, minPoints, color }`, mặc định 8 bậc từ `Đồng` tới `Thách Đấu`) dùng chung cho Sảnh, màn VS Intro, Bảng Xếp Hạng và màn Kết quả.
- **`matchRewards`:** Phần thưởng `win` / `loss` (`gold`, `gems`, `xp`, `rankPoints`).
- **`chests`:** `initialUnlockSeconds`, `resetUnlockSeconds`, `readyOpenGems`, `speedup` (`secondsPerGem`, `minGems`, `maxGems`), `openReward` (`gold`, `gems`, `xp`), **`tierRewards`** riêng cho 3 bậc rương `silver` / `gold` / `magic` (`{ gold, gems, xp, cardBonusCopies }`), `victoryCrowns` và `cardBonusCopies` mặc định.
- **`vault` (Kho Tinh Hoa):** `enabled`, `title`, `maxTier`, `baseCapacityGold`, `goldCapacityPerTier`, `baseCapacityXp`, `xpCapacityPerTier`, `baseGemCost`, `gemCostPerTier`, `bonusCardCopies`, `minCrackRatio`, `bankPerWin` & `bankPerLoss`.
- **`clan` (Bang Hội):** `defaultName`, `tag`, `description`, `memberCount`, `maxMembers`, `minRankPoints`, `requestCooldownSec`, `requestCardCopies`, `requestXpBonus`, `donateGoldReward`, `donateXpReward`, và `seedMessages`.
- **`forge`:** `maxLevel`, `levelStatGrowth`, `costPerMana`, `costPerLevel`, `xpPerMana`, `dailyDeals` (`heroId`, `goldCost`, `xpGain`, **`copies`** `1..20` mảnh thẻ mỗi lượt mua; huy hiệu số món Cửa hàng ở Sảnh tự động hiển thị theo số lượng `dailyDeals`).
- **`events`:** Cấu hình Sự kiện & mốc thưởng tuần nhận được thật (`seasonId`, `title`, `subtitle`, `resetLabel`, `modeBadge`, `modeTitle`, và `milestones` 1..12 mốc).
- **`news`, `deckPresets`, `quests`, `campaign`:** Bản tin cập nhật, bộ bài gợi ý 14 lá, danh sách nhiệm vụ tự đếm số nhiệm vụ Ngày/Thành tựu động, và bản đồ chiến dịch cố định **10 ải** (huy hiệu đầu lâu Ác Mộng hiển thị trên mọi ải đã vượt qua kể cả Đại Boss Ải 5 & 10).

### 3. Đồng bộ trực tiếp, Nút `"🔄 ĐỒNG BỘ"` & Cache ngoại tuyến trên Godot (`GameData`)
- `tools/export-godot-data.ts` và `GameData.ALLOWED_REMOTE_KEYS` đồng bộ trọn bộ `rules`, `heroes`, `abilities`, `gameplay`, `economy`, `items`, `meta`, `communication` (biểu cảm & thoại nhanh trong trận), `presentation`, `vfx`, và `map`.
- Khi khởi động tại màn hình Boot (`boot.gd`), client hiển thị `"Đồng bộ cấu hình…"` và gọi `GameData.sync_remote(base_url, 2.5)` (`GET /api/content`, header `x-kora-request: 1`, tự động bỏ qua khi chạy headless hoặc chế độ `--qa`).
- Trong hộp thoại **Cài đặt (`settings_popup.gd`)**, người chơi / quản trị viên có thể xem nguồn cấu hình đang hoạt động (`Mặc định` / `Cache · vN` / `Máy chủ · vN`) và bấm **`"🔄 ĐỒNG BỘ"`** để kéo ngay bản vừa xuất bản từ `/admin` mà không cần khởi động lại ứng dụng.
- Dữ liệu từ xa được trộn có kiểm duyệt qua `GameData.merge_remote_content()` (từ chối dữ liệu lỗi/rỗng mà không làm hỏng cấu hình gốc). Khi hợp lệ, `GameData` áp dụng ngay qua `_apply_content()`, phát tín hiệu `content_reloaded(revision)`, và lưu xuống `user://content_cache.json`. Khi ngoại tuyến, client fallback tuần tự sang `user://content_cache.json` hoặc bản đóng gói mặc định `res://data/content.json`.


