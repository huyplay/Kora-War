# Quy tắc triển khai Kora War

## Các quyết định mới đã chốt ngày 04/12/2026 (Kora War v14 — `arena-v2`)

- **Nhịp độ theo pha cho `arena-v2`** (thay thế mức cố định `1,05 mana/giây` và `1,8 giây` cooldown thẻ tướng **chỉ** trong `arena-v2`; giữ nguyên `1,05/s` & `1,8s` cho `cycle-v1`, `tactical-v1` và `legacy`):
  - `0–60s` (`opening` — KHAI CUỘC): `0.7 mana/giây`, `cardCooldown = 2.6s`.
  - `60–120s` (`clash` — GIAO TRANH): `1.05 mana/giây`, `cardCooldown = 2.0s`.
  - `120s+` (`double` — MANA X2): `2.1 mana/giây`, `cardCooldown = 1.4s`.
- **Cân bằng phép & sát thương công trình cho `arena-v2`** (`gameplay.arena.spells` ghi đè lên `gameplay.spells` khi khởi tạo trận arena; `cycle-v1` giữ nguyên `gameplay.spells` gốc):
  - Gió `60` dmg / đẩy `3m`, Lửa `70/s × 3s`, Sét `330` dmg / choáng `0,8s`, Băng `90` dmg / đóng băng `2,5s`, Hồi Sinh Lực `60 + 30% maxHp`, Khiên Aether `60 + 25% maxHp` (trần `min(cap, 50% maxHp)`), Suy Yếu giảm `35%` (`0.65`) trong `4,5s`, Gia Tốc tăng `40%` (`1.4`) trong `4s`.
  - `arena.spellStructureMultiplier = 0.35`: hiệu ứng `"damage"` từ phép gây `35%` sát thương lên trụ đối phương cùng lane và lõi đối phương qua đường gây sát thương công trình dùng chung (thứ tự tất định: quân -> trụ theo thứ tự mảng -> lõi).
- Module `arena` nâng lên `schemaVersion: 2` trong `src/data/rule-modules.ts`, tự động migrate bổ sung các khóa tùy chọn mới cho dữ liệu lưu cũ.

## Các quyết định mới đã chốt ngày 14/10/2026

- Người dùng chọn giữ gameplay đã chốt và ưu tiên cấu hình đầy đủ từ database. `ContentConfig.gameplay` trong SQLite là nguồn luật cho trận `cycle-v1` mới; admin lưu nháp/phát hành revision. Không thêm cơ chế mới ngoài phạm vi đã xác nhận.
- Mỗi trận khóa bản sao content; publish không sửa trận/replay đang tồn tại. Các preset trong `src/data` chỉ khởi tạo database, demo offline và tương thích replay cũ. Không thêm thông số cân bằng live vào core/rendering/UI.
- Gameplay hiện hành dùng `cycle-v1`: deck 14 thẻ khác nhau, mỗi thẻ 1 bản; tay 6 thẻ. Quyết định này thay thế deck cố định 4 tướng + 2 phép trong app mới.
- Xáo theo seed trước trận; bài mở đầu có ít nhất 4 tướng và 1 phép. Người chơi được giữ bài hoặc đổi tối đa 2 thẻ một lần trước combat, vẫn giữ bảo đảm thành phần mở đầu.
- Dùng thẻ thì rút thẻ kế tiếp vào đúng ô vừa dùng. Hết chồng rút chỉ xáo các thẻ đã dùng, giữ nguyên 6 thẻ trên tay; không xáo toàn deck mỗi lượt rút.
- Giữ 10 tướng Aetherfall; catalog có 8 phép: Gió, Lửa, Sét, Băng, Hồi Sinh Lực, Khiên Aether, Suy Yếu, Gia Tốc. Người dùng đã chọn thêm 4 phép hỗ trợ để có lựa chọn xây deck.
- Băng trong `cycle-v1` đóng băng, dừng di chuyển/đánh/kỹ năng trong 2 giây. Làm chậm khác vẫn giữ hiệu ứng mạnh nhất còn hiệu lực. Nyx ưu tiên áp sát hậu tuyến đánh xa, đặc biệt Du Hiệp, trong 5m.
- Giữ ba lane, mana đầu 4/10, hồi 1,05/giây, trụ/lõi, quá tải 180 giây, lore và chỉ số chuẩn hóa. Không áp dụng luật của game tham khảo ngoài các thay đổi được xác nhận.
- `new Battle()` và `tacticalBattle()` phục vụ fixture/replay cũ; không đổi hash golden. App mới gọi `cycleBattle()` hoặc `arenaBattle()` (`ruleset: 'arena-v2'`).
- Quy tắc `arena-v2`:
  - Sử dụng factory `arenaBattle()` (`src/core/arena-battle.ts`), cấu hình qua module `arena` trong `GameplayConfig.arena` và `RULE_MODULES`.
  - Không gán `star`, `baseMaxHp`, `baseAttack` hoặc chạy logic gộp sao / `updateFieldSynergies` trên các trận không phải `arena-v2` (để bảo toàn `cycle-v1`, `tactical-v1`, và golden hash).
  - `Draft` (`src/core/draft.ts`) và `MatchmakingQueue` (`server/matchmaking.ts`) phải thuần xác định / dùng clock tiêm vào (`now`).

## Các quyết định đã chốt ngày 13/10/2026

Các mục deck cố định bên dưới là lịch sử, đã được quyết định ngày 14/10 thay thế trong app mới.

- Tiếp tục từ bản Three.js + TypeScript + Vite đã chơi được. Không chuyển sang PlayCanvas.
- Giữ cốt truyện Aetherfall: Elyndra, Đại Phân Ly, lõi Aether, Người Kết Nối, nhiệm vụ Thung lũng Khởi Nguyên.
- Quyết định bổ sung theo `Game_desgin.md`: MVP có ba lane, deck đúng bốn tướng + hai phép khác nhau, cả sáu thẻ luôn hiện. Trụ có máu và tự tấn công, hai lõi 1.500 HP.
- Người dùng đã xác nhận: “Áp dụng MVP thiết kế mới: 4 tướng + 2 phép, mana 4, PvP chuẩn hóa; giữ lore và luật khác”. Mana đầu trận MVP là 4/10; PvP dùng chỉ số chuẩn hóa. Bản legacy vẫn phục vụ fixture và replay cũ.
- Giữ luật trận hiện tại, gồm hồi mana 1,05/giây và quá tải lõi sau 180 giây. Không tự áp dụng luật hai lane, tay hai thẻ, thành 1.000 HP hay trụ trang trí trong bản master prompt cũ.
- Catalog hiện tại gồm 10 tướng Aetherfall và năm hệ/năm tộc. Yêu cầu quay về bản ban đầu thay thế hướng chuyển sang bộ tướng/cốt truyện Heartstone.
- Khi một yêu cầu mới mâu thuẫn với các quyết định này hoặc còn chưa rõ về thay đổi gameplay/nội dung, hỏi người dùng trước khi áp dụng. Có thể tiếp tục phần công việc độc lập trong lúc chờ.

## Ranh giới mã nguồn

- `src/data`: dữ liệu và cấu hình, không import core/rendering/UI.
- `src/core`: mô phỏng xác định theo seed và fixed tick; chỉ phụ thuộc core/data. Không DOM, Three.js, thời gian hệ thống hoặc `Math.random()`.
- `src/rendering`: Three.js đọc trạng thái và sự kiện; không gây sát thương, hồi mana hay quyết định thắng/thua.
- `src/ui`: các màn hình và thành phần giao diện; nhận context từ app.
- `src/app`: điều phối trạng thái phiên chơi, input và vòng lặp.
- `src/services`: lưu game và âm thanh.
- Các file `src/data.ts`, `simulation.ts`, `world.ts`, `audio.ts` chỉ là export tương thích. Không thêm implementation vào đó.

## Kiểm tra và tài liệu

- Chạy `npm run check` sau thay đổi logic/cấu trúc; kiểm tra trình duyệt khi đổi UI hoặc renderer.
- Các hash trong `tests/fixtures/three-baseline.json` được lấy từ commit `e792b00`. Không tạo lại fixture từ code mới để làm test vượt qua.
- Khi đổi gameplay đã được người dùng chấp thuận, ghi rõ quyết định và cập nhật test có chủ đích.
- Chỉ báo các kiểm thử đã chạy. FPS runtime không phải benchmark thiết bị thật.
- Không đưa cache, `node_modules` hay `dist` vào Git.

Xem [kiến trúc](docs/ARCHITECTURE.md) và [quyết định](docs/DECISIONS.md).

- Tên sản phẩm: Kora War. Giữ lore Elyndra/lõi Aether; tên cũ trong tài liệu lịch sử không phải tên sản phẩm hiện tại.
- Mobile-first, chỉ chơi ở màn hình ngang; thao tác chạm/kéo thả, ít chữ.
- Commit từng task đã kiểm thử và push lên origin hiện có theo yêu cầu người dùng.

## Bản dựng Mobile 3D trên Godot 4.7.2 (`godot/`)

- Mã nguồn Godot nằm tại `godot/`, tài liệu kiến trúc/mỹ thuật/UX/hiệu năng nằm tại `docs/godot/`.
- `godot/scripts/core/` bắt buộc chỉ kế thừa `RefCounted`, chạy cố định 20 Hz, dùng `Prng` và `StableSort` — cấm gọi `Node`, `Time`, hay `randi()`/`randf()` toàn cục để bảo toàn tính tất định với `tests/test_parity.gd` và máy chủ Godot Headless tương lai.
- Sau khi sửa mã GDScript hoặc dữ liệu, bắt buộc chạy cả `godot --headless --path godot --script res://tests/run_all.gd` và `npm run check`.
- Tuyệt đối không commit tệp nhị phân `.glb` trong `godot/assets/riot/`, thư mục `.godot/`, tệp `*.import`, `UI-baseline/` hoặc `godot/build/`.
- **Cấu hình Web Admin & Đồng bộ Đồ hoạ/Gameplay/UI Mobile Godot (`v16`–`v25`):** Toàn bộ danh tính, chỉ số & `models` (`height`, `yaw`, `clips`) của 20 tướng (kèm dải chỉ số `1★/2★/3★`, ma trận `5×5` Tộc/Hệ, bảng cân bằng nhanh 20 tướng, thẻ xem trước Castle Crush/DPS & 6 mẫu kỹ năng), thông số Arena v2 (`pacing.phases` + biểu đồ SVG & 3 Preset, `spellStructureMultiplier` + máy tính sát thương phép, `arena.spells`, `draft.bans`, `draft.aiThinkSeconds`, chip đảo lượt Draft), Đồ hoạ 3D/Ánh sáng/Shader/VFX 8 Phép/Combat UI/3D Card Flip/Mobile UX/Camera/Juice/Bản đồ Chiến dịch (`presentation` `schemaVersion: 8` gồm `spellVfx`, `combatUi` và 38 khoá đồ hoạ & UX `v22`–`v25` như `lavaBounceEnergy`, `spawnPortalGlow`, `vistaRuinsEnabled`, `sanctumWindowGlow`, `sanctumGodRayIntensity`, `sanctumCarpetColor`, `bastionPortalGlow`, `bastionTurretsEnabled`, `sanctumVaultArchesEnabled`, `chest3dCeremonyEnabled`, `towerRuneGlow`, `towerBannersEnabled`, `unitAuraIntensity`, `weaponVfxScale`, `coreAstrolabeSpeed`, `groundScorchIntensity`, `portraitOriginTintStrength`, `portraitBackdropVignette`, `manaBarGlow`, `sidePillarDetail`, `cardFlipSpeed`, `cardFlipPerspective`, `cardFlipFoilIntensity`, `deckGridColumns`, `mobileTouchScale`, `draftTableGlow`, `draftTableSpeed`, `resultPodiumGlow`, `cardFlipEdgeThickness`, `cardFlipLiftPx`, `cardTiltStrength`, `mergeAscensionIntensity`, `overtimeEdgeIntensity`, `riverGlow`, `portalVortexSpeed`, `cancelZoneEnabled`, `longPressPreviewSec`, `ultCutinCooldownSec`), Âm thanh (`audio`), `communication`/`items`, và Meta (`content.meta` `schemaVersion: 5`, gồm `arenaDecks`, `traits` 5 Tộc/5 Hệ, `campaign.chapterTitles`, `copy`, `tierRewards` 3 bậc rương, `dailyDeals[i].copies`, `aiOpponentName`, `leaderboardBots`, `tutorial`) đều chỉnh được trực tiếp tại `/admin` và nạp nóng 100% qua `GameData.content_reloaded` (deep-merge an toàn từng phân mục `presentation`). Client Godot biên dịch đủ **25 shader** (bao gồm `card_flip.gdshader` + `CardFlipAnimator` và bàn chiến thuật cổ ngữ `arcane_war_table.gdshader`) qua `compile_shaders.gd`, giữ ngân sách đèn động chiến trường **`OmniLight3D <= 7`** mọi thời điểm cho Forward Mobile, kiểm thử runtime & đa tỷ lệ khung hình Mobile UI QC (`1280×720`, `1560×720`, `1152×720`, chuẩn chạm `>= 44px` trên toàn bộ 8 màn hình & 9 hộp thoại) qua `test_ui_custom_qc.gd` (`1917+` test xanh), thoát cảnh `0` leak qua `AudioBus.shutdown_audio()`, giữ bản đồ chiến dịch cố định **10 ải** và tuyệt đối không đụng tới `godot/scripts/core/` hay fixture PARITY.
- **Quy chuẩn Giao diện `UI-baseline` & VFX 3D:** Mọi màn hình, thẻ bài, nút bấm bát giác vát cạnh (`CcBevelButton`), tinh thể mana 6 cạnh (`CcManaCrystal`), cột đá + cờ hiệu hai bên (`CcSidePillars`), thanh đầu trang đồng-vàng (`CcHeaderBar`), khiên huy hiệu chiến thắng (`CcHeraldicShield`) và 5 shader kỹ năng 3D (`godot/assets/shaders/vfx/*.gdshader`) phải tuân thủ 100% quy ước tại [UI-BASELINE-RULE.md](docs/godot/UI-BASELINE-RULE.md) và `.agents/rules/ui-baseline-style.md`. Chạy `godot --headless --path godot --script res://tests/compile_shaders.gd` mỗi khi sửa `.gdshader`.

## Codex lead và Gemini design

- Codex quản lý backend/gameplay/kiến trúc/tích hợp/QA; Gemini nhận task hình ảnh có phạm vi riêng. Cùng tài khoản `huyplay`, phân biệt bằng issue label, nhánh và PR body.
- Mỗi task có GitHub issue và worktree riêng: `codex/<issue>-<task>` hoặc `gemini/<issue>-<task>`. Không cùng sửa một working tree/file; xem `docs/TEAM-WORKFLOW.md` và scope issue.
- Gemini không sửa core/data/server/app/workflow hoặc World.ts trong task art. Bàn giao manifest/provenance/budget/preview; Codex tích hợp qua PR sau QA local.
- Quyết định mới nhất ngày 14/10/2026: người dùng không cần CI/CD; Codex tự QA và merge main. Workflow GitHub Actions đã tắt, không có required status checks. Quyết định này thay thế yêu cầu CI/CD/checks trước đó.
- Giữ PR, lịch sử tuyến tính, giải quyết hội thoại và cấm force push/xóa main. Chỉ Codex thực hiện tích hợp sau các kiểm tra phù hợp, ghi bằng chứng vào PR/issue.
