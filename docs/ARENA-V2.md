# Kora War → Arena v2: Phân tích toàn diện & Kiến trúc nâng cấp

Ngày lập: 04/12/2026  
Nhánh làm việc: `arena-v2` (hợp nhất từ `main` @ `3226e55`, `gemini/4-arena-art` @ `78ec76e`, `gemini/5-hud-polish` @ `0b26b0f`).

---

## 1. Phân tích hiện trạng toàn dự án

Kora War hiện là một bản game chiến thuật thẻ bài 3D chơi được trên trình duyệt (Three.js 0.180 + TypeScript + Vite), chạy mô phỏng fixed-tick 20 Hz xác định trên cả client luyện tập và server PvP Node 24 (`node:sqlite`), kèm ASP.NET Core Asset API (`backend/KoraWar.AssetApi`) dùng cho lưu trữ/đồng bộ asset. Trước khi nâng cấp Arena v2, `npm run check` vượt qua 164/164 test và kiểm tra ranh giới kiến trúc.

### Bảng phân tích các phân hệ

| Phân hệ | Vai trò hiện tại | Hiện trạng & Giới hạn trước Arena v2 | Nâng cấp trong Arena v2 |
|---|---|---|---|
| `src/data/` | Catalog tướng, phép, tộc/hệ, luật, schema `GameplayConfig`, `rule-modules` | Có 10 tướng (2/tộc, 2/hệ), 8 phép, `cycle-v1` deck 14 lá không trùng, synergy chỉ 1 ngưỡng theo deck | Thêm 10 tướng mới (đạt 20 tướng: 4/tộc, 4/hệ), thêm `ArenaConfig`, `tiers` 2/4/6, `heroCopies: 3`, rule module `arena` |
| `src/core/` | `Battle.ts`, `cycle-battle.ts`, `tactical.ts`, `systems/*`, `ai/*`, `online-state.ts` | Không có nâng sao, synergy cố định lúc khởi tạo từ deck, không có Ban/Pick draft, AI chưa ưu tiên gộp sao | Thêm `arenaBattle()`, nâng sao 1★→2★→3★ khi đủ 3 bản trên sân, `synergy` pipeline theo đơn vị sống, `Draft` core + AI draft |
| `src/rendering/` | `World.ts`, `hero-model.ts`, `model-library.ts`, `terrain-style.ts`, `vfx/*` | Chưa hiển thị sao trên thanh máu, chưa có scale theo sao hay VFX merge; textures Gemini nằm ở `public/design/arena/` chưa gắn trực tiếp | Hiển thị ★/★★/★★★ theo cấp sao, scale 1/1.15/1.3, tia sáng + burst VFX cho event `merge`, gắn texture arena PBR khi khởi tạo |
| `src/ui/` & `src/app/` | Sảnh, deck builder (`openRoster`), HUD chiến đấu, `quick-chat.ts`, `bootstrap.ts` | Deck builder chỉ toggle có/không (1 bản/thẻ), chưa có màn Ban/Pick, bảng trait đọc từ deck, chưa có đăng nhập/ranked; `gemini-hud.css` chưa import | Deck builder cho phép 1–3 bản tướng, màn `draft.ts`, bảng trait 2/4/6 live bên trái, modal tài khoản + bảng xếp hạng, import `gemini-hud.css` |
| `src/services/` | `save-store.ts`, `game-session.ts`, `pvp-session.ts`, `api.ts`, `audio.ts` | Save chưa lưu riêng deck `arena-v2`, PvP chỉ có phòng mời custom không draft/ranked | Thêm deck arena trong save (migrate an toàn), client API cho draft/account/ranked/matchmaking |
| `server/` | `http.ts`, `pvp.ts`, `database.ts`, `game-service.ts`, `index.ts` | Cookie khách `kw_player` gắn thiết bị, PvP 1 process phòng mời, chưa có tài khoản, Elo/ranked hay matchmaking; listen cứng `127.0.0.1` | Thêm bảng `accounts`, `ratings`, `ranked_results`; `MatchmakingQueue`; PvP mode `draft`/`ranked`; replay `arena-v2`; `KORA_HOST` & `KORA_PUBLIC_ORIGIN` |
| `assets/` & `tools/` | `assets/riot/manifest.json`, `import-riot-assets.ts`, `compact-glb.ts` | 10 model LoL/Khada; `.data/` chưa import ở workspace sạch nên fallback sang model thủ tục | Mở rộng `manifest.json` lên 20 model (kiểm tra CDN 200), import + compact tạo `import-report.json` 20 mục |
| `src/admin/` | Content Studio (`gameplay-editor.ts`, `views.ts`, preview 3D) | Chỉnh sửa rule modules `cycle-v1`, chưa có form cho `arena` | Bổ sung mục cấu hình Arena v2 (nâng sao, tiers 2/4/6, draft, AI merge) qua validator chung |

---

## 2. Khoảng cách so với mục tiêu "TFT + Liên Quân trên nền Castle Crush"

1. **Nền Castle Crush (đã mạnh):** 3 lane đối xứng, thả quân bằng mana dùng chung, trụ phòng thủ + nhà chính 1.500 HP, thẻ xoay vòng rút tuần tự, phép thuật có vùng cảnh báo.
2. **Chất TFT (còn thiếu trước Arena v2):**
   - Trước đây chỉ có 10 tướng và synergy tính theo danh sách deck, nên đội hình thực chiến trên sân không thay đổi ngưỡng kích hoạt khi tướng sống/chết.
   - Không có cơ chế **nâng sao (gộp 3 bản giống nhau → 2★/3★)** — linh hồn tạo cao trào lật kèo và quản lý bản sao trong deck của TFT.
3. **Chất Liên Quân Mobile (còn thiếu trước Arena v2):**
   - Thiếu giai đoạn **Ban/Pick (Competitive Draft)** để cấm tướng khắc chế và chọn đội hình chiến thuật đối kháng trước khi vào trận.
   - Thiếu **tài khoản định danh, đấu xếp hạng (Elo + bậc rank Đồng → Cao Thủ) và matchmaking**.
4. **Sẵn sàng Production trên Internet:**
   - Thiếu cấu hình bind host/origin qua biến môi trường, Dockerfile, Docker Compose + HTTPS reverse proxy (Caddy) và tài liệu vận hành backup SQLite.

---

## 3. Rủi ro bản quyền & biện pháp kiểm soát

- **Model 3D Riot/TFT/Khada:** Chủ sở hữu dự án xác nhận ngày 04/12/2026 nắm giữ quyền sử dụng thương mại các model Riot/TFT cho Kora War (thông tin do chủ dự án cung cấp, chưa xác minh độc lập). Toàn bộ nguồn gốc và tuyên bố được ghi rõ trong `assets/riot/manifest.json`.
- **Liên Quân Mobile (Tencent/Garena) & Castle Crush (Wildlife Studios):** Chỉ lấy cảm hứng thiết kế cơ chế (3 lane, Ban/Pick, bậc rank); tuyệt đối **không** sử dụng model, icon, âm thanh hay tên nhân vật/lore của Liên Quân hoặc Castle Crush. Toàn bộ 20 tướng sử dụng danh tính gốc của thế giới Elyndra / Aetherfall.
- **Asset tự tạo & miễn phí:** Bộ texture PBR sân đấu (`assets/design/arena/`) và HUD (`assets/design/hud/`) từ hai nhánh Gemini nằm trong repo kèm manifest SHA-256. Decoder Basis Universal tuân theo giấy phép Apache 2.0.
- **Bảo vệ tương thích:** Mọi golden fixture (`tests/fixtures/three-baseline.json`) và ruleset cũ (`legacy`, `tactical-v1`, `cycle-v1`) được cô lập hoàn toàn để không sai lệch replay lịch sử.

---

## 4. Kiến trúc Arena v2 (`ruleset: 'arena-v2'`)

### 4.1. Cấu hình `GameplayConfig.arena`
- **Deck 14 thẻ linh hoạt:** Tối đa `heroCopies: 3` bản cho mỗi tướng, `spellCopies: 1` cho mỗi phép; tối thiểu 4 tướng và 1 phép.
- **Nâng sao (Star Merge):** Khi thả tướng cùng `heroId` mà trên sân đã có ít nhất 2 đơn vị sống cùng cấp sao (bắt đầu từ 1★), 2 đơn vị cũ nhất (ID nhỏ nhất) biến mất và phát event `merge`, đơn vị mới xuất hiện tại điểm thả ở cấp 2★ (và tiếp tục dây chuyền lên tối đa 3★ nếu có đủ 2 đơn vị 2★).
  - Hệ số chỉ số: HP `[1, 1.8, 3.24]`, ATK `[1, 1.8, 3.24]`, Kỹ năng `[1, 1.5, 2.25]`.
- **Synergy trên sân (`synergyMode: 'field'`):** Module pipeline `synergy` chạy ngay trước `units` mỗi tick, đếm đơn vị đang sống (`hp > 0`) theo từng tộc/hệ (mỗi đơn vị tính 1, không nhân sao) và áp dụng mốc cao nhất đạt được (`2 / 4 / 6`) với các hiệu ứng từ `arena.tiers`.

### 4.2. Đội hình 20 tướng (4 tướng / tộc, 4 tướng / hệ)
- Bổ sung 10 tướng mới thuộc Elyndra (`seren`, `ezran`, `faelynn`, `kira`, `zhar`, `vael`, `isolde`, `bjorn`, `zephyr`, `lumi`), kết hợp với 10 tướng ban đầu để mỗi trong 5 tộc (`dawn`, `grove`, `void`, `frost`, `storm`) và 5 hệ (`vanguard`, `ranger`, `mage`, `guardian`, `support`) đều có đủ 4 tướng hỗ trợ đạt mốc 2/4/6.

### 4.3. Ban/Pick Competitive Draft (`src/core/draft.ts`)
- **Pha Ban:** Mỗi bên chọn tối đa 2 tướng cấm (ẩn với đối thủ cho tới khi cả hai nộp hoặc hết 20s).
- **Pha Pick:** 10 lượt chọn luân phiên theo thứ tự `[0, 1, 1, 0, 0, 1, 1, 0, 0, 1]` (mỗi bên 5 tướng, không trùng tướng đã bị ban hoặc đã chọn, mỗi lượt 20s hoặc auto-pick bằng heuristic).
- **Tạo Deck:** Mỗi tướng đã chọn sinh `copiesPerPick: 2` bản (10 lá tướng) + 4 phép từ bộ phép ưu tiên của người chơi (hoặc mặc định `wind, fire, heal, shield`).

### 4.4. Tài khoản, Matchmaking & Xếp hạng
- Tài khoản `accounts` (scrypt 64-byte + `timingSafeEqual`) liên kết với `players`, giới hạn tốc độ đăng nhập 5 lần/phút/IP.
- Bảng `ratings` (Season 1, mặc định 1000 MMR) và `ranked_results` (ghi nhận idempotent theo mã phòng). Elo `K=40` cho 10 trận đầu, sau đó `K=32`.
- 7 bậc rank: Đồng (<1100), Bạc (<1200), Vàng (<1350), Bạch Kim (<1500), Kim Cương (<1650), Tinh Anh (<1800), Cao Thủ (≥1800).
- `MatchmakingQueue`: Mở rộng cửa sổ ghép cặp theo thời gian chờ `100 + 50 × floor(waited / 10)` tối đa 500 MMR.

### 4.5. Triển khai Production
- `server/index.ts` hỗ trợ `KORA_HOST` và `KORA_PUBLIC_ORIGIN`, cookie `Secure` khi `KORA_SECURE_COOKIE=1`.
- Đóng gói Docker (`Dockerfile`, `.dockerignore`) + Caddy HTTPS reverse proxy (`deploy/docker-compose.yml`, `deploy/Caddyfile`) + hướng dẫn vận hành tại `docs/DEPLOY.md`.

---

## 5. QA còn thiếu

- **Kiểm tra trình duyệt trực quan (`844×390` và `1536×720`):** Chưa thực hiện được ảnh chụp màn hình và kiểm tra WebGL2/UI trực quan do Chrome chưa chạy với remote debugging (`chrome://inspect/#remote-debugging` / `DevToolsActivePort` không khả dụng). Người dùng có thể bật remote debugging trên Chrome để chạy QA trực quan các màn Draft vs AI, đơn vị 2★/3★, và bảng tộc/hệ 2/4/6 sau khi hoàn tất.

