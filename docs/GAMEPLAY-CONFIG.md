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

## Cấu hình đầy đủ từ Web Admin & Đồng bộ Godot (`v16`–`v26` — 12/12/2026)

Toàn bộ thông số cân bằng trận đấu, danh tính & chỉ số 20 Tướng, `models` 3D (`height`/`yaw`/`clips`), Đồ hoạ 3D (**27 shader** gồm sương vực sâu `abyss_mist.gdshader` và tan biến tro tàn 3D `unit_dissolve.gdshader`), Khí hậu 4 pha chiến trận (`opening → clash → double → overtime`), Sụp đổ công trình đa tầng kèm hố dung nham bốc khói, Xung Cộng Hưởng Lõi 3D xuyên làn, Âm thanh thích ứng 4 mức + DSP an toàn (`Master` Limiter / `SFX` Compressor / `BGM` LowPass Muffle), Hiệu ứng Lật Thẻ Khối 3D Phối Cảnh & Cử Chỉ Vuốt Chạm Mobile (`card_flip.gdshader`, `CardFlipAnimator`), Bàn Chiến Thuật Cổ Ngữ `Draft` (`arcane_war_table.gdshader`), Bục Vinh Danh Bát Giác 3 Tầng & Vương Miện 3D màn `Kết quả`, Bản đồ `Chiến dịch` phân trang vuốt ngang 2 chương, Thanh Tiến Trình Pha Mana & Camera Zoom/Recenter trong `Chiến trường`, Vùng Hủy Kéo Thẻ & Giữ Xem Chi Tiết Thẻ, Giao diện Bộ Bài & Lò Rèn tối giản ưu tiên thao tác vuốt chạm (`deckGridColumns`, `mobileTouchScale`), Cổng Thành Bastion & Lõi Astrolabe 3 Vệ Tinh, Vệt Cháy Dư Chấn Chiến Trường, Rương Báu Hoàng Gia 3D Mở Nắp trên Thánh điện Kính Màu & Vòm Cuốn Gothic, Chân dung 3D theo 5 Nguyên tố, Minh hoạ 5 lớp cho 8 Thẻ Phép, Cột Đá Thành Trì 3D & Thanh Mana Dòng Chảy Aether, Đòn đánh/Đạn 3D theo 5 Vũ khí, Kịch bản VFX 3D 8 Phép thuật kiểu *Castle Crush*, Thanh máu/Huy hiệu hiệu ứng 3D kiểu *TFT / Liên Quân*, Ánh sáng/Shader môi trường, Camera, Cảm giác chiến đấu, 5 Tộc / 5 Hệ, Bộ bài Arena mặc định, Văn bản giao diện/băng rôn, Âm thanh (`audio.adaptiveBgmIntensity`) và tiến trình Meta đều chỉnh được trực tiếp từ `/admin` kèm biểu đồ SVG, công cụ tính toán trực tiếp và nạp nóng 100% trên Godot:

### 1. Bộ công cụ Power-User, Biểu đồ, Máy tính & Đồ hoạ / Tướng trên `/admin`
- **Thanh công cụ nhanh (`src/admin/studio-tools.ts`, `src/admin/deck-editor.ts`, `src/admin/html.ts`):**
  - **Tìm kiếm thời gian thực (`#studio-search`)**, **So sánh Bản nháp vs Bản Live (`#toggle-diff` / `#diff-drawer`)**, nút **`↺ Khôi phục mặc định`** chi tiết tới từng phân hệ (`heroes:<id>`, `map`, `vfx`, `vfx:spells`, `vfx:combatUi`, `audio`, `communication`, `gameplay`, `economy`, `meta:*`), và **Xuất / Nhập JSON 1 chạm (`#export-godot`, `#import-json-btn`)** xuất trọn bộ `presentation` v9, `meta` v5, `models`, `traits`, `decks` và `audio`.
  - **Trình chỉnh Đồ hoạ 3D, Khí Hậu 4 Pha, Tan Biến 3D, Lật Thẻ 3D & Mobile UX, Bàn Chiến Thuật Draft, Bục Vinh Danh Result, Thánh điện Gothic, Rương 3D, Chân dung Nguyên tố, VFX Vũ khí & 8 Phép, Combat UI, Camera & Bản đồ Chiến dịch (`src/admin/graphics-editor.ts`, `presentation` `schemaVersion = 9`):**
    - **Khung Xem Trước Bầu Không Khí 3D (`--abyss-mist`), 4 Ô VFX Trực Tiếp & 4 Preset Chủ đề 3D + 3 Preset Camera/Juice.**
    - **Kiến trúc Chiến Trường, Sương Vực Sâu, Tan Biến 3D, Lật Thẻ Khối 3D, Mobile UX Toàn Diện, Bàn Draft Cổ Ngữ, Bục Kết Quả 3D, Cổng Thành Bastion, Rương Báu 3D & Thánh Điện Gothic (`presentation.environment` + `presentation.juice` + `presentation.combatUi` + `presentation.campaign` `v22`–`v26`):** Điều khiển trực tiếp **46 thông số** đồ hoạ & UX nâng cao gồm 38 thông số `v22`–`v25` cộng thêm **8 thông số `v26` mới**: `abyssMistIntensity` (`0..2.5`, mặc định `1.0` — lớp sương nhiệt vực sâu `abyss_mist.gdshader`), `abyssEmberCount` (`0..48`, mặc định `18` — mật độ tàn lửa bốc lên từ vực không dùng thêm đèn động), `phaseAtmosphereShift` (`0..2.0`, mặc định `1.0` — cường độ chuyển sắc bầu không khí qua 4 pha `opening → clash → double → overtime`), `unitDissolveDuration` (`0.15..1.5`, mặc định `0.65` — thời lượng tan biến tro tàn 3D `unit_dissolve.gdshader`), `unitDissolveEdgeGlow` (`0..4.0`, mặc định `2.2` — độ rực viền cháy theo màu Nguyên tố), `collapseVfxScale` (`0.5..2.0`, mặc định `1.0` — tỷ lệ VFX sụp đổ đa tầng & hố dung nham), `vsIntroSlamScale` (`0..2.0`, mặc định `1.0` — cường độ va đập & tia lửa màn `CcVsIntro`) và `sceneTransitionSec` (`0..0.35`, mặc định `0.18` — thời lượng đóng/mở cửa chuyển cảnh `Router`). Ngoài ra `src/admin/audio-editor.ts` bổ sung thanh trượt **`audio.adaptiveBgmIntensity`** (`0..2.0`, mặc định `1.0`) điều khiển độ đậm nhạc nền thích ứng 4 tầng (`normal → x2 → overtime → core_danger`).
    - **Kịch bản 3D & Cảm giác Rung/Hit-Stop 8 Phép Thuật (`presentation.spellVfx[spellId]`):** Tuỳ chỉnh riêng từng phép (`wind`, `fire`, `lightning`, `ice`, `heal`, `shield`, `weaken`, `haste`) gồm `launchArc`, `arcApex`, `scale`, `trauma`, `hitStopSec`, `cameraPunch`, `sfxDb`, `duckDb` điều khiển trực tiếp bộ 20 shader (`wind_tornado.gdshader`, `molten_crater.gdshader`, `energy_dome.gdshader` `blend_mix`, `crystal_shard.gdshader`, `elemental_pillar.gdshader` `blend_mix`, `sword_slash.gdshader` `blend_mix`, `shockwave_rune.gdshader` `blend_mix`, `energy_beam.gdshader` `blend_mix`, v.v.).
    - **Thanh Máu 3D, Huy Hiệu Hiệu Ứng & Lưới Chiến Thuật (`presentation.combatUi`):** Tuỳ chỉnh `allyHpColor`, `enemyHpColor`, `shieldBarColor`, `hpTickStep`, `showSkillBars`, `showStatusIcons` (`❄ BĂNG`, `⚡ CHOÁNG`, `🔥 CHÁY`, `⬇ SUY YẾU`, `➤ TỐC`, `⬡ KHIÊN`), `deployValidColor`, `deployInvalidColor`, `laneHighlightColor` (`tactical_reticle.gdshader`), `heroCalloutMax` và `heroCalloutCooldownSec`.
    - **Bản đồ Chiến dịch Sống động (`presentation.campaign`):** Màu nền 2 chương, sương mù phân giới, tốc độ hạt Ley-Line, hào quang Boss, bóng Đại Thụ Ngàn Năm (`Ải 5`) & Pháo Đài Hư Không (`Ải 10`).
  - **Mở khoá 100% 20 Tướng, Ma Trận 5×5 Tộc/Hệ, Dải Chỉ Số 1★/2★/3★ & `models` (`views.ts`, `ability-editor.ts`):**
    - Chỉnh sửa toàn bộ `name`, `title`, `origin`, `role`, `weapon`, `color`/`accent`, chỉ số, `models.<id>` (`height`, `yaw`, `clips` đồng bộ trực tiếp sang `GameData.get_model_binding`), kèm **Thẻ Xem Trước Castle Crush + DPS**, **Dải Chỉ Số 1★/2★/3★**, **Ma Trận Phủ 5×5 Tộc × Hệ**, **Bảng Cân Bằng Nhanh 20 Tướng** và **6 Mẫu Hiệu ứng Kỹ năng 1 chạm**.
  - **Trình dựng bộ bài nâng cấp (`deckCardsEditor`):** Hiển thị thẻ gộp nhóm **`Card ×N`**, **Huy hiệu kích hoạt Tộc/Hệ trực tiếp** và kiểm tra hợp lệ thời gian thực.
- **Biểu đồ SVG Nhịp Hồi Mana, Preset Pacing, Máy tính Phép & Chip Lượt Draft (`gameplay-editor.ts`):**
  - **Biểu đồ SVG `0s → 60s → 120s → 180s` (`#arena-pacing-svg`)** + **3 Preset Nhịp Độ 1 chạm** (`castle_crush`, `classic`, `blitz`).
  - **Máy Tính Đầu Ra Phép Arena Trực Tiếp** trên mục tiêu `1★ (1000 HP)` / `2★ (1800 HP)` / `3★ (3240 HP)` và sát thương bào Trụ/Lõi (`× spellStructureMultiplier`).
  - **Chip Đảo Lượt Cấm/Chọn Xanh/Đỏ trực quan (`data-draft-turn-toggle`)** + hỗ trợ `0..6` lượt cấm và `draft.aiThinkSeconds`.

### 2. Module quy tắc `meta` (`RULE_MODULES`, `schemaVersion = 5`) & mục `"Meta & Chiến dịch"` (`/admin`)
Module `meta` lưu cùng `rule_modules` (tổng cộng **19 module**) và tự động migrate không mất dữ liệu (`v1..v4 -> v5`) khi khởi động server. Bổ sung các nhóm khoá mới trong `v21`:
- **`arenaDecks`:** `defaultPlayerDeck` và `defaultEnemyDeck` (14 lá chuẩn Arena, đồng bộ nóng sang `GameData.default_arena_deck` / `enemy_arena_deck`).
- **`traits`:** Chỉnh sửa trực tiếp tên, danh hiệu, mô tả tóm tắt và màu `#RRGGBB` của cả **5 Tộc** (`dawn`, `grove`, `void`, `frost`, `storm`) và **5 Hệ** (`vanguard`, `ranger`, `mage`, `guardian`, `support`), phản chiếu tức thời lên Sảnh/Từ điển Tộc Hệ, Thẻ bài, Draft và HUD.
- **`copy`:** Văn bản giao diện & băng rôn (`playerDefaultName`, `mulliganTitle`, `mulliganBanner`, `mulliganHint`, `mulliganReadyCta`, `doubleManaBanner`, `overtimeBanner`).
- **`campaign.chapterTitles` & Bảng Tóm Tắt Sức Mạnh 10 Ải (`#campaign-power-summary`):** Tuỳ chỉnh tiêu đề Chương 1 / Chương 2 và đối chiếu trực quan HP/ATK Boss Thường vs Ác Mộng cùng phần thưởng qua 10 ải.
- **Tương tác Cửa Hàng & Bang Hội đầy đủ trên Godot:** Rương hẹn giờ hiển thị đúng `chests.tierRewards[tier]`, Bang hội có nút **`🤝 QUYÊN GÓP`** nhận `donateGoldReward` / `donateXpReward`, Cửa hàng hiển thị thêm dòng **`📦 GÓI VẬT PHẨM`** từ `content.items`, và biểu tượng nhiệm vụ dùng danh sách chọn chuẩn `CcIcons`.

### 3. Đồng bộ trực tiếp, Nạp nóng 100% (`content_reloaded`) & Cache ngoại tuyến trên Godot (`GameData`)
- `tools/export-godot-data.ts` và `GameData.ALLOWED_REMOTE_KEYS` đồng bộ trọn bộ `rules`, `heroes`, `abilities`, `models`, `traits`, `decks`, `gameplay`, `economy`, `items`, `meta`, `communication`, `presentation`, `vfx`, `audio`, và `map`.
- Khi bấm **`"🔄 ĐỒNG BỘ"`** trong Cài đặt (`settings_popup.gd`) hoặc tải lúc Boot, tín hiệu `GameData.content_reloaded(revision)` tự động làm mới ngay lập tức `Portraits` (vẽ lại chân dung 3D), `BattleScene` + `ArenaBuilder` + `BattleHud` (vật liệu sân đấu, số ô bài/ngọc mana động, khay biểu cảm lọc `enabled`/`text`), `Lobby`, `DeckBuilder`, `Draft`, `Mulligan`, `Campaign`, `Result`, `AudioBus` và kiểm tra lại hợp lệ bộ bài trong `Session`.


