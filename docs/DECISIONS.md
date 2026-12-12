# Các quyết định đang áp dụng

## 04/12/2026 — Kora War v14: Nhịp độ Castle Crush & cân bằng phép `arena-v2`

Quyết định bổ sung cho ruleset `arena-v2` (giữ nguyên hoàn toàn `cycle-v1` / `tactical-v1` / `legacy` và không thay đổi hash `three-baseline.json` hay fixture `cycle-v1` trong `golden.json`):

- **Nhịp độ 3 pha (`gameplay.arena.pacing`):** Thay thế hồi mana cố định `1,05/giây` và cooldown thẻ tướng `1,8 giây` **chỉ cho `arena-v2`** bằng `PacingSystem.current_phase` / `currentPhase(gameplay, time)` thuần tất định:
  - `opening` (`0s+`, KHAI CUỘC): `0.7 mana/giây`, `cardCooldown = 2.6s`.
  - `clash` (`60s+`, GIAO TRANH): `1.05 mana/giây`, `cardCooldown = 2.0s`.
  - `double` (`120s+`, MANA X2): `2.1 mana/giây`, `cardCooldown = 1.4s`.
- **Ghi đè phép `arena-v2` (`gameplay.arena.spells`) & % máu tối đa:**
  - Gió `60` sát thương + đẩy `3m`; Lửa `70/s × 3s`; Sét `330` sát thương + choáng `0,8s`; Băng `90` sát thương + đóng băng `2,5s`; Hồi Sinh Lực `60 + 30% maxHp`; Khiên Aether `60 + 25% maxHp` với trần `min(cap, 50% maxHp)`; Suy Yếu giảm `35%` trong `4,5s`; Gia Tốc tăng `40%` trong `4s`.
  - Hỗ trợ `percentMaxHp` (`heal`/`shield`) và `capPercentMaxHp` (`shield`) trong bộ thông dịch hiệu ứng phép.
- **Sát thương công trình từ phép (`arena.spellStructureMultiplier = 0.35`):** Chỉ các hiệu ứng `"damage"` trong vùng phép đang hoạt động mới gây `35%` sát thương lên trụ đối phương cùng lane và lõi đối phương qua cùng đường gây sát thương công trình của quân (`applyTowerDamage` / `applyCoreDamage`). Thứ tự duyệt tất định: quân trước -> trụ theo thứ tự mảng -> lõi.
- **Tương thích ngược & Migration:** Khi vắng mặt các khóa mới trong `gameplay.arena`, hành vi giữ nguyên 100% như trước. Module `arena` nâng lên `schemaVersion: 2` để migrate các revision database cũ.

## 04/12/2026 — Arena v2 (TFT + Liên Quân trên nền Castle Crush)

Người dùng chốt nâng cấp dự án lên bản `arena-v2` (giữ nguyên toàn bộ ruleset `cycle-v1` / `tactical-v1` / `legacy` cho tương thích và fixture cũ):

- **Bản quyền & Asset 3D:** Chủ sở hữu dự án xác nhận ngày 04/12/2026 nắm giữ giấy phép thương mại từ Riot Games cho các model TFT/LoL dùng trong Kora War (thông tin do chủ dự án khai báo, chưa xác minh độc lập; ghi trong `assets/riot/manifest.json`). Không sử dụng asset của Liên Quân hoặc Castle Crush.
- **Đội hình 20 tướng:** Bổ sung 10 tướng gốc Elyndra (`seren`, `ezran`, `faelynn`, `kira`, `zhar`, `vael`, `isolde`, `bjorn`, `zephyr`, `lumi`), đạt 4 tướng/tộc và 4 tướng/hệ trên tổng 20 tướng, kèm 20 model rigged từ Khada CDN. Content 10 tướng lịch sử vẫn hợp lệ cho replay cũ.
- **Cơ chế TFT (`arena-v2`):**
  - Deck 14 thẻ cho phép tối đa `heroCopies: 3` bản/tướng và `spellCopies: 1` bản/phép.
  - **Nâng sao:** Thả tướng khi có ít nhất 2 đơn vị sống cùng `heroId` và cùng cấp sao tự động gộp 2 đơn vị cũ nhất thành đơn vị cấp sao tiếp theo (tối đa 3★), phát event `merge`. Hệ số sao: HP/ATK `[1, 1.8, 3.24]`, kỹ năng `[1, 1.5, 2.25]`.
  - **Liên kết trên sân (`synergyMode: 'field'`):** Module pipeline `synergy` đếm đơn vị đang sống mỗi tick và áp dụng mốc cao nhất đạt được (`2 / 4 / 6`, không cộng dồn mốc thấp). Tái tỉ lệ `maxHp`/`attack` an toàn (không làm unit chết).
- **Cơ chế Liên Quân:** **Ban/Pick Competitive Draft** (`src/core/draft.ts`) — mỗi bên cấm tối đa 2 tướng (ẩn khi chưa khóa đủ hai bên), chọn luân phiên 5 tướng theo thứ tự `[0,1,1,0,0,1,1,0,0,1]`, mỗi tướng sinh `copiesPerPick: 2` bản vào deck 14 thẻ cùng 4 phép.
- **Tài khoản, Matchmaking & Ranked:** Đăng ký/đăng nhập `accounts` (scrypt + rate limit 5 lần/phút/IP), ghép cặp mở rộng cửa sổ `100 + 50 × floor(giây chờ / 10)` tối đa 500 MMR, Elo `K=40` (10 trận đầu) / `K=32`, 7 bậc rank Đồng → Cao Thủ, bảng xếp hạng Top 50.
- **Triển khai Production & Art:** Hợp nhất Gemini Arena PBR textures (`gemini/4-arena-art`) và mobile HUD (`gemini/5-hud-polish`); bổ sung `KORA_HOST`, `KORA_PUBLIC_ORIGIN`, `Dockerfile`, `deploy/docker-compose.yml` + Caddy HTTPS.

## 14/10/2026 — Đội hình hiển thị, chat nhanh và hai agent

Người dùng chọn giãn đội hình ở renderer, giữ luật combat; bổ sung emoji/câu soạn sẵn giữa hai người chơi. `presentation`/`communication` lưu module database; chat transient nằm trong phòng PvP, không đổi mô phỏng/replay. Xem [triển khai và QA](BATTLE-PRESENTATION.md).

Người dùng giao Codex làm lead/backend/gameplay/tích hợp và Gemini design, cùng account GitHub huyplay. Issue/nhánh/worktree phân biệt agent và phạm vi; Codex tích hợp PR sau CI. Triển khai trên GitHub: Pages phục vụ demo AI tĩnh; gói runtime được build trên Actions, backend/PvP/database vẫn cần Node hosting. Xem [quy trình hai agent](TEAM-WORKFLOW.md).

## 14/10/2026 — Module gameplay/rule và phiên bản database

Người dùng yêu cầu module hóa cơ chế/rule để nâng cấp và điều chỉnh sau này. Tách dữ liệu profile thành các module trách nhiệm; registry chứa ID/schema/migration. SQLite `rule_modules` là nguồn đọc gameplay, `rule_module_revisions` lưu history; giữ content snapshot để replay/tool cũ hoạt động. Tách pipeline system khỏi Battle, giữ nguyên thứ tự tick và gameplay. Admin hiển thị schema/version nháp/live; sửa module riêng vẫn validate cả bộ luật, phát hành theo revision thống nhất và transaction. Không chạy code tùy ý từ database. Xem [cấu trúc và vận hành](RULE-MODULES.md).

## 14/10/2026 — Gameplay cấu hình từ database

Người dùng yêu cầu admin điều chỉnh các cơ chế gameplay và lưu cấu hình trên database, sau đó chọn **“Giữ gameplay đã chốt, ưu tiên config đầy đủ”**. Không tự thêm tăng trần mana, bỏ bài hoặc thay luật mặc định.

`ContentConfig.gameplay` chứa luật deck/tay bài/đổi bài, phép và chuỗi hiệu ứng, synergy, Cộng Hưởng Lõi, vùng triển khai/combat, AI, thời hạn PvP và bộ sưu tập. Chỉ số tướng/kỹ năng, rules, giá/phần thưởng và media tiếp tục dùng các nhóm content hiện có. Admin lưu nháp, validate, phát hành revision hoặc khôi phục revision về nháp. AI, luyện tập, PvP, HUD và renderer đọc cùng profile.

SQLite hiện là nơi ghi gameplay config. PostgreSQL tiếp tục phụ trách asset/snapshot theo lộ trình backend, chưa chuyển nơi ghi gameplay nghiệp vụ. Migration bổ sung profile cho draft/published, tạo revision mới và audit; giữ nguyên content của revision/trận cũ. Trận mới khóa bản sao content; phiên app đang mở cần nạp lại để nhận bản phát hành mới.

Preset trong code phục vụ khởi tạo, demo offline và replay thiếu profile. Ba lane, fixed tick 20 Hz, catalog 10 tướng/8 phép và giới hạn 100 quân là ranh giới engine. Có thể ghép các loại hiệu ứng đã hỗ trợ trong admin; loại cơ chế hoàn toàn mới cần handler và test. Xem [cấu hình và QA](GAMEPLAY-CONFIG.md).

## 14/10/2026 — Deck 14 thẻ, tay 6 và chiến thuật hậu tuyến

Người dùng yêu cầu cơ chế rút bài theo Castle Crush và đã xác nhận: **mỗi thẻ 1 bản**, thêm **hồi máu/lá chắn/suy yếu/tăng tốc**, **Băng đóng băng 2 giây**, hết chồng rút **chỉ xáo thẻ đã dùng, giữ nguyên tay 6 thẻ**. Đây là luật hiện hành `cycle-v1`, thay thế deck cố định 4 tướng + 2 phép của MVP ngày 13/10.

- Xây deck đúng 14 thẻ từ 10 tướng + 8 phép; không trùng. Mở đầu 6 thẻ có ít nhất 4 tướng và 1 phép. Xáo Fisher–Yates theo PRNG seed một lần, sau đó hoán đổi tối thiểu để đạt thành phần mở đầu.
- Được giữ bài hoặc đổi 1–2 thẻ một lần. Thẻ thay lấy từ chồng chưa rút, vẫn giữ bảo đảm mở đầu; thẻ trả đặt cuối chồng. Luyện tập dừng tick/mana/AI tới khi chốt; PvP tự giữ bài sau 15 giây nếu chưa chốt.
- Dùng thẻ hợp lệ thì thay đúng ô bằng thẻ kế tiếp; lệnh thiếu mana, sai vị trí, cooldown hoặc mã thẻ cũ không tiêu thẻ. Mỗi lần vào tay có UID mới để chống lệnh chậm/trùng. Khi chồng rút trống, chỉ xáo discard gồm các thẻ đã dùng. Tổng hand + pile + discard luôn 14, không trùng.
- Băng gây 35 sát thương và đóng băng di chuyển/đánh/kỹ năng 2 giây sau cảnh báo; khống chế ngắn hơn không kết thúc đóng băng sớm. Tactical cũ vẫn làm chậm 40% trong 2 giây; quy tắc slow mạnh nhất tiếp tục áp dụng riêng.
- Hồi Sinh Lực hồi 100 HP trong vùng; Khiên Aether thêm 100 khiên, tổng tối đa 200; Suy Yếu giảm sát thương từ quân 30% trong 4 giây; Gia Tốc tăng di chuyển và tốc độ đánh 35% trong 4 giây. Hồi máu/khiên/gia tốc tác động đồng minh; phép tấn công tác động địch. Tái áp dụng hiệu ứng thời hạn cập nhật tới thời điểm tác động mới, không cộng dồn hệ số.
- Nyx ưu tiên mục tiêu đánh xa cùng lane trong 5m, Du Hiệp trước, rồi HP thấp/ID; áp sát phía sau và dùng sát thương Ám Kích 120. Khi không có hậu tuyến phù hợp, giữ kỹ năng cũ. Mage AoE và Gió đẩy lùi giữ luật hiện có.
- PvP server giữ seed/thứ tự rút/tay đối thủ riêng; client chỉ nhận tay của mình và số thẻ đối thủ. Replay luyện tập lưu ruleset, lệnh chốt bài tick 0 và UID từng thẻ. Save cũ chuyển sang deck 14 hợp lệ; fixture gốc không sửa.
- Giữ Three.js, lore, ba lane, mana 4/10, hồi 1,05/s, trụ 400 HP, lõi 1.500 HP, quá tải 180 giây, synergy theo deck và cấp chuẩn hóa. Deck nhiều tướng kích hoạt nhiều synergy hơn; cân bằng thực chiến vẫn cần playtest.

Các quyết định deck cố định bên dưới là lịch sử của ruleset cũ. Xem [QA deck và combat](CARD-DECK-QA.md).

## 13/10/2026 — Ổn định MVP và quy tắc làm chậm

Người dùng đã chốt: trong trận tactical, giữ hiệu ứng làm chậm mạnh nhất còn hiệu lực và thời hạn riêng của từng mức làm chậm. Quy tắc áp dụng cho Băng, synergy Băng Thệ và kỹ năng tướng; không cộng phần trăm làm chậm.

- Hiệu ứng yếu hơn không ghi đè hoặc kéo dài thời hạn của hiệu ứng mạnh hơn. Khi hiệu ứng mạnh hết hạn, quân chuyển sang hiệu ứng yếu còn thời gian; hết mọi hiệu ứng thì trở về tốc độ thường.
- Hiệu ứng cùng mức làm chậm cập nhật thời hạn tới thời điểm hết hạn muộn hơn, không cộng thời lượng. Ví dụ Băng 40% hết ở giây 2,4 và Băng Thệ 20% hết ở giây 2,5: giữ 40% tới giây 2,4, sau đó 20% tới giây 2,5.
- Chỉ đường tactical dùng các bản ghi thời hạn này. `new Battle()` legacy tiếp tục hành vi ghi đè cũ để bảo toàn replay và golden fixture `e792b00`; không tạo lại hash fixture.
- Sửa sai số hết hạn Lửa để vùng có đủ 60 tick sát thương, tổng 135 khi mục tiêu ở trong vùng suốt 3 giây. Giữ thông số mana, sát thương, thời gian cảnh báo và hồi chiêu.
- Preview phép dùng đúng bán kính và màu của thẻ được chọn; các sửa retry, vòng đời phòng và selection PvP là thay đổi kỹ thuật ổn định MVP.

## 13/10/2026 — MVP Tactical Card Arena được phê duyệt

Người dùng yêu cầu phân tích project và triển khai `Game_desgin.md`, sau đó xác nhận: **“Áp dụng MVP thiết kế mới: 4 tướng + 2 phép, mana 4, PvP chuẩn hóa; giữ lore và luật khác”**. Quyết định này thay thế deck chỉ bốn thẻ và mana bắt đầu 5 trong bản chơi mới.

- Chế độ hiện hành: luyện tập AI và phòng PvP 1v1; 4 tướng + 2 phép luôn hiện. Bốn phép MVP: Gió/Lửa/Sét/Băng, có cooldown riêng và cùng ngân sách mana.
- Mana bắt đầu 4/10. Giữ hồi 1,05/s, bonus Lôi Đình, ba lane, trụ 400 HP tự đánh, lõi 1.500 HP, quá tải 180 giây, Cộng Hưởng Lõi và synergy theo deck.
- Trận tactical chuẩn hóa cấp tướng cho cả hai phía, kể cả luyện tập. Bộ sưu tập/ledger cũ được giữ; UI nói rõ cấp sưu tập không tăng chỉ số tactical.
- Giữ 10 tướng, năm hệ/năm tộc và lore Elyndra. Vai trò chiến thuật được đáp ứng bằng catalog hiện có; không đổi schema hệ/tộc thành bốn hệ mới.
- PvP MVP dùng TypeScript core trên Node gateway, fixed tick 20 Hz, HTTP command + snapshot khoảng 10 Hz. Đây là lựa chọn triển khai ban đầu, không phải hoàn tất lộ trình SignalR/C#.
- Phòng riêng có mã, khóa loadout, snapshot theo góc nhìn người chơi, reconnect cùng cookie/phòng trong 30 giây, đầu hàng và hết hạn phòng. Phòng nằm trong bộ nhớ một process. Không thưởng vàng/xếp hạng cho PvP trong MVP.
- Ranked, draft đối kháng, ban/pick, matchmaking, combo nguyên tố và replay UI thuộc Phase 2/3 của thiết kế; không đưa vào phạm vi MVP đã chọn.
- `new Battle()` giữ đường legacy để phát lại fixture `e792b00` và trận đã lưu. App mới gọi `tacticalBattle()`. Không sửa hash fixture.

Xem [phân tích project và kết quả triển khai](PROJECT-REVIEW.md).

## Tên và nền tảng chơi mới

Tên sản phẩm được người dùng chốt là **Kora War**. Cốt truyện Elyndra/lõi Aether và gameplay không đổi. Save mới dùng `kora-war-save`, tự đọc key `aetherfall-save` khi chưa có save mới; không xóa dữ liệu cũ. Ưu tiên mobile màn hình ngang, ít chữ và điều khiển chạm/kéo. Commit và push riêng theo từng task đã kiểm thử.

## 13/10/2026 — Tiếp tục bản Three.js ban đầu

Yêu cầu cuối của người dùng: “sử dụng full Three.js + TypeScript + Vite đã chơi được như lúc đầu để triển khai tiếp … vẫn giữ nguyên cốt truyện chính như lúc đầu”. Quyết định này thay thế hướng PlayCanvas và cốt truyện Heartstone trong các tin nhắn trước.

| Hạng mục | Đang áp dụng |
|---|---|
| Renderer | Three.js 0.180.0 |
| Ngôn ngữ/build | TypeScript 5.9.3, Vite 7.3.7 |
| Lane | 3: trên, giữa, dưới |
| Deck/tay bài | Chọn 4 tướng khác nhau; luôn thấy cả 4 thẻ; không rút luân phiên |
| Trụ | 3 mỗi bên, 400 HP, tự đánh, chặn đường vào lõi |
| Lõi | 1.500 HP mỗi bên |
| Mana | Bắt đầu 5, tối đa 10, hồi 1,05/giây; Lôi Đình tăng 20% |
| Kết thúc | Phá lõi; quá tải từ giây 180 theo luật prototype; không thêm hòa |
| Nội dung | Aetherfall, Elyndra, lõi Aether, Thung lũng Khởi Nguyên |
| Tướng | Solan, Aurelia, Lyra, Brann, Nyx, Vesper, Kael, Mira, Raiko, Orin |

PlayCanvas đã được gỡ khỏi dependency. Chưa tạo project/scene/asset nào trên PlayCanvas Editor. Không có nhánh renderer thứ hai.

Nếu có yêu cầu mới mâu thuẫn hoặc chưa rõ về gameplay/cốt truyện, cần hỏi lại trước khi đổi. Refactor kỹ thuật giữ nguyên hành vi có thể tiếp tục trong phạm vi đã được yêu cầu.

## Giữ app shell hiện tại

Giao diện TypeScript/DOM đã hoạt động; tách màn hình qua `ScreenContext` thay vì thêm React và thay UI trong cùng đợt refactor. Có thể thay lớp UI sau mà vẫn dùng cùng core. Chưa cần workspace nhiều package khi chưa có ứng dụng thứ hai sử dụng simulation.

## Kiểm thử hiện tại

Giữ bộ chạy `node:test` qua `tsx` để tiếp tục các kiểm thử đã có. Thêm golden regression từ commit gốc, kiểm tra ranh giới module và TypeScript strict. Không tuyên bố đã tích hợp Vitest hoặc bộ E2E Playwright tự động; QA trình duyệt được ghi riêng.

## Asset, dashboard và economy — bổ sung cùng ngày

Người dùng yêu cầu backend/database, dashboard điều chỉnh tướng/kỹ năng/map/asset/vật phẩm/tiền và chọn thêm vòng chơi nhận vàng, mở rương, cửa hàng, nâng cấp thẻ. Node 24 + SQLite phục vụ game và admin cùng origin; bản nháp, published revision và audit log tách riêng. Admin điều chỉnh dữ liệu không có hiệu lực giữa trận. Cấu hình mặc định giữ luật đã chốt; chỉnh cân bằng qua dashboard là thao tác phát hành có chủ đích.

Người dùng xác nhận có giấy phép dùng toàn bộ asset Riot. Ngoại hình LoL được gán vào 10 tướng Kora War, giữ tên/hệ/tộc/lore. Khada là nguồn chính; CommunityDragon cung cấp sprite. Ghi nguồn, checksum và xác nhận quyền từng asset. Phạm vi kinh tế/cấp tướng, cách vận hành và giới hạn được ghi trong [Content Studio](ADMIN.md).

## Chuyển backend và mở rộng media

Người dùng chọn chuyển từng bước sang ASP.NET Core/PostgreSQL, ưu tiên asset/admin/database và tiếp tục chơi AI. PvP chỉ chuẩn bị kiến trúc. Database riêng là `kora_war`, cấu hình bí mật qua `.env.local`; hiện chưa có R2. File lớn dùng object storage, PostgreSQL lưu metadata; không lưu binary model/audio vào bảng game. Bước hiện tại bổ sung service asset và snapshot chuyển dữ liệu, giữ một nơi ghi ví/trận ở SQLite đến khi hoàn tất migration nghiệp vụ.

## Nâng cấp hình ảnh theo mẫu và zoom — 14/10/2026

Người dùng yêu cầu map trước, sau đó hiệu ứng/animation/âm thanh và Home riêng theo ảnh tham chiếu; bổ sung zoom in/out. Giữ Three.js và lore Elyndra. Camera nghiêng, ba lane ngang, Home có huy hiệu Aether riêng; không thêm ranked, timer rương hoặc tiền tệ giả theo ảnh mẫu. Zoom giới hạn 1–1,85×, projection 3D, HUD giữ kích thước; pinch hủy chọn thẻ và chặn click phát sinh. Texture/model Poly Haven và atlas GegX được dùng qua asset service local. Đây là thay đổi trình bày, không đổi Băng thành stun hoặc sửa sát thương phép. Xem [QA đồ họa](VISUAL-QA.md).

## Animation và vật liệu — tiếp tục ngày 14/10/2026

Cờ vải dùng texture dệt và huy hiệu Aether tạo bằng canvas, mesh uốn với mép trên cố định; đuốc dùng texture gradient, tàn lửa theo pool. Tia trúng đòn và vệt chém cận chiến là lớp trình bày giới hạn 128 tia/16 vệt. PBR giữ sắc độ từng loại đá; texture model được áp anisotropy theo GPU. Clip đánh/cast/spawn/death được căn theo cửa sổ animation, idle fallback luôn lặp. Pause giữ pose và dừng cả VFX/cảnh vật; render-frame delta theo tốc độ chơi giữ chuyển động mượt giữa các tick mô phỏng. Mira được đóng gói lại từ nguồn đã kiểm SHA để bổ sung clip đi/đánh/cast gốc; không thay chỉ số hoặc luật trận.

## Hoàn thiện phản hồi giao chiến — 14/10/2026

Số nổi lấy chênh lệch HP giữa các snapshot, không lấy giá trị hit trước khi trừ lá chắn. Nhịp hồi nhỏ tích lũy ít nhất 3 HP trước khi hiển thị; damage liên tiếp được gom theo cửa sổ 0,18 giây. Các số chỉ mô tả thay đổi nhìn thấy giữa snapshot, không thay log sát thương server. Thanh máu có nền, vệt tụt và neo trái; độ cao theo model. Hit flash có material riêng cho từng instance, giữ texture nguồn. Bóng mềm dùng một texture radial và instancing tối đa 100 quân, vẫn có ở low. Trụ HP bằng 0 có animation sụp 0,65 giây và pool tối đa 72 mảnh; trạng thái combat vẫn theo simulation ngay lập tức. Reset phục hồi transform trụ và xóa toàn bộ pool.

## QA thủ công và phối hợp Codex/Gemini — quyết định mới nhất 14/10/2026

Người dùng yêu cầu không cần CI/CD, giao Codex tự QA và merge main; Gemini đang chạy song song phần design. Tắt GitHub workflow CI và gỡ required status checks, giữ PR/bảo vệ main. Codex review đúng HEAD sau các kiểm tra local phù hợp rồi squash/rebase merge; không chờ Billing hoặc tự bật lại CI/CD. Task/nhánh/worktree/scope riêng theo GitHub issues để hai agent không cùng sửa file. Xem [quy trình nhóm](TEAM-WORKFLOW.md).

## Quyết định tái thiết kế Mobile 3D gốc trên Godot 4.7.2 (nhánh `godot-remake`)

- **Chuyển trọng tâm sang Godot Engine 4.7.2 (`mobile` renderer):** Triển khai bản game mobile 3D thực thụ tại `godot/` (hướng ngang `1280×720` giãn `canvas_items` + `expand`, tiếng Việt dùng phông `Be Vietnam Pro`, mục tiêu xuất bản macOS `.app` và iOS `Xcode 27.2`), đồng thời giữ nguyên bản Web/Node TypeScript (`npm run check` 184/184 test xanh) làm bản đối chiếu chuẩn.
- **Lõi mô phỏng tất định 20 Hz độc lập Node (`godot/scripts/core/`):** Chuyển đổi 1:1 toàn bộ hệ thống `Prng` (xorshift32), `StableSort`, `DrawDeck`, `DraftState`, `BattleSim`, `AiHeuristic`, nâng sao `1★→2★→3★` và cộng hưởng Tộc/Hệ `2/4/6` sang lớp `RefCounted` thuần tuý để vừa bảo toàn khớp tuyệt đối (parity) với TypeScript vừa sẵn sàng tái sử dụng trực tiếp cho máy chủ Godot Headless PvP trong giai đoạn tiếp theo.
- **Quản lý tài nguyên nhị phân & giấy phép:** Các tệp `.glb` tướng/trụ từ `.data/uploads/` được xuất tự động qua `tools/export-godot-assets.ts` sang `godot/assets/riot/` nhưng bị loại trừ khỏi Git qua `godot/.gitignore` (cùng `.godot/`, `*.import`, `build/`). Toàn bộ phông chữ, HDRI, SFX, vật liệu PBR và biểu tượng SVG cam kết vào kho đều ghi rõ giấy phép và mã băm SHA-256 tại `godot/assets/ATTRIBUTION.md`.
- **Đại tu Đồ hoạ 3D Mobile, Lật Thẻ 3D, UX Vuốt Chạm Toàn Game & Tuỳ chỉnh Trực quan 100% trên Web Admin (`v19`–`v25` — 08/12/2026):**
  - `v19`: Triển khai 3 shader môi trường thủ tục nhẹ cho Forward Mobile (`abyss_lava.gdshader`, `lane_conduit.gdshader`, `torch_flame.gdshader`), đại tu cầu đá PBR, đĩa bóng Contact Shadow, đèn Rim/Fill 2 hướng + sương mù chiều sâu và Thánh điện 3D Gothic ở Sảnh/Kết quả (`presentation` `schemaVersion = 2` & `audio`).
  - `v20`: Nâng số shader lên **13** (`basalt_cliff.gdshader`, `crystal_shard.gdshader`, `crystal_core.gdshader`, `shine_sweep.gdshader`), đài Khiên Heater + Song Kiếm ở Sảnh, bệ cổ ngữ + hạt sáng chiến thắng ở màn Kết quả, bản đồ Chiến dịch 2 chương sống động, mở khoá danh tính & vũ khí 20 tướng trên `/admin`, nâng `presentation` lên `v3` & `meta` lên `v4`, và dọn sạch 100% rò rỉ `AudioBus.shutdown_audio()`.
  - `v21`: Nâng tổng số shader lên **17** (`wind_tornado.gdshader`, `molten_crater.gdshader`, `unit_status_overlay.gdshader`, `tactical_reticle.gdshader`, chuyển `energy_dome.gdshader` & `elemental_pillar.gdshader` sang `blend_mix` lưới lục giác/tương phản màu thực để xoá sạch hiện tượng cầu trắng loá AGX), thiết kế kịch bản 3D *Castle Crush* riêng biệt cho cả 8 thẻ phép, bổ sung con dấu Aether giữa cầu, thanh máu/khiên nối tiếp + hàng huy hiệu trạng thái 3D (`HpBar3D`), hoàn thiện chân dung 3D `Kael`/`Orin`, nghi thức Mở Rương trên nền Thánh điện 3D, Bộ bài 6 cột + biểu đồ Mana 42px, Cấm Chọn 20 tướng không cắt dòng và bóng Đại Thụ/Pháo Đài Hư Không trên bản đồ Chiến dịch (`presentation` `v4`, `meta` `v5`).
  - `v22`: Nâng tổng số shader lên **20** (`stained_glass.gdshader`, `god_ray.gdshader`, `unit_aura_ring.gdshader`; nâng cấp `basalt_cliff.gdshader` vi diện `dFdx`/`dFdy` + phản xạ gầm cầu; chuyển `sword_slash.gdshader`, `shockwave_rune.gdshader`, `energy_beam.gdshader` sang `blend_mix`), dựng Thánh điện Kính Màu Gothic & God-Ray 3D + Thảm Nhung Hoàng Gia & La Bàn Tinh Tú, mở rộng chiến trường với 6 dầm ngang, vòm Viaduct, Tàn tích xa mờ, Cổng Triệu Hồi Cổ Ngữ 3D, rãnh cổ ngữ & cờ Trụ, 5 loại đòn đánh/đạn 3D Bezier đồng bộ `/admin`, hoa văn kim hoàn `CardView`, `VS Intro` và Sông Aether + Cầu Cổ Ngữ trên Bản đồ Chiến dịch (`presentation` `v5`).
  - `v23`: Nâng tổng số shader lên **23** (thêm `arcane_portal.gdshader`, `ground_scorch.gdshader` 5 chế độ vệt cháy dư chấn hồ 18 đối tượng không cấp phát động, và `mana_bar_fill.gdshader` thanh Mana dòng chảy Aether + quá tải `MANA X2`, đồng thời giữ tổng số `OmniLight3D` trên sân đúng **7** đèn dưới ngưỡng 8 đèn của Forward Mobile). Kiến tạo **Cổng Thành Bastion lưới sắt Portcullis + Cổng Xoáy Không Gian + 4 Tháp Canh Góc Bát Giác** và **Lõi Tinh Tú 2 Vòng Gimbal Astrolabe + 3 Vệ Tinh Pha Lê Xoay**; nâng cấp Thánh điện Sảnh/Mở Rương/Kết Quả với **Rương Báu Hoàng Gia 3D mở nắp bản lề chứa 5 thỏi vàng vát cạnh & 4 viên đá quý 8 mặt trên bệ đá-vàng**, **Khiên Nổi Hoàng Gia 3 tầng đá đen-vàng-lam ngọc**, **Cột đá khía & Vòm cuốn Gothic liên tục hiển thị trực tiếp trên màn hình** cùng phép chiếu tia phối cảnh đảm bảo **`0%` khuất cho toàn bộ 5/4 cửa kính màu**; đại tu **Studio Chân dung 3D 20 Tướng theo 5 Nguyên tố** (`portrait_cache.gd` ánh sáng 3 điểm + `card_portrait.gdshader` đệm tối sau đầu và hào quang vòng sao nguyên tố xoá sạch hiện tượng nhạt nền sau tóc sáng); vẽ mới **Minh hoạ Vector 5 lớp 3 mức LOD cho cả 8 Thẻ Phép** (`cc_spell_art.gd`), **Cột đá thành trì vát cạnh 3D & cờ lụa thêu gia huy** (`cc_side_pillars.gd`), ngọc Mana tích luỹ từng phần & khuy đồng thanh máu Lõi (`battle_hud.gd`), đồng thời nâng `presentation` lên `schemaVersion = 6` (+10 khoá mới trên `/admin` và deep-merge an toàn trong `GameData.merge_remote_content`; `1465/1465` test Godot, `207/207` test TypeScript, `12/12` ảnh Metal GPU Visual QA PASS).
  - `v24`: Nâng tổng số shader lên **24** với shader lật khối 3D phối cảnh tia-hộp **`card_flip.gdshader`** (`1.30×` overscan chống cắt mép phối cảnh, quỹ đạo nhấc thẻ lơ lửng, lưng thẻ Khiên Hoàng Gia, gờ cạnh kim loại 3 dải vàng rèn + lõi phẩm chất ở góc `90°`, quét kim tuyến holographic lăng kính chéo, loé sáng đỉnh lật và trả về trạng thái 2D nghỉ sắc nét `0.00px` lệch tỉ lệ) đi kèm **`CardFlipAnimator`** (`SubViewport` `1.35×` chỉ bật trong thời gian lật, tắt `UPDATE_DISABLED` `0` chi phí lúc nghỉ) và phân tách cử chỉ cuộn/chạm/vuốt theo toạ độ toàn cục trên `CardView`. Tích hợp hiệu ứng lật khối 3D & thao tác vuốt chạm trên cả **4 điểm chạm thẻ**: **Mở Rương** (kéo ngón tay ngang lật trực tiếp `0.0 → 1.0`, nổ tia phẩm chất ở `90°` & xoè 3 thẻ tổng kết), **Mulligan** (chia bài lật 3D & vuốt dọc lật nhào trục X đánh dấu `↻ ĐỔI BÀI`), **Chi Tiết Thẻ & Lò Rèn** (chạm/vuốt dọc lật 3D sang **Mặt Sau Cốt Truyện & Bảng Chỉ Số `1★–2★–3★`**, vuốt ngang hoặc bấm `‹ / ›` `46×46px` chuyển thẻ trước/sau), và **Rút/Kéo Thẻ Trong Trận** (lật 3D trên đường bay Bezier từ chồng rút + nghiêng 3D theo vận tốc kéo). Thiết kế lại hoàn toàn màn hình **`DeckBuilder`** theo triết lý **Mobile-First hiện đại, tối giản, không rối mắt**: tiêu đề tĩnh `"BỘ BÀI & LÒ RÈN"` + kẹp safe-area tai thỏ; cột trái gồm **8 chip lọc gộp `>= 44px`** (`TẤT CẢ`, 5 Hệ, `Phép` + chip chu kỳ `⚡ Mọi Mana`) và lưới cuộn động `4/5/6` cột tự thích ứng (`✓ ×N` + chấm bản sao cho thẻ đang mang, xoá bỏ hoàn toàn thanh `0/3` và mũi tên xanh gây hiểu nhầm trên thẻ chưa dùng); khay phải **0 thanh cuộn** gồm bộ chuyển `BỘ 1/2/3` (hỗ trợ vuốt ngang đổi bộ) + nút mở **Ngăn Kéo Chiến Thuật & Đường Cong Mana / Mẫu Meta**, **Lưới Thẻ Đang Mang trực quan 5 cột** (`×N` hoặc ô nét đứt `+ Thiếu N`), **Thanh Cộng Hưởng Chỉ Hiện Tộc/Hệ Đã Kích Hoạt**, **Menu Thao Tác Nhanh Nổi** (`+ THÊM`, **`⇄ THAY` 1 chạm** xoá bỏ điểm nghẽn lỗi `14/14`, `− BỚT`, `⚒ CHI TIẾT`), kéo-thả trang bị/thay thế và vuốt xuống gỡ thẻ. Xây dựng bộ kiểm thử giao diện đa tỷ lệ **`test_ui_custom_qc.gd`** (`1280×720` 16:9, `1560×720` 19.5:9 điện thoại dài, `1152×720` 16:10 máy tính bảng) và nâng `presentation` lên **`schemaVersion = 7`** (+5 khoá `/admin`: `cardFlipSpeed`, `cardFlipPerspective`, `cardFlipFoilIntensity`, `deckGridColumns`, `mobileTouchScale`; `1641/1641` test Godot, `207/207` test TypeScript, `11/11` ảnh Metal GPU Visual QA PASS).
  - `v25`: Hoàn thiện đồng bộ 100% trải nghiệm Mobile-First, đồ hoạ 3D và Web Admin trên toàn bộ các màn hình còn lại: bổ sung shader thứ **25** **`arcane_war_table.gdshader`** (bàn đá huyền thạch chạm vòng tinh tú đồng xoay ngược chiều & thuỷ triều năng lượng lam/đỏ theo lượt Cấm/Chọn ở `Draft`); loại bỏ `OmniLight3D` động tạm thời trong phép Sét (`VfxPool._spawn_lightning_strike` chuyển sang đĩa hào quang cộng tính không đèn) giữ ngân sách đèn động chiến trường **cố định `<= 7`** mọi thời điểm trên Forward Mobile; nâng cấp **Thánh Hoá `2★/3★` theo màu 5 Nguyên tố của tướng** (`mergeAscensionIntensity`), phản hồi đường ray cầu đá & cổng triệu hồi khi vào **`MANA X2` (`120s+`) / Quá Tải (`180s+`, `overtimeEdgeIntensity`)** và vòng cổ ngữ cảnh báo Lõi nguy kịch (`StructureView`); bổ sung **Băng Rôn Bát Giác Hủy Kéo Thẻ Về Khay Tay (`cancelZoneEnabled`)** và **Giữ Lì Xem Chi Tiết Thẻ Chỉ Đọc Trong Trận (`longPressPreviewSec`, `CardTooltip.allow_forge = false`)**; đại tu **`Draft`** (lật thẻ 3D khi khoá Cấm/Chọn, chạm thẻ đã cấm/chọn hoặc ô đội hình để xem Kỹ năng & lật Cốt truyện, thanh đáy ghim cố định không giật khung, lưới `5/6/7` cột tự thích ứng), **`Chiến dịch`** (phân trang & **vuốt ngang chuyển `Chương 1 ↔ Chương 2`**, ghim tab Độ khó `>= 44px` & nút `"XUẤT TRẬN"` `>= 52px` ngoài vùng cuộn, 9 thẻ mini đội hình địch `54×70` tương tác lật 3D & chạm xem chi tiết), **`Kết quả`** (**Bục Vinh Danh Bát Giác 3 Tầng + Vương Miện 3D** khi thắng / ánh trăng lam-thép trang nghiêm khi thua, thẻ MVP 3D góc trái dưới không che tướng, 3 thanh đối chiếu chỉ số song phương gọn sắc), **`Cài đặt 2 cột`** (`880×504` dư `> 180px` khoảng thở dọc ở `720p`) và **toàn bộ 7 hộp thoại + 2 ngăn kéo bên ở `Sảnh`** (thẻ gói vật phẩm ngang `196×114` kèm lật 3D thẻ ưu đãi trong Cửa hàng, vuốt ngang đổi tab Nhiệm vụ, vuốt ngang đóng ngăn kéo Bang hội/Sự kiện). Chuẩn hoá nghiêm ngặt **100% nút tương tác `>= 44px`** (`ThemeFactory.make_close_button`, `CcHeaderBar`, `BattleHud`, `Lobby`, `Draft`, `Campaign`, `Result`, `SettingsPopup`), mở rộng `test_ui_custom_qc.gd` quét tự động cả **8 màn hình & 9 hộp thoại ở 3 tỷ lệ khung hình**, và nâng `presentation` lên **`schemaVersion = 8`** (+13 khoá mới trên `/admin`; `1917/1917` test Godot, `207/207` test TypeScript, `12/12` ảnh Metal GPU Visual QA PASS).
  - `v26`: Nâng cấp toàn diện Âm thanh thích ứng & DSP an toàn, Khí hậu 4 pha & 2 Shader 3D mới (**27 shader**), Cảm giác giao tranh & Hiệu năng vòng lặp nóng 20 Hz, kèm bộ benchmark khung hình lặp lại:
    - **Âm thanh DSP & Thích Ứng 4 Mức (`default_bus_layout.tres`, `audio_bus.gd`):** Gắn `AudioEffectLimiter` (`-0.8 dB`) trên `Master`, `AudioEffectCompressor` trên `SFX` và `AudioEffectLowPassFilter` (`set_bgm_muffled`) trên `BGM` (làm dịu nhạc nền khi tạm dừng trận/replay); sửa lỗi tranh chấp tween `duck_bgm()` vs `set_bgm_intensity()`; bổ sung tầng nhạc nền thứ 4 **`core_danger`** (level 3) khi Lõi còn `<= coreDangerHpRatio`, điều chỉnh cường độ bằng **`audio.adaptiveBgmIntensity`**; tập trung hoá cooldown từng cue (`_cue_last_ms`), giới hạn `max_same = 2` giọng trùng và ưu tiên chiếm kênh thông minh (`priority 3` bất khả xâm phạm); bổ sung 8 SFX thủ tục mới (`stone_crumble`, `core_shatter`, `shield_block`, `shield_gain`, `pulse_wave`, `card_pickup`, `card_cancel`, `merge_2_chime`) và khử sạch trùng lặp chéo `pulse_wave` / `core_shatter` / `banner_horn` / `big_burst`.
    - **Chuyển Cảnh Điện Ảnh, Boot & VS Intro (`router.gd`, `boot.gd`, `cc_vs_intro.gd`, `mulligan.gd`):** Sửa lỗi thiếu `clip_contents = true` trên hai cánh cửa `Router` (xoá sạch tràn huy hiệu `68px`), thêm màn hoàng hôn + vệt sáng đường ghép, hàng đợi `_pending_route` và chỉnh thời lượng qua `combatUi.sceneTransitionSec`; bổ sung đôi vòng tinh bàn vàng xoay ngược chiều + tàn lửa trôi & đinh tán góc cho `Boot`; nâng cấp 6 khung tướng `CcVsIntro` thành 6 `CardView` lật 3D tuần tự kèm `CcManaCrystal`, tia sét sống, cường độ `juice.vsIntroSlamScale` và áp dụng đồng nhất cho cả PvP Mulligan.
    - **Shader #26 & #27, Khí Hậu 4 Pha & Combat Juice (`abyss_mist.gdshader`, `unit_dissolve.gdshader`, `arena_builder.gd`, `battle_scene.gd`, `hero_model.gd`, `unit_view.gd`, `structure_view.gd`, `vfx_pool.gd`, `hp_bar_3d.gd`):** Dựng 2 màn sương nhiệt FBM ven vực (`abyss_mist.gdshader`, ngoài hoàn toàn 3 làn cầu) + 2 màn tàn lửa vực (`CPUParticles3D`, **0 đèn `OmniLight3D` mới**, giữ nguyên `7/7`), cờ thành trì đung đưa + lửa đuốc lập lòe `±7.8%`, chuyển sắc khí hậu **4 pha** (`opening → clash → double → overtime`) trên `WorldEnvironment` / `Sun` / `SkyRimLight` / dung nham / sương vực (`phaseAtmosphereShift`); thay hiệu ứng tụt sàn khi tướng chết bằng tan biến tro tàn 3D theo màu Nguyên tố (`unit_dissolve.gdshader`, `unitDissolveDuration` / `unitDissolveEdgeGlow`); bổ sung giật lùi theo hướng đòn, phản hồi nhận/chặn khiên (`+N 🛡` / `⬡ -N`), sụp đổ Trụ/Lõi 4 giai đoạn kèm hố dung nham bốc khói (`molten_crater.gdshader`, `collapseVfxScale`), sửa lỗi đọc sai `juice.coreDangerHpRatio`, dựng **Xung Cộng Hưởng Lõi 3D** quét dọc làn (`pulse_wave`) và tách riêng `_callout_pool` (10) khỏi `_num_pool` (48) để sát thương theo thời gian không bao giờ cướp suất hô chiêu.
    - **Tối Ưu Vòng Lặp Nóng 20 Hz, Battle HUD Chiến Thuật & Benchmark (`battle_controller.gd`, `camera_rig.gd`, `battle_hud.gd`, `card_drag.gd`, `bench_frame_stats.gd`, `test_ui_custom_qc.gd`):** Chuyển `_update_formation_layout` sang đúng nhịp 20 Hz kèm nội suy `alpha` trong `sync_views()`, phát `state_changed` theo sự kiện, tái sử dụng mảng/dict tạm, bộ nhớ đệm `StyleBoxFlat` trụ & màu/mesh dùng chung cho `HpBar3D` và tạo lười hiệu ứng CC/khiên; làm mới nút Chat góc trái dưới thành bát giác vát cạnh dark-fantasy đồng nhất (`56×56`, xử lý triệt để P2 v25), thêm **Thanh Tiến Trình Pha Mana (`_phase_track`)** đọc trực tiếp `pacing.phases`, vòng hào quang + la bàn cổ ngữ khi **Cộng Hưởng Lõi `100%`**, thanh **Replay Bar có `⏸/▶` + thanh thời gian** (ẩn nút `_speed_btn` trên đỉnh), và nút **Camera Zoom/Recenter (`_cam_btn`, `CameraRig.step_zoom()`)**. Nâng `presentation` lên **`schemaVersion = 9`** (+8 khoá mới) + `audio.adaptiveBgmIntensity`; xây dựng benchmark chuẩn **`res://tests/bench_frame_stats.gd -- --frames=240 --units=34`** (`total_avg_ms = 6.84 ms`, `total_p95_ms = 9.18 ms`, `formation_p95_ms = 0.16 ms`, `hud_p95_ms = 0.37 ms`, `orphans = 0`; **2.063/2.063** test Godot + Live PvP, **207/207** test TypeScript, **9/9** ảnh Metal GPU Visual QA PASS, xuất `macOS` `.app` + `iOS` `.pck` `SMOKE_EXIT=0`).

