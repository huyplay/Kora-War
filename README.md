# ⚔️ Kora War — Chiến Trường Thẻ Bài 3D Mobile (Elyndra / Aetherfall)

<p align="center">
  <img src="docs/media/gameplay-demo.gif" alt="Kora War Live 3D Gameplay Demo trên Metal GPU" width="820" />
</p>

<p align="center">
  <strong>Godot 4.7.2 Forward Mobile 3D</strong> · <strong>25 Procedural Shaders</strong> · <strong>Bit-Exact 20 Hz Parity (Godot ↔ TypeScript)</strong> · <strong>1.945 Godot Tests &amp; 207 TS Tests</strong> · <strong>Web Admin Content Studio</strong>
</p>

<p align="center">
  <a href="#-nguồn-asset-tham-khảo-từ-tft">Nguồn Asset (TFT)</a> •
  <a href="#-cảm-hứng-lối-chơi-castle-crush--đấu-trường-chân-lý-tft--liên-quân-mobile">Cảm hứng Lối chơi</a> •
  <a href="#-hình-ảnh-đặc-sắc-trong-game-metal-gpu">Thư viện Hình ảnh</a> •
  <a href="#-công-nghệ-đồ-hoạ--web-admin-studio">Đồ hoạ &amp; Admin</a> •
  <a href="#-cài-đặt--chạy-thử">Cài đặt &amp; Chạy thử</a>
</p>

> [!IMPORTANT]
> **Tuyên bố Nguồn Asset Tham Khảo (TFT / Riot Games):**
> Hệ thống ngoại hình và mô hình 3D nhân vật của **Kora War** được **tham khảo từ hệ sinh thái Đấu Trường Chân Lý (Teamfight Tactics — TFT / Riot Games)** (kết hợp dữ liệu tham khảo cộng đồng Khada / CommunityDragon) **chỉ phục vụ mục đích học tập, nghiên cứu kiến trúc game chiến thuật 3D di động và trình diễn kỹ thuật phi thương mại**.
> - Kho mã nguồn GitHub **không lưu trữ tệp nhị phân `.glb` độc quyền** (bị loại trừ qua `.gitignore` và chỉ đồng bộ cục bộ qua pipeline asset).
> - Toàn bộ thế giới **Elyndra / Aetherfall**, danh tính **20 tướng gốc**, hệ thống luật **Arena v2**, **25 shader thủ tục**, âm thanh, biểu tượng SVG và tài nguyên cam kết vào kho đều được thiết kế riêng và kê khai minh bạch tại [`godot/assets/ATTRIBUTION.md`](godot/assets/ATTRIBUTION.md).

---

## 🎯 Cảm Hứng Lối Chơi: Castle Crush × Đấu Trường Chân Lý (TFT) × Liên Quân Mobile

**Kora War** là tựa game **chiến thuật thẻ bài thời gian thực 3D màn hình ngang** xây dựng trên luật chơi riêng **`arena-v2`**, chắt lọc và hòa quyện tinh hoa từ ba tượng đài game di động — trong đó **Castle Crush** đóng vai trò khung xương chiến thuật cốt lõi:

| Trụ cột Cảm hứng | Cơ chế Đặc sắc Kế thừa & Phát triển trong Kora War |
|---|---|
| 🏰 **Castle Crush** *(Cảm hứng cốt lõi)* | **Chiến trường 3 Làn Cầu Đá** đối kháng trực diện; **nhịp Mana tăng tốc 3 pha** (`0–60s` Khai Cuộc `0.7/s` → `60–120s` Giao Tranh `1.05/s` → `120s+` **MANA X2** `2.1/s` & `180s+` Quá Tải); **bộ bài xoay vòng 14 thẻ / tay 6 thẻ** (tướng + 8 phép thuật chiến thuật/hỗ trợ bào công trình `35%`); nghi thức **Mở Rương Báu 3D**, **Lật Thẻ Khối 3D Phối Cảnh**, **Bộ Bài & Lò Rèn** và mỹ thuật **Dark-Fantasy Trung Cổ** bát giác vát cạnh. |
| ♟️ **Đấu Trường Chân Lý (TFT)** | **Gộp Sao Tướng trực tiếp trên chiến trường (`1★ → 2★ → 3★ Thánh Hoá`)**: thả `3` bản sao cùng tướng tự động hợp nhất thành `2★` (`1,8×` HP/ATK), `9` bản sao chuỗi gộp lên `3★` (`3,24×` HP/ATK) bùng nổ trụ Thánh Hoá theo 5 Nguyên tố; **Cộng Hưởng 5 Tộc × 5 Hệ bậc `2 / 4 / 6`** tính động mỗi tick theo quân đang sống trên sân; **20 Tướng** mang thanh năng lượng & tuyệt kỹ riêng; thanh máu 3D chia vạch cùng huy hiệu trạng thái (`❄ Băng`, `⚡ Choáng`, `🔥 Cháy`, `⬇ Suy Yếu`, `➤ Gia Tốc`, `⬡ Khiên`). |
| ⚔️ **Liên Quân Mobile (AOV)** | Trải nghiệm **Mobile-First màn hình ngang** ưu tiên thao tác ngón cái (`>= 44px` toàn bộ nút chạm); chế độ **Đấu Trường Cấm & Chọn 1v1 (`Ban/Pick Draft`)** theo lượt xen kẽ; hệ thống **3 Trụ phòng thủ tầm xa bảo vệ Nhà Chính (Lõi Aether 1.500 HP)**; **Vùng Hủy Chiêu** khi kéo thẻ về khay tay & giữ lì xem chi tiết kỹ năng trong trận; biểu cảm nhanh (**Quick Chat / Emote**) và bảng tổng kết **MVP / DPS song phương** sau trận. |

### Chi tiết các Vòng lặp Gameplay Đã Hoàn Thiện (`v25`)

1. **Chiến Trường 3 Làn & Nhịp Độ Castle Crush (`arena-v2`)**:
   - **3 pha tăng tốc chiến thuật**: `Khai Cuộc (0–60s)` cho phép dàn thế trận & tính toán cộng hưởng; `Giao Tranh (60–120s)` đẩy cao nhịp đẩy đường; `MANA X2 (120s+)` & `Quá Tải (180s+)` biến đường ray cầu đá & cổng triệu hồi sang trạng thái cao áp rực cháy cho các pha lật kèo nghẹt thở.
   - **8 Phép Thuật 3D Độc Bản**: *Gió* (lốc xoáy đẩy lùi), *Lửa* (miệng núi lửa đốt theo giây), *Sét* (thiên lôi gây choáng & sát thương công trình), *Băng* (gai băng đóng băng toàn diện), *Hồi Sinh Lực* (cột ánh sáng hồi theo `% MaxHP`), *Khiên Aether* (vòm lục giác tạo lá chắn), *Suy Yếu* (hố ăn mòn Hư Không giảm công địch), *Gia Tốc* (xung tốc độ tấn công/di chuyển) — để lại **vệt cháy dư chấn `ground_scorch`** ngay trên mặt cầu đá.
   - **Cộng Hưởng Lõi (Core Resonance)**: Tích năng lượng giao chiến đến `100%` để kích hoạt kỹ năng chủ động toàn làn, hồi máu đồng minh và giáng sát thương lên kẻ địch.
2. **Chiều Sâu Chiến Thuật TFT**:
   - **20 Tướng chia đều 5 Tộc** (*Bình Minh*, *Lâm Linh*, *Hư Không*, *Băng Thệ*, *Lôi Đình*) × **5 Hệ** (*Tiên Phong*, *Du Hiệp*, *Pháp Sư*, *Đỡ Đòn*, *Hỗ Trợ*), tương khắc rõ ràng và cho phép xây dựng nhiều giáo án Meta khác nhau.
   - **Linh hoạt Gộp Sao & Đổi Bài Đầu Trận (`Mulligan`)**: Xáo bài có bảo đảm ít nhất `4` tướng + `1` phép, cho phép vuốt dọc lật nhào thẻ 3D quanh trục X để đổi tối đa `2` thẻ trước khi xuất trận.
3. **Thi Đấu Đối Kháng & Chế Độ Chơi Phong Phú**:
   - **Chiến Dịch Elyndra (10 Ải · 2 Chương)** với chế độ **Thường**, **Ác Mộng (`☠`)** & **Thử Thách Ngày**, hỗ trợ vuốt ngang mượt giữa *Chương 1 · Rừng Thì Thầm* và *Chương 2 · Pháo Đài Hư Không*, Boss đa pha (`75% / 50% / 25% HP`).
   - **Đấu Trường Cấm & Chọn (`Ban/Pick Draft`)**, **PvP 1v1 Phòng Riêng / Xếp Hạng MMR**, **Tập Luyện Sandbox 3D**, **Bộ Bài & Lò Rèn** (3 ô lưu bộ bài, mẫu Meta, đổi thẻ 1 chạm `⇄ THAY`, nâng cấp cấp sưu tập), **Mở Rương 3D**, **Cửa Hàng**, **Nhiệm Vụ Ngày & Thành Tựu**, **Bang Hội** và **Phát lại trận đấu 3D (`Replay`)**.

---

## 🖼️ Hình Ảnh Đặc Sắc Trong Game (Metal GPU)

> Toàn bộ hình ảnh dưới đây được kết xuất trực tiếp trên **Godot 4.7.2 Forward Mobile (Metal GPU)** ở độ phân giải màn hình ngang di động, đạt **Visual QA `12/12 PASS` (`0 P0`, `0 P1`)**.

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/01-battle-3d-spells.jpg" alt="Chiến trường 3 làn Castle Crush & VFX 8 Phép 3D" /><br/>
      <strong>1. Chiến Trường 3 Làn &amp; VFX Phép 3D</strong><br/>
      <sub>Cổng thành Bastion Portcullis, Lõi Astrolabe 3 vệ tinh, phép Lửa/Sét/Băng 3D, vệt cháy dư chấn &amp; thẻ phép minh hoạ 5 lớp</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/07-battle-mobile-hud.jpg" alt="HUD Mobile-First, Vùng Hủy Kéo Thẻ & Ngân Sách Đèn <= 7" /><br/>
      <strong>2. Trải Nghiệm Chạm Kéo &amp; Vùng Hủy Chiêu</strong><br/>
      <sub>Toàn bộ nút HUD <code>&gt;= 44px</code>, băng rôn bát giác hủy kéo thẻ, giữ lì xem chi tiết chỉ đọc &amp; khoá đèn động <code>OmniLight3D &lt;= 7</code></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/02-lobby-sanctum.jpg" alt="Sảnh Chính Thánh Điện Gothic 3D" /><br/>
      <strong>3. Sảnh Chính Thánh Điện Gothic 3D</strong><br/>
      <sub>Đội hình 3 tướng trên đài Khiên Hoàng Gia, cửa kính màu 0% che khuất, vòm cuốn Gothic &amp; hệ thống Rương hẹn giờ</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/03-chest-card-flip-3d.jpg" alt="Nghi Thức Mở Rương Báu 3D & Lật Thẻ Khối 3D" /><br/>
      <strong>4. Mở Rương 3D &amp; Lật Thẻ Khối 3D Phối Cảnh</strong><br/>
      <sub>Shader tia-hộp <code>card_flip.gdshader</code> có độ dày gờ vàng rèn ở góc 90°, vuốt ngang lật trực tiếp trên nền Rương Báu 3D mở nắp</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/04-deck-builder-mobile.jpg" alt="Bộ Bài & Lò Rèn Mobile-First" /><br/>
      <strong>5. Bộ Bài &amp; Lò Rèn Mobile-First</strong><br/>
      <sub>8 chip lọc gộp <code>&gt;= 44px</code>, lưới kho thẻ thoáng sạch, khay 14/14 không cuộn, đổi thẻ 1 chạm <code>⇄ THAY</code> &amp; vuốt đổi 3 bộ bài</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/05-draft-war-table.jpg" alt="Đấu Trường Cấm & Chọn 1v1 trên bàn cổ ngữ" /><br/>
      <strong>6. Đấu Trường Cấm &amp; Chọn 1v1 (Ban/Pick Draft)</strong><br/>
      <sub>Shader thứ 25 <code>arcane_war_table.gdshader</code> đổi màu năng lượng theo lượt, lật thẻ 3D khi khoá Cấm/Chọn &amp; chạm xem kỹ năng</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/06-campaign-elyndra.jpg" alt="Bản Đồ Chiến Dịch Elyndra 2 Chương Vuốt Ngang" /><br/>
      <strong>7. Chiến Dịch Elyndra 10 Ải (Vuốt Chuyển Chương)</strong><br/>
      <sub>Phân trang vuốt ngang <em>Rừng Thì Thầm ↔ Pháo Đài Hư Không</em>, 9 thẻ mini đội hình địch tương tác &amp; nút <code>XUẤT TRẬN</code> ghim cố định</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/08-result-victory-podium.jpg" alt="Màn Kết Quả Chiến Thắng & Bục Vinh Danh 3 Tầng" /><br/>
      <strong>8. Bục Vinh Danh Bát Giác 3 Tầng &amp; Thẻ MVP</strong><br/>
      <sub>Bục đá-đồng khảm 8 khiên nổi + Vương Miện 3D (chuyển ánh trăng lam-thép khi thua), thẻ MVP lật 3D &amp; 3 thanh đối chiếu chỉ số</sub>
    </td>
  </tr>
</table>

---

## ✨ Công Nghệ Đồ Hoạ, UX Di Động & Web Admin Studio

### 1. Kiến Trúc Song Song & Tất Định Tuyệt Đối (Bit-Exact Parity)
- **Godot 4.7.2 Native Mobile 3D (`godot/`)**: Forward Mobile renderer (`Metal` / `Vulkan`), `Jolt Physics`, lõi mô phỏng `godot/scripts/core/` chạy cố định **20 Hz** thuần `RefCounted` (không phụ thuộc `Node`, GPU, đồng hồ hệ thống hay RNG toàn cục).
- **Đối chiếu 1:1 với TypeScript (`src/core/`)**: Khớp tuyệt đối từng tick, trạng thái RNG xorshift32, máu Lõi và chuỗi sự kiện trên toàn bộ **6 seed chuẩn** (`arena-v2` & `cycle-v1`) và bộ mô phỏng Draft.
- **25 Shader Thủ Tục Tối Ưu GPU Di Động**: Bao phủ từ dung nham vực sâu, cổng xoáy không gian, vệt cháy dư chấn `ground_scorch`, 8 phép thuật 3D `blend_mix` tương thích AGX Tonemapper, kính màu & tia nắng thánh điện, chân dung 3D theo 5 Nguyên tố, thanh Mana dòng chảy Aether cho đến hiệu ứng **Lật Thẻ Khối 3D (`card_flip.gdshader`)** và **Bàn Chiến Thuật Cổ Ngữ (`arcane_war_table.gdshader`)**; khoá chặt tối đa **`<= 7 OmniLight3D`** trên chiến trường.

### 2. Web Admin Content Studio Toàn Diện (`/admin`)
- Máy chủ Node.js 24 + SQLite (`server/`) tích hợp trình quản trị `/admin` với quy trình **Bản nháp → So sánh Diff → Phát hành Revision → Khôi phục phiên bản**, nạp nóng 100% sang client Godot qua `GameData.content_reloaded` mà không cần build lại game:
  - **20 Tướng, Kỹ năng & Model 3D**: Chỉnh danh tính, chỉ số `1★/2★/3★`, ma trận phủ `5×5` Tộc/Hệ, bảng cân bằng nhanh, chiều cao/góc xoay/clip hoạt ảnh `models`.
  - **Arena v2 & Gameplay (`19` Rule Modules)**: Biểu đồ SVG nhịp hồi mana 3 pha + 3 Preset, máy tính sát thương phép lên quân & công trình (`spellStructureMultiplier`), số lượt cấm & thứ tự Draft.
  - **Đồ Hoạ 3D, VFX 8 Phép & Mobile UX (`presentation` `schemaVersion: 8`)**: 38 thông số trực quan gồm ánh sáng, bầu không khí, 4 preset chủ đề, từng kịch bản phép 3D, tốc độ/góc phối cảnh/độ dày cạnh lật thẻ 3D, tỷ lệ nút chạm di động (`mobileTouchScale`), số cột lưới bộ bài (`deckGridColumns`), vùng hủy kéo và thời gian giữ xem chi tiết thẻ trong trận.
  - **Meta & Chiến Dịch (`meta` `schemaVersion: 5`)**: 10 ải chiến dịch, phần thưởng 3 bậc rương, cửa hàng, bộ bài mặc định, bảng tên/màu 5 Tộc & 5 Hệ, văn bản băng rôn và âm thanh.

### 3. Kiểm Định Chất Lượng (QC Gates)
- **`25 / 25` shader** biên dịch sạch qua `res://tests/compile_shaders.gd`.
- **`1.945 / 1.945` bài test Godot Headless** (`res://tests/run_all.gd`), bao gồm bộ **Custom UI QC đa tỷ lệ khung hình** (`res://tests/test_ui_custom_qc.gd`) quét tự động cả **8 màn hình & 9 hộp thoại** ở `1280×720` (16:9), `1560×720` (19.5:9 điện thoại tràn viền) và `1152×720` (16:10 máy tính bảng), bắt buộc chuẩn chạm `>= 44px`, `0` nút chồng lấn/tràn viền, `0` rò rỉ `SubViewport`/âm thanh và `OmniLight3D <= 7`.
- **`207 / 207` bài test TypeScript** + kiểm tra ranh giới kiến trúc + production build Vite (`npm run check`).
- Xuất bản phát hành sạch cho **`macOS` (`.app`)** và **`iOS` (`.pck` / Xcode project)** kèm smoke test 60 khung hình (`SMOKE_EXIT=0`).

---

## 🚀 Cài Đặt & Chạy Thử

### A. Chạy Bản Mobile 3D Gốc (Godot 4.7.2)

```bash
# 1. Cài đặt phụ thuộc Node.js 24 LTS & đồng bộ dữ liệu cấu hình cho Godot
npm ci
npx tsx tools/export-godot-data.ts
npx tsx tools/export-godot-golden.ts

# (Tuỳ chọn) Đồng bộ cục bộ mô hình 3D tham khảo vào godot/assets/riot/ (được .gitignore loại trừ)
npx tsx tools/export-godot-assets.ts

# 2. Nhập cache tài nguyên lần đầu & chạy game trên macOS
godot --headless --path godot --import
godot --path godot

# 3. Chạy trọn bộ 1.945 kiểm thử Godot Headless + Parity + Custom UI QC & biên dịch 25 shader
godot --headless --path godot --script res://tests/compile_shaders.gd
godot --headless --path godot --script res://tests/run_all.gd
```

Xem hướng dẫn đóng gói **`macOS` `.app`** & **`iOS` Xcode** chi tiết tại [`godot/README.md`](godot/README.md).

### B. Chạy Máy Chủ PvP, Web Admin Content Studio (`/admin`) & Bản Web Dự Phòng (Three.js)

```bash
# Khởi động backend Node.js + SQLite + Web Admin + PvP 1v1
npm run start
```

- **Game Web**: `http://127.0.0.1:8787/`
- **Web Admin Content Studio**: `http://127.0.0.1:8787/admin` (mật khẩu cục bộ tạo lần đầu tại `.data/admin-setup.txt`)
- **Kiểm thử toàn bộ TypeScript, kiến trúc & build production**:
  ```bash
  npm run check
  ```

---

## 🎮 Điều Khiển (Mobile-First & Desktop)

| Thao tác | Cảm ứng (Mobile) | Chuột / Bàn phím |
|---|---|---|
| Triển khai tướng / tung phép | Kéo thẻ từ khay bài lên 1 trong 3 làn | Kéo thả hoặc phím `1–6` chọn thẻ, `W/E/R` chọn làn |
| Hủy thả quân / hủy phép | Kéo thẻ ngược về khay bài khi hiện `✕ THẢ TAY ĐỂ HỦY CHIÊU` | Kéo về khay bài hoặc nhấn `Esc` |
| Xem chi tiết kỹ năng & lật 3D | Giữ lì thẻ trong trận (`0,42s`) hoặc chạm thẻ ở Bộ bài / Cửa hàng / Draft / Chiến dịch | Nhấp chuột / giữ chuột trái |
| Lật thẻ 3D & chuyển trang | Vuốt ngang lật thẻ mở rương, vuốt dọc lật Mulligan / Cốt truyện, vuốt ngang đổi Bộ bài / Chương Chiến dịch / Tab Nhiệm vụ | Kéo chuột ngang/dọc hoặc dùng nút `‹ / ›` |
| Cộng Hưởng Lõi (100%) | Chạm nút chồng bài sáng rực rồi kéo lên làn mục tiêu | Phím `Q` rồi `W/E/R` |

---

## 📂 Cấu Trúc Dự Án & Tài Liệu

- `godot/`: Bản dựng Mobile 3D gốc trên Godot 4.7.2 (`scripts/core/`, `scripts/presentation/`, `scripts/scenes/`, `scripts/ui/`, `scripts/vfx/`, `assets/shaders/`, `tests/`).
- `src/`: Bản Web TypeScript + Three.js (`src/core/` mô phỏng tất định, `src/data/` 19 module rule, `src/admin/` Content Studio, `src/rendering/`, `src/ui/`).
- `server/`: HTTP API, SQLite, PvP 1v1 / Matchmaking / Bảng xếp hạng và quản lý revision/asset.
- **Tài liệu kỹ thuật chuyên sâu**:
  - Kiến trúc Godot & Mỹ thuật: [`docs/godot/ARCHITECTURE.md`](docs/godot/ARCHITECTURE.md) · [`docs/godot/ART-BIBLE.md`](docs/godot/ART-BIBLE.md) · [`docs/godot/UX-SPEC.md`](docs/godot/UX-SPEC.md) · [`docs/godot/PERF.md`](docs/godot/PERF.md)
  - Thiết kế Arena v2 & Cấu hình Admin: [`docs/ARENA-V2.md`](docs/ARENA-V2.md) · [`docs/GAMEPLAY-CONFIG.md`](docs/GAMEPLAY-CONFIG.md) · [`docs/ADMIN.md`](docs/ADMIN.md) · [`docs/DECISIONS.md`](docs/DECISIONS.md)
  - Quyền & nguồn tài nguyên: [`godot/assets/ATTRIBUTION.md`](godot/assets/ATTRIBUTION.md) · [`assets/README.md`](assets/README.md) · [Issues](https://github.com/huyplay/Kora-War/issues)
