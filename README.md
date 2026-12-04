# Kora War

[Issues](https://github.com/huyplay/Kora-War/issues) · [QA thủ công và Codex/Gemini](docs/TEAM-WORKFLOW.md). Theo quyết định mới nhất, Codex tự QA và merge main; CI/CD tự động đã tắt. GitHub Pages đã cấu hình nhưng chưa có bản demo được phát hành.

Game chiến thuật thẻ 3D với luyện tập AI và phòng PvP 1v1, kết hợp nhịp thả thẻ 3 đường kiểu Castle Crush với nâng sao `1★→2★→3★` & cộng hưởng Tộc/Hệ kiểu TFT và kỹ năng tướng MOBA. Đây là **ruleset và thế giới riêng (Elyndra / Aetherfall)**.

## Bản dựng Mobile 3D Gốc — Godot 4.7.2 (`godot/`)

Dự án hiện có **bản dựng game mobile 3D thực thụ trên Godot Engine 4.7.2** (`mobile` Forward Mobile renderer, mục tiêu macOS & iOS qua Xcode) nằm tại [`godot/`](godot/README.md):

- **Luồng hoàn chỉnh:** `Boot` nạp đa luồng → `Sảnh 3D` (3 tướng trên bệ đá) → `Xây dựng bộ bài` (20 tướng + 8 phép) → `Đấu Draft Cấm/Chọn vs AI` → `Đổi bài đầu trận (Mulligan)` → `Chiến trường 3D thời gian thực` (kéo thả thẻ 3D, nâng sao 1★→2★→3★, cộng hưởng 2/4/6, hồ VFX, rung chấn trauma + hit-stop, bus âm thanh `Master/SFX/BGM/Voice`) → `Kết quả MVP` & `Cài đặt`.
- **Tất định tuyệt đối (Bit-Exact Parity):** Lõi `godot/scripts/core/` chạy cố định 20 Hz thuần `RefCounted`, vượt qua **1.019 kiểm thử headless** và khớp chính xác từng tick, RNG, máu lõi và sự kiện với lõi TypeScript trên cả 6 seed trận chuẩn & Draft.
- **Hiệu năng & Đóng gói:** Đạt trung bình **109,4 FPS** ở tải 35 đơn vị 3D hoạt ảnh đồng thời trên Apple M4 (`Metal 4.0 Forward Mobile`); biên dịch sẵn `godot/build/macos/KoraWar.app` và `godot/build/ios/KoraWar.xcodeproj`.
- Xem hướng dẫn chạy & đóng gói tại [`godot/README.md`](godot/README.md) và bộ tài liệu kiến trúc tại [`docs/godot/VERTICAL-SLICE.md`](docs/godot/VERTICAL-SLICE.md), [`docs/godot/ARCHITECTURE.md`](docs/godot/ARCHITECTURE.md), [`docs/godot/ART-BIBLE.md`](docs/godot/ART-BIBLE.md), [`docs/godot/UX-SPEC.md`](docs/godot/UX-SPEC.md), [`docs/godot/PERF.md`](docs/godot/PERF.md).

## Chạy thử Bản Web / Server Dự phòng (TypeScript + Three.js)

Yêu cầu Node.js 24 LTS, trình duyệt hỗ trợ WebGL2.

```sh
npm ci
npm run dev
```

Mở URL Vite in ra, mặc định `http://127.0.0.1:5173/`.

Để chạy đầy đủ database, dashboard và economy:

```sh
npm run assets:import
npm run start
```

Game: `http://127.0.0.1:8787/` · Dashboard: `http://127.0.0.1:8787/admin`. Lần đầu tạo mật khẩu admin trong `.data/admin-setup.txt`. Xem [hướng dẫn admin/database](docs/ADMIN.md) và [pipeline asset](assets/README.md). Khi phát triển, chạy `npm run server` và `npm run dev` ở hai terminal; Vite proxy `/api` sang backend.

```sh
npm test
npm run check
npm run build
npm run preview
```

`dist/` chứa frontend game và admin; backend Node phục vụ API, upload và SQLite. Không mở trực tiếp bằng `file://`. Bản static không có API vẫn chạy luyện tập tactical với asset thủ tục; PvP và economy cần backend. Google Fonts có fallback font hệ thống. Asset đã nhập được phục vụ cục bộ; chỉ pipeline import cần kết nối nguồn CDN.

## Đã triển khai

- **Arena v2 (TFT × Liên Quân trên nền Castle Crush):** Xem chi tiết phân tích và thiết kế tại [Arena v2](docs/ARENA-V2.md).
  - **20 tướng gốc Elyndra** (4 tướng/tộc, 4 tướng/hệ) kèm 20 model 3D rigged từ Khada CDN và 8 phép.
  - **Nâng sao 1★ → 2★ → 3★:** Gộp tự động 3 bản cùng tướng trên sân (HP/ATK ×1/1,8/3,24, kỹ năng ×1/1,5/2,25) kèm VFX gộp sao và vạch sao trên thanh máu.
  - **Liên kết tộc/hệ 2 / 4 / 6 trên sân:** Tính động theo quân đang sống mỗi tick, hiển thị trên HUD trái.
  - **Ban/Pick Competitive Draft:** Chế độ **Arena v2 · Draft vs AI**, **PvP · Ban/Pick**, và **Đấu Xếp Hạng** (cấm 2 tướng ẩn, chọn luân phiên 5 tướng theo thứ tự đối kháng).
  - **Tài khoản, Matchmaking & Xếp hạng:** Đăng ký/đăng nhập bảo mật scrypt, tìm trận xếp hạng theo MMR, Elo (Đồng → Cao Thủ) và bảng xếp hạng Top 50.
  - **Hạ tầng triển khai Internet:** Đóng gói Docker + Caddy HTTPS reverse proxy, cấu hình qua `KORA_HOST` và `KORA_PUBLIC_ORIGIN`; xem [hướng dẫn triển khai](docs/DEPLOY.md).
- Sân đá PBR ba đường (tích hợp bộ texture PBR và mobile HUD từ nhánh Gemini), camera nghiêng và zoom 1–1,85×; cờ vải chuyển động, đuốc/tàn lửa, ba trụ mỗi bên và hai lõi 1.500 HP.
- Chế độ **Luyện tập (cổ điển)** (`cycle-v1`) vẫn giữ nguyên deck **14 thẻ khác nhau** từ catalog tướng và 8 phép.
- Tay **6 thẻ**, mở đầu ít nhất 4 tướng + 1 phép, được đổi tối đa 2 thẻ. Dùng thẻ rút thẻ kế tiếp vào cùng ô; hết chồng rút chỉ xáo các thẻ đã dùng, giữ các thẻ đang cầm.
- Tám phép: Gió/Lửa/Sét/Băng và Hồi Sinh Lực/Khiên Aether/Suy Yếu/Gia Tốc. Băng đóng băng di chuyển/đánh/kỹ năng 2 giây; Nyx ưu tiên áp sát hậu tuyến đánh xa. Mana chung, hồi chiêu riêng, vùng cảnh báo và hiệu ứng theo fixed tick; bắt đầu 4/10.
- Phòng PvP có mã mời, chỉ số chuẩn hóa, server quyết định trận; reconnect cùng profile trong 30 giây, đầu hàng và kết quả.
- Gọi quân bằng kéo thả, chọn thẻ rồi chạm sân, hoặc nút/phím chiến tuyến; mana có chi phí và hồi phục.
- Tự tiến quân, tìm mục tiêu, đánh cận/xa, kỹ năng riêng, lá chắn, hồi máu, làm chậm, choáng, sát thương vùng.
- Synergy kích hoạt từ deck; kỹ năng chủ động Cộng Hưởng Lõi hồi máu đồng minh/gây sát thương địch theo lane.
- AI tuân thủ cùng mana/deck/validation; ba nhịp quyết định cho Khám phá/Tiêu chuẩn/Thử thách.
- Mở đầu cốt truyện, hướng dẫn ba bước, nhiệm vụ chiếm lõi, thắng/thua, thống kê, chơi lại và đổi đội hình.
- Luyện tập tạm dừng khi chuyển tab; PvP tiếp tục trên server, SFX WAV/Ogg với mixer và âm thanh dự phòng, high/low graphics và tự hạ chất lượng khi FPS thấp kéo dài.
- Giao diện ngang dành cho mobile, sáu thẻ luôn hiện, HUD gọn, kéo/vuốt thẻ để thả quân; yêu cầu xoay khi màn hình dọc; chỉ pause luyện tập.
- Module vật lý lane, asset registry, prefab tướng, animation theo trạng thái và sprite VFX dùng pool; quản lý vòng đời tài nguyên tập trung.
- Phản hồi giao chiến: bóng mềm tiếp đất, thanh máu có nền/vệt tụt, nháy trúng đòn và số HP thay đổi; trụ sụp dần với mảnh vỡ. Số hồi nhỏ được gộp để giảm rối mắt.
- 10 model rigged từ Khada, trụ/lõi nhập ngoài, clip animation có ánh xạ, map prop và sprite CommunityDragon; bản mobile bỏ dữ liệu animation không dùng.
- Content Studio: upload/preview/ẩn/khôi phục asset, sửa chỉ số và chuỗi kỹ năng, map/VFX/economy, ví người chơi, lưu nháp/phát hành/khôi phục revision.
- [Gameplay từ database](docs/GAMEPLAY-CONFIG.md): admin cấu hình deck/tay bài/phép/synergy/AI/mana/combat/PvP/bộ sưu tập; trận khóa content revision, giữ nguyên các mặc định đã chốt.
- [18 module rule](docs/RULE-MODULES.md) có schema/data version, dữ liệu draft/published và history riêng trong database (gồm module `arena` mới); API admin sửa module, pipeline combat tách theo system.
- [Đội hình hiển thị và chat nhanh](docs/BATTLE-PRESENTATION.md): 17 module gồm presentation/communication, packing model, câu/emoji/mute, art reaction qua asset service.
- [8 reaction art của Gemini](docs/REACTION-ART-QA.md): ảnh trong suốt, manifest/checksum và tool nhập/gán database; Codex QA/tích hợp, admin tiếp tục điều chỉnh ảnh.
- Ví vàng, mảnh thẻ, rương, cửa hàng và nâng cấp lưu SQLite; server mô phỏng lại command log để xác minh thưởng trận.
- F3: FPS/frame p95/simulation time/draw calls/triangles/units; debug mana, auto-play, 2×/4×, thử kết quả và xuất JSON trạng thái. Debug không cộng chiến thắng.

## Ổn định MVP ngày 13/10/2026

- Lửa giữ đúng 60 tick / 135 sát thương trong 3 giây, kể cả khi thời điểm cast làm số thực lệch tại biên hết hạn.
- Tactical giữ mức slow mạnh nhất còn hiệu lực, với thời hạn riêng; khi hết hiệu ứng mạnh sẽ dùng hiệu ứng yếu còn thời gian. Legacy/replay cũ và golden hash giữ nguyên.
- PvP thử lại lệnh mất phản hồi bằng cùng ID, giữ mã khi mạng tạm mất, tra phòng hiện hành khi mã cũ hết hạn và hủy request khi rời phiên.
- Phòng xử lý timeout theo thứ tự thời gian, dừng combat tại deadline và thu hồi sức chứa theo TTL thực tế. Content/loadout/state trả về là bản sao.
- Preview phép khớp bán kính/màu của thẻ; phản hồi lệnh chậm giữ lựa chọn thẻ mới của người chơi.
- Chặn lệnh mới khi đang rời phòng; nút lane và thông báo reconnect không che sân trên màn hình nhỏ.

`npm run check` kiểm tra kiến trúc, TypeScript server/client, regression và production build Vite. Kết quả đợt deck 14 thẻ được ghi tại [QA deck và combat](docs/CARD-DECK-QA.md). Bundle Three.js còn cảnh báo vượt 500 kB; chưa có benchmark điện thoại thật hoặc kiểm thử WAN. Chi tiết tại [phân tích project](docs/PROJECT-REVIEW.md), [QA đồ họa](docs/VISUAL-QA.md) và [quyết định gameplay](docs/DECISIONS.md).

## Điều khiển

| Thao tác | Chuột/cảm ứng | Phím |
|---|---|---|
| Chọn tướng / phép | Chạm thẻ đang cầm | 1–6 theo ô trên tay |
| Dùng phép | Kéo/chạm vị trí trên lane bất kỳ | W/E/R: tâm lane |
| Gọi quân | Kéo thẻ vào vùng bên trái, hoặc chọn thẻ rồi chạm | W/E/R: trên/giữa/dưới |
| Cộng hưởng | Nhấn nút khi đạt 100%, rồi chọn đường | Q rồi W/E/R |
| Hủy chọn | Nút Hủy chọn | Esc |
| Menu trận | Nút cạnh đồng hồ; PvP có đầu hàng | Esc khi chưa chọn thẻ |
| Hiệu năng/debug | Thanh dưới bên phải | F3 |

## Kiến trúc

- `src/data/`: tướng, hệ/tộc, cấu hình kỹ năng, luật chung, map và cốt truyện Aetherfall.
- `src/core/`: Battle và các hệ thống mana, triển khai, kỹ năng, đánh, trụ, kết quả, AI; không phụ thuộc DOM/Three.js.
- `src/rendering/`: Three.js, môi trường, mô hình, batching, animation, raycast và tài nguyên GPU.
- `src/ui/`: các màn hình truyện, đội hình, cài đặt, pause, kết quả và thành phần chung.
- `src/app/`: điều phối phiên chơi, input/HUD/debug và fixed-step runner 20 Hz.
- `src/services/`: lưu game có kiểm tra dữ liệu và âm thanh Web Audio.
- `src/engine/`: lifetime, asset registry, object pool và nhận diện gesture; không quyết định luật chiến đấu.
- `server/`: HTTP API, SQLite, auth admin, asset ingestion và giao dịch economy.
- `src/admin/`: Content Studio và preview 3D.
- `tests/`: mô phỏng AI, đối chiếu bốn seed với bản gốc trước refactor, biên tick phép/slow/freeze, invariants deck/rút/đổi bài, replay thưởng, preview và phục hồi/vòng đời phòng PvP.
- [Audio/texture/prop](assets/media/README.md): nguồn, giấy phép, tải và nhập thư viện. Studio điều chỉnh mixer, âm thanh theo tướng, texture và map props.
- [ASP.NET Core / PostgreSQL](docs/BACKEND-MIGRATION.md): service asset, đồng bộ có retry, storage local/R2 và lộ trình chuyển dữ liệu. Ví/trận vẫn ghi SQLite; chưa bật R2/CDN.
- [Module engine](docs/ENGINE.md), [quy ước asset](assets/README.md), [mobile UX](docs/MOBILE-UX.md), [kết quả QA](docs/06-implementation/qa.md).
- [Kiến trúc và điểm mở rộng](docs/ARCHITECTURE.md), [hướng dẫn bảo trì](docs/DEVELOPMENT.md), [các quyết định đã chốt](docs/DECISIONS.md).
- [Ghi chú triển khai](docs/06-implementation/aetherfall-v0.1.md): luật chính xác và giới hạn.
- [Hồ sơ nghiên cứu Castle Crush trước đó](docs/README.md): tài liệu tham khảo lịch sử, không phải cam kết parity của Aetherfall.

PvP, hàng chờ xếp hạng và phòng mời hiện chạy trong bộ nhớ một Node process; restart server làm mất phòng đang diễn ra (tài khoản, MMR và ví được lưu bền vững trong SQLite). Các phần chưa hoàn tất kiểm chứng: QA trình duyệt trực quan (do Chrome DevTools remote debugging không khả dụng trong môi trường build), `docker build` trên máy có Docker daemon bật, và triển khai thực tế lên VPS/WAN. Số FPS trong inspector là số đo runtime, không phải cam kết 60 FPS trên mọi máy.

## Chơi PvP, Draft và Xếp hạng

Chạy `npm run start`, mở game ở hai trình duyệt/profile khác nhau để có hai cookie người chơi. Có thể tạo phòng **Arena v2 · Ban/Pick** hoặc **Cổ điển**, hay đăng nhập tài khoản để bấm **Xếp hạng → Tìm trận xếp hạng**. Trong pha Ban/Pick, mỗi bên cấm 2 tướng rồi luân phiên chọn 5 tướng để tạo deck 14 thẻ tự động; sau đó chốt bài mở đầu (tối đa 2 thẻ đổi). Cả hai luôn thấy đội mình bên trái, chỉ thấy lưng bài đối thủ. Trận không tạm dừng khi ẩn tab. Để triển khai qua Internet/HTTPS, xem [docs/DEPLOY.md](docs/DEPLOY.md).

Cấp thẻ trong kho là cấp sưu tập; trận tactical dùng chỉ số chuẩn hóa. [Phân tích toàn project và đối chiếu thiết kế](docs/PROJECT-REVIEW.md), [quyết định MVP](docs/DECISIONS.md), [thiết kế nguồn](Game_desgin.md).
