# ⚔️ Kora War — Chiến Trường Thẻ Bài 3D Mobile (Elyndra / Aetherfall)

<p align="center">
  <img src="docs/media/gameplay-demo.gif" alt="Kora War — Demo Chiến Đấu 3D Thời Gian Thực trên Metal GPU" width="840" />
</p>

<p align="center">
  <a href="docs/media/kora-war-demo.mp4"><strong>▶ Xem / Tải Video Demo HD Đa Phân Cảnh (.mp4 · 24 FPS · 2,9 MB)</strong></a>
</p>

<p align="center">
  <strong>Bản quyền © 2026 huyplay</strong> ·
  <strong>Godot 4.7.2 Forward Mobile 3D</strong> ·
  <strong>27 Procedural Shaders</strong> ·
  <strong>20 Hz Bit-Exact Parity</strong> ·
  <strong>2.063 Godot Tests &amp; 207 TS Tests</strong> ·
  <strong>Web Admin Content Studio</strong>
</p>

<p align="center">
  <a href="#-video-demo--thư-viện-12-hình-ảnh-đặc-sắc">Video &amp; Hình ảnh</a> •
  <a href="#-luồng-game-hoàn-chỉnh-end-to-end-game-flow">Luồng Game</a> •
  <a href="#-phân-tích-ưu--nhược-điểm-castle-crush--tft--liên-quân-mobile">Phân tích Thiết kế</a> •
  <a href="#-nguồn-asset-tham-khảo-từ-tft">Nguồn Asset (TFT)</a> •
  <a href="#-kiến-trúc-đồ-hoạ-27-shader--web-admin-studio">Kiến trúc &amp; Admin</a> •
  <a href="#-cài-đặt--chạy-thử">Cài đặt</a> •
  <a href="#-bản-quyền">Bản quyền</a>
</p>

> [!IMPORTANT]
> **Nguồn Asset Tham Khảo (Đấu Trường Chân Lý — TFT / Riot Games):**
> Ngoại hình và mô hình 3D nhân vật trong **Kora War** được **tham khảo từ hệ sinh thái Đấu Trường Chân Lý (Teamfight Tactics — TFT / Riot Games)** phục vụ mục đích học tập, nghiên cứu kỹ thuật phát triển game 3D di động và trình diễn sản phẩm **phi thương mại**. Kho lưu trữ GitHub **không chứa tệp nhị phân `.glb` độc quyền** (được loại trừ hoàn toàn qua `.gitignore`); toàn bộ mã nguồn, luật chơi `arena-v2`, thế giới **Elyndra / Aetherfall**, **27 shader thủ tục**, âm thanh và tài nguyên cam kết thuộc sở hữu & bản quyền của **`huyplay`** (kê khai nguồn minh bạch tại [`godot/assets/ATTRIBUTION.md`](godot/assets/ATTRIBUTION.md)).

---

## 📌 Tổng Quan Dự Án

**Kora War** là dự án game chiến thuật thẻ bài 3D thời gian thực dành cho thiết bị di động màn hình ngang, xây dựng song song trên **Godot Engine 4.7.2 (Forward Mobile — mục tiêu macOS & iOS)** và **Node.js 24 + TypeScript + SQLite** (máy chủ PvP 1v1, Matchmaking, Xếp hạng MMR, Web Admin Content Studio và bản Web Three.js đối chiếu).

Dự án được thiết kế từ gốc để giải quyết bài toán cốt lõi của game chiến thuật di động hiện đại: **làm sao giữ trọn sự bùng nổ, tốc độ ngắn gọn 2–3 phút của *Castle Crush*, chiều sâu ghép đội hình & gộp sao `1★→2★→3★` gây nghiện của *Đấu Trường Chân Lý (TFT)*, và sự công bằng, kịch tính Cấm/Chọn cùng độ mượt cảm ứng của *Liên Quân Mobile*** — đồng thời loại bỏ những điểm yếu chí mạng của từng tựa game gốc.

---

## 🎬 Video Demo & Thư Viện 12 Hình Ảnh Đặc Sắc

### 1. Video Demo HD Đa Phân Cảnh (`Sảnh 3D` → `VFX Phép 3D` → `Giao Tranh 3 Làn & Gộp Sao` → `Bục Vinh Danh MVP`)

- **Xem trực tiếp bản nén động (GIF tự chạy đầu trang):** [`docs/media/gameplay-demo.gif`](docs/media/gameplay-demo.gif) (`3,6 MB`)
- **Video Demo HD 960×540 @ 24 FPS (H.264 MP4):** [`docs/media/kora-war-demo.mp4`](docs/media/kora-war-demo.mp4) (`9,6 giây · 2,9 MB` — kết xuất trực tiếp trên Metal GPU kèm chuyển cảnh mượt qua 4 phân đoạn trọng tâm)

> *Mẹo xem trên GitHub:* Nhấn vào liên kết [`docs/media/kora-war-demo.mp4`](docs/media/kora-war-demo.mp4) hoặc tải tệp về để xem trọn vẹn video 24 FPS sắc nét không giảm màu.

### 2. Bộ Sưu Tập 12 Màn Hình Thực Tế Trên Metal GPU (`Visual QA 12/12 PASS`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/01-battle-3d-spells.jpg" alt="Chiến trường 3 Làn & VFX 8 Phép 3D" /><br/>
      <strong>01. Chiến Trường 3 Làn &amp; VFX Phép 3D</strong><br/>
      <sub>Cổng thành Bastion Portcullis, Lõi Astrolabe 3 vệ tinh, phép Lửa / Sét / Băng 3D, vệt cháy dư chấn <code>ground_scorch</code> &amp; thẻ phép minh hoạ 5 lớp</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/07-battle-mobile-hud.jpg" alt="HUD Mobile-First, Vùng Hủy Kéo Thẻ & Ngân Sách Đèn <= 7" /><br/>
      <strong>02. HUD Cảm Ứng &amp; Vùng Hủy Chiêu</strong><br/>
      <sub>Toàn bộ nút HUD <code>&gt;= 44px</code>, băng rôn bát giác <code>✕ THẢ TAY ĐỂ HỦY CHIÊU</code>, giữ lì xem chi tiết thẻ &amp; ngân sách đèn <code>OmniLight3D &lt;= 7</code></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/02-lobby-sanctum.jpg" alt="Sảnh Chính Thánh Điện Gothic 3D" /><br/>
      <strong>03. Sảnh Chính Thánh Điện Gothic 3D</strong><br/>
      <sub>Đội hình 3 tướng trên đài Khiên Hoàng Gia, cửa kính màu 0% che khuất, vòm cuốn Gothic, ngăn kéo Bang hội / Sự kiện &amp; 4 ô Rương hẹn giờ</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/03-chest-card-flip-3d.jpg" alt="Nghi Thức Mở Rương Báu 3D & Lật Thẻ Khối 3D" /><br/>
      <strong>04. Mở Rương Báu 3D &amp; Lật Thẻ Khối 3D</strong><br/>
      <sub>Shader tia-hộp <code>card_flip.gdshader</code> có gờ cạnh kim loại 3 lớp ở góc 90°, vuốt ngang lật trực tiếp trên nền Rương Báu Hoàng Gia 3D mở nắp</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/04-deck-builder-mobile.jpg" alt="Bộ Bài & Lò Rèn Mobile-First" /><br/>
      <strong>05. Bộ Bài &amp; Lò Rèn Tối Giản (Mobile-First)</strong><br/>
      <sub>8 chip lọc gộp <code>&gt;= 44px</code>, lưới kho thẻ thoáng sạch chỉ đánh dấu <code>✓ ×N</code>, khay 14/14 không cuộn, đổi thẻ 1 chạm <code>⇄ THAY</code> &amp; vuốt đổi 3 bộ bài</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/09-card-detail-lore-back.jpg" alt="Mặt Sau Thẻ 3D: Cốt Truyện Elyndra & Bảng Chỉ Số 1★-2★-3★" /><br/>
      <strong>06. Lật Mặt Sau Thẻ 3D — Cốt Truyện &amp; Chỉ Số 1★–3★</strong><br/>
      <sub>Chạm hoặc vuốt dọc trên thẻ lớn để lật 3D sang mặt sau xem cốt truyện Elyndra, vai trò chiến thuật &amp; bảng tăng trưởng <code>1★–2★–3★</code></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/05-draft-war-table.jpg" alt="Đấu Trường Cấm & Chọn 1v1 trên bàn cổ ngữ" /><br/>
      <strong>07. Đấu Trường Cấm &amp; Chọn 1v1 (Ban/Pick Draft)</strong><br/>
      <sub>Shader thứ 25 <code>arcane_war_table.gdshader</code> xoay vòng tinh tú &amp; đổi màu theo lượt, lật thẻ 3D khi khoá Cấm/Chọn &amp; lưới tự co giãn 5/6/7 cột</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/10-mulligan-3d-flip.jpg" alt="Đổi Bài Đầu Trận Mulligan Vuốt Dọc Lật Nhào 3D" /><br/>
      <strong>08. Đổi Bài Đầu Trận (Mulligan 3D Somersault)</strong><br/>
      <sub>Vuốt dọc lên/xuống để lật nhào 3D quanh trục X đánh dấu <code>↻ ĐỔI BÀI</code> tối đa 2 thẻ, đảm bảo tay mở đầu luôn có ít nhất 4 tướng &amp; 1 phép</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/06-campaign-elyndra.jpg" alt="Bản Đồ Chiến Dịch Elyndra 10 Ải 2 Chương Vuốt Ngang" /><br/>
      <strong>09. Chiến Dịch Elyndra (10 Ải · Vuốt Chuyển Chương)</strong><br/>
      <sub>Phân trang vuốt ngang <em>Chương 1 Rừng Thì Thầm ↔ Chương 2 Pháo Đài Hư Không</em>, 9 thẻ mini đội hình địch tương tác, chế độ Thường / Ác Mộng / Thử Thách Ngày</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/08-result-victory-podium.jpg" alt="Màn Kết Quả Chiến Thắng & Bục Vinh Danh 3 Tầng" /><br/>
      <strong>10. Bục Vinh Danh Bát Giác 3 Tầng &amp; Thẻ MVP</strong><br/>
      <sub>Bục đá-đồng khảm 8 khiên nổi + Vương Miện 3D (chuyển ánh trăng lam-thép khi thua), thẻ MVP lật 3D &amp; 3 thanh đối chiếu chỉ số song phương</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/11-store-3d-flip.jpg" alt="Cửa Hàng & Ưu Đãi Trong Ngày Lật Thẻ 3D" /><br/>
      <strong>11. Cửa Hàng, Kho Tinh Hoa &amp; Gói Vật Phẩm</strong><br/>
      <sub>Ưu đãi tướng tinh tuyển lật thẻ 3D, chạm mọi thẻ để xem chi tiết kỹ năng, Kho Tinh Hoa tích luỹ &amp; dải gói vật phẩm ngang nút <code>&gt;= 44px</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/media/12-settings-2col.jpg" alt="Cài Đặt Hệ Thống 2 Cột Ngang & Đồng Bộ Nóng Server" /><br/>
      <strong>12. Cài Đặt Hệ Thống 2 Cột &amp; Đồng Bộ Trực Tuyến</strong><br/>
      <sub>Bố cục 2 cột ngang thoáng rộng trên màn hình di động, 5 thanh trượt âm thanh/rung chấn, chất lượng đồ hoạ, độ khó AI &amp; nút <code>🔄 ĐỒNG BỘ</code> nóng từ Web Admin</sub>
    </td>
  </tr>
</table>

---

## 🔄 Luồng Game Hoàn Chỉnh (End-to-End Game Flow)

```mermaid
flowchart TD
    BOOT["1. Boot & Preload 3D<br/>Nạp đa luồng 20 tướng GLB + đồng bộ /api/content"] --> LOBBY["2. Sảnh Chính Thánh Điện 3D<br/>3 Tướng 3D · 4 Ô Rương · Bảng Xếp Hạng · Bang Hội · Sự Kiện"]

    subgraph META["Vòng Lặp Meta & Chuẩn Bị (Vuốt Chạm Mobile >= 44px)"]
        DECK["Bộ Bài & Lò Rèn<br/>3 ô lưu · 14 lá · 8 chip lọc · ⇄ THAY 1 chạm"]
        CHEST["Mở Rương Báu 3D<br/>Vuốt ngang lật thẻ 3D · Thưởng Vàng/Ngọc/Mảnh"]
        SHOP["Cửa Hàng & Nhiệm Vụ<br/>Ưu đãi ngày · Kho Tinh Hoa · Vuốt chuyển tab"]
    end

    LOBBY <--> DECK
    LOBBY <--> CHEST
    LOBBY <--> SHOP

    LOBBY -->|"Đấu Nhanh / Xếp Hạng"| MULLIGAN
    LOBBY -->|"Đấu Draft 1v1 / PvP"| DRAFT["3A. Đấu Trường Cấm & Chọn<br/>Cấm 2 ẩn · Chọn luân phiên 5 tướng · Bàn cổ ngữ 3D"]
    LOBBY -->|"Chiến Dịch Elyndra"| CAMP["3B. Bản Đồ Chiến Dịch 10 Ải<br/>Vuốt Chương 1 ↔ 2 · Thường / Ác Mộng / Thử Thách Ngày"]
    LOBBY -->|"Tập Luyện 3D"| BATTLE

    DRAFT --> MULLIGAN["4. Đổi Bài Đầu Trận (Mulligan)<br/>Chia 6 thẻ lật 3D · Vuốt dọc lật trục X đổi tối đa 2 thẻ"]
    CAMP --> MULLIGAN

    MULLIGAN --> VS["5. VS Intro Đối Kháng<br/>Hiển thị 6 chân dung 5 Nguyên tố hai phe"]
    VS --> BATTLE["6. Chiến Trường 3 Làn Thời Gian Thực (20 Hz)<br/>3 Pha Mana · Gộp Sao 1★→2★→3★ · 8 Phép 3D · Cộng Hưởng Lõi"]

    BATTLE --> RESULT["7. Màn Kết Quả & Bục Vinh Danh 3D<br/>MVP 3D · 3 Thanh So Sánh DPS · Thưởng LP/Vàng/Sao · Phát Lại 3D"]
    RESULT -->|"Đấu Lại / Ải Tiếp"| MULLIGAN
    RESULT -->|"Về Sảnh"| LOBBY
```

### Tóm Tắt Hành Trình Trải Nghiệm Người Chơi
1. **Khởi Động & Đồng Bộ Nóng (`Boot`)**: Nạp trước mô hình 3D trên luồng nền và tự động kéo phiên bản cấu hình mới nhất từ máy chủ (`/api/content` — fallback ngoại tuyến hoàn hảo bằng `content.json`).
2. **Sảnh Chính 3D (`Lobby`)**: Trung tâm điều phối trực quan gồm đội hình 3 tướng 3D trên bệ Khiên Hoàng Gia, 4 ô Rương hẹn giờ, 2 ngăn kéo vuốt bên (*Bang Hội* & *Sự Kiện Tuần*), *Cửa Hàng*, *Nhiệm Vụ*, *Bảng Xếp Hạng* và *Từ Điển Tộc/Hệ*.
3. **Chuẩn Bị Chiến Thuật (`Deck Builder` / `Draft` / `Campaign`)**: Tự xây dựng bộ bài `14` thẻ (tối đa `3` bản sao/tướng, `1` bản sao/phép) với 3 ô lưu & bộ bài Mẫu Meta; bước vào *Cấm & Chọn 1v1* khắc chế đối thủ; hoặc chinh phục *10 Ải Chiến Dịch* đa độ khó.
4. **Đổi Bài Đầu Trận (`Mulligan`) & `VS Intro`**: Khởi đầu công bằng với tay `6` thẻ (bảo đảm tối thiểu `4` tướng + `1` phép), vuốt dọc lật nhào thẻ 3D để tối ưu tay mở màn.
5. **Giao Tranh 3 Làn (`Battle 3D`)**: Kéo-thả thẻ lên 3 làn cầu đá, kích hoạt **Cộng Hưởng 5 Tộc × 5 Hệ**, tích bản sao **Gộp Sao `1★→2★→3★ Thánh Hoá`**, căn thời điểm tung **8 Phép 3D** và bùng nổ ở pha **MANA X2 (`120s+`)** / **Quá Tải (`180s+`)** để phá hủy Trụ và Lõi Aether (`1.500 HP`) đối phương.
6. **Tổng Kết & Vòng Lặp Phát Triển (`Result`)**: Chiêm ngưỡng tướng MVP xoay trên Bục Bát Giác 3 Tầng (Vương Miện 3D khi thắng / ánh trăng lam-thép khi thua), xem biểu đồ DPS, nhận thưởng nâng cấp bộ sưu tập hoặc xem **Phát Lại 3D (`Replay`)**.

---

## 🧠 Phân Tích Ưu & Nhược Điểm: Castle Crush × TFT × Liên Quân Mobile

Thay vì sao chép cơ học một tựa game đơn lẻ, **Kora War** phân tích kỹ **điểm hay (giữ lại & khuếch đại)** và **điểm dở (cắt bỏ hoặc thiết kế lại)** từ ba tựa game kinh điển để tạo ra vòng lặp chiến thuật cân bằng, giàu chiều sâu và thân thiện tuyệt đối với di động:

### 1. 🏰 Phân Tích *Castle Crush* (Trọng Tâm Khung Xương Lối Chơi)
- **Điểm hay (Game hay — Kế thừa cốt lõi):**
  - **Cấu trúc 3 Làn song song thiên tài**: Người chơi mới hiểu luật chỉ trong 5 giây, nhưng người chơi cao thủ có vô số biến hoá chia đường (*split-push*), dụ phép, đổi cánh và ép trụ.
  - **Nhịp trận ngắn 2–3 phút & tăng tốc MANA X2**: Tạo đường cong cảm xúc leo thang hoàn hảo từ thăm dò nhẹ nhàng đến giao tranh tổng lực nghẹt thở phút cuối.
  - **Cảm giác mở rương, lật thẻ & mỹ thuật Dark-Fantasy**: Màu sắc tương phản cao, đường viền vát cạnh rõ ràng, phản hồi mở rương cực kỳ kích thích trên màn hình nhỏ.
- **Điểm dở (Hạn chế — Đã khắc phục trong Kora War):**
  - **Pay-to-Win nặng theo cấp độ thẻ**: Ở bản gốc, chênh lệch cấp thẻ khiến người chơi kỹ năng cao vẫn thua trắng chỉ số → **Kora War tách biệt Cấp Sưu Tập khỏi chỉ số Đấu Trường / PvP chuẩn hoá**; sức mạnh đột biến đến từ **Gộp Sao chiến thuật `1★→3★` trong trận** và **Cộng Hưởng Tộc/Hệ**, không phải nạp tiền đè cấp.
  - **Thiếu chiều sâu đội hình & giai đoạn đấu trí trước trận**: Dễ rơi vào tình trạng khắc chế cứng may rủi khi ghép trận → **Kora War bổ sung Đấu Trường Cấm/Chọn (`Ban/Pick Draft`), 5 Tộc × 5 Hệ và Mulligan** giúp kiểm soát chiến thuật chủ động.
  - **UI quản lý kho thẻ cũ rối mắt**: Chật chội thanh tiến trình & nút nhỏ → **Kora War tái thiết kế Bộ Bài tối giản, 8 chip lọc `>= 44px`, khay 14/14 không cuộn và đổi thẻ 1 chạm `⇄ THAY`**.

### 2. ♟️ Phân Tích *Đấu Trường Chân Lý — TFT* (Chiều Sâu Đội Hình & Gộp Sao)
- **Điểm hay (Game hay — Kế thừa cốt lõi):**
  - **Khoái cảm hợp nhất `1★ → 2★ → 3★`**: Cảm giác ghép đủ bản sao biến một đơn vị thành "quái vật gánh đội" với hiệu ứng thăng hoa rực rỡ là móc câu cảm xúc mạnh nhất dòng auto-battler.
  - **Hệ thống Tộc/Hệ đa tầng (`2 / 4 / 6`)**: Khuyến khích tư duy xoay bài, ghép đội hình cộng hưởng thay vì chỉ thả từng lá mạnh rời rạc.
  - **Khả năng đọc chiến trường đông quân xuất sắc**: Thanh máu chia vạch HP, biểu tượng sao rõ ràng và thanh năng lượng cast chiêu giúp quan sát hàng chục đơn vị cùng lúc không bị loạn.
- **Điểm dở (Hạn chế — Đã khắc phục trong Kora War):**
  - **Một ván kéo dài 30–45 phút**: Rất khó chơi nhanh trong giờ nghỉ trên điện thoại → **Kora War nén toàn bộ cảm giác kích Tộc/Hệ và lên `2★ / 3★` vào trận đấu 3 phút tốc độ cao**, giao tranh ngay từ giây đầu tiên.
  - **Tính thụ động & phụ thuộc nặng vào RNG cửa hàng roll**: Nhiều pha chỉ biết đứng nhìn quân tự đánh và "đen roll" là thua → **Kora War kết hợp kéo-thả thẻ 3 làn chủ động + 8 Phép thuật can thiệp tức thời** (đẩy lùi, đóng băng, tạo khiên, hồi máu, cấu trụ 35%) + **Cộng Hưởng Lõi**.
  - **Quá tải thông tin cho người mới** (hàng chục trang bị ghép, nâng cấp lõi, 60+ tướng) → **Kora War chuẩn hoá ma trận đối xứng hoàn hảo `20 Tướng (5 Tộc × 5 Hệ)` + `8 Phép`**, đi kèm tính năng **giữ lì thẻ `0,42s` ngay trong trận** để đọc nhanh kỹ năng & chỉ số `1★–3★`.

### 3. ⚔️ Phân Tích *Liên Quân Mobile — AOV* (Nhịp Thi Đấu MOBA & Mobile UX)
- **Điểm hay (Game hay — Kế thừa cốt lõi):**
  - **Giai đoạn Cấm & Chọn (`Ban/Pick`) kịch tính**: Tạo chiều sâu eSports thực thụ khi hai người chơi đọc bài, cấm tướng tủ và chọn khắc chế luân phiên.
  - **Chuẩn mực UX Mobile màn hình ngang**: Vùng ngón cái thuận tiện, **Vùng Hủy Chiêu** trực quan khi kéo tay về, biểu cảm nhanh (*Quick Chat / Emote*), hệ thống **Trụ bắn phòng thủ & phá Nhà Chính**, cùng bảng thống kê **DPS / MVP sau trận** tạo động lực chơi lại cao.
  - **Phản hồi combat rõ ràng (Game Feel)**: Biểu tượng khống chế (`Choáng`, `Đóng Băng`, `Suy Yếu`), hit-stop và rung chấn vừa đủ giúp từng đòn đánh/phép thuật có lực.
- **Điểm dở (Hạn chế — Đã khắc phục trong Kora War):**
  - **Lệ thuộc đồng đội 5v5 (AFK, toxic, gánh tạ) & trận dài 15–25 phút**: Gây ức chế khi chơi solo → **Kora War tập trung hoàn toàn vào đấu trí 1v1** (100% thắng/thua nằm trong quyết định của chính bạn), kết hợp chế độ Chiến dịch 10 ải & AI đa độ khó để chơi mượt cả khi ngoại tuyến.
  - **Yêu cầu thao tác cơ học cường độ cao liên tục & cực kỳ nhạy cảm với ping**: Mỏi tay khi chơi lâu, giật lag nhẹ dễ mất pha xử lý → **Kora War chuyển trọng tâm sang chiến thuật vĩ mô** (đọc mana, chọn làn, giữ bài gộp sao, căn phép), vận hành trên lõi mô phỏng tất định **20 Hz** ổn định cao trên mạng di động.

### 📊 Ma Trận Tổng Hợp Kiến Trúc Thiết Kế Kora War

| Tiêu chí | Điểm mạnh tận dụng | Điểm yếu đã loại bỏ | Giải pháp hoàn thiện trong Kora War |
|---|---|---|---|
| **Bản đồ & Nhịp trận** | 3 làn trực quan, tăng tốc MANA X2 (*Castle Crush*) | Trận quá dài 20–45p (*TFT*, *Liên Quân*) | Trận 3 phút, 3 pha Mana (`0.7 / 1.05 / 2.1/s`) + Quá Tải `180s+` |
| **Tăng tiến sức mạnh** | Cảm giác gộp `1★→2★→3★` & Tộc/Hệ `2/4/6` (*TFT*) | Pay-to-Win cấp thẻ (*Castle Crush*) & RNG roll (*TFT*) | PvP chuẩn hoá chỉ số; gộp sao từ deck 14 lá chủ động xoay vòng |
| **Tương tác trong trận** | Kéo-thả, Vùng Hủy Chiêu, Trụ & Nhà Chính (*Liên Quân*, *Castle Crush*) | Auto-battler thụ động (*TFT*) & đòi hỏi cơ học nặng (*Liên Quân*) | Kéo thả 3 làn + 8 Phép 3D chủ động + Cộng Hưởng Lõi + giữ xem thẻ `0,42s` |
| **Đấu trí & Công bằng** | Cấm/Chọn `Ban/Pick` & tổng kết MVP/DPS (*Liên Quân*) | Lệ thuộc đồng đội 5v5 (*Liên Quân*) & thiếu khắc chế (*Castle Crush*) | Đấu trí 1v1 trọn vẹn (Ban 2 / Pick 5 xen kẽ + Mulligan 2 thẻ) |
| **Thao tác Di động** | Màn hình ngang thuận ngón cái (*Liên Quân*, *Castle Crush*) | Nút nhỏ rối mắt, quá tải chữ (*TFT*, game thẻ cũ) | Chuẩn chạm `>= 44px` toàn game, vuốt lật thẻ 3D, vuốt chuyển Chương/Bộ bài |

---

## 🧩 Nguồn Asset Tham Khảo Từ TFT

- **Mô hình & Ngoại hình 3D Tướng:** Tham khảo trực quan từ hệ sinh thái **Đấu Trường Chân Lý (Teamfight Tactics — TFT / Riot Games)** nhằm nghiên cứu quy trình chuẩn hoá chiều cao, tỉ lệ xương, hoạt ảnh chiến đấu (`idle`, `run`, `attack`, `cast`, `death`) và dựng studio chân dung 3D trên nền tảng **Godot 4.7.2 Forward Mobile**.
- **Chính sách kho mã nguồn sạch:** Toàn bộ tệp nhị phân `.glb` nằm ngoài Git (chặn bởi `.gitignore` / `godot/.gitignore`), được nạp cục bộ khi phát triển.
- **Tài nguyên tự xây dựng & nguồn mở:** Toàn bộ **27 shader `.gdshader`**, phông chữ tiếng Việt (`Be Vietnam Pro`), HDRI, hiệu ứng âm thanh, biểu tượng SVG, minh hoạ 5 lớp cho 8 phép và hệ thống UI Dark-Fantasy đều được ghi nhận đầy đủ giấy phép và mã băm kiểm chứng tại [`godot/assets/ATTRIBUTION.md`](godot/assets/ATTRIBUTION.md).

---

## 🛠️ Kiến Trúc, Đồ Hoạ 27 Shader & Web Admin Studio

### 1. Kiến Trúc Song Song & Lõi Tất Định 20 Hz (`Bit-Exact Parity`)
- **`godot/scripts/core/` (GDScript thuần `RefCounted`)** ↔ **`src/core/` (TypeScript thuần)**: Cả hai lõi mô phỏng chạy bước cố định **20 Hz**, dùng chung thuật toán `Prng` (xorshift32) và `StableSort`, độc lập hoàn toàn với engine đồ hoạ, đồng hồ hệ thống hay RNG toàn cục — khớp chính xác từng tick, máu Lõi và chuỗi sự kiện trên toàn bộ **6 seed kiểm chứng** (`arena-v2` & `cycle-v1`).
- **Tối ưu GPU & Âm Thanh Di Động (`Forward Mobile` + Studio DSP):**
  - **27 Shader Thủ Tục** (`godot/assets/shaders/`): dung nham & **sương nhiệt vực sâu (`abyss_mist.gdshader`)**, cầu đá PBR, cổng xoáy Bastion, vệt cháy dư chấn `ground_scorch`, **tan biến tro tàn 3D theo 5 Nguyên tố (`unit_dissolve.gdshader`)**, khí hậu chuyển sắc **4 pha** (`opening → clash → double → overtime`), sụp đổ công trình đa tầng + hố dung nham bốc khói, Xung Cộng Hưởng Lõi 3D xuyên làn, 8 phép 3D `blend_mix` chống loá AGX, kính màu & god-ray Thánh điện, studio chân dung 5 Nguyên tố, thanh Mana dòng chảy Aether, **Lật Thẻ Khối 3D tia-hộp (`card_flip.gdshader`)** và **Bàn Cổ Ngữ Draft (`arcane_war_table.gdshader`)**.
  - **Khoá cứng ngân sách đèn động chiến trường `OmniLight3D <= 7`** (dưới ngưỡng 8 đèn/cluster của Forward Mobile GPU), tối ưu bố cục đội hình 20 Hz kèm nội suy `alpha`, Object Pooling tách riêng bể hô chiêu (`_callout_pool`) & số sát thương (`_num_pool`), **DSP chống rè/quá tải** (`Master` Limiter `-0.8 dB`, `SFX` Compressor, `BGM` LowPass Muffle khi tạm dừng & nhạc nền thích ứng **4 mức** đến trạng thái `core_danger`), cùng công cụ đo khung hình tải 34 tướng `bench_frame_stats.gd` (`p95 = 9,18 ms`, `orphans = 0`).

### 2. Web Admin Content Studio (`/admin`) — Tuỳ Chỉnh Nóng 100% Thông Số Game
- Hệ thống **19 Rule Modules** lưu trên SQLite (`server/`) hỗ trợ **Lưu nháp → So sánh Diff → Phát hành Revision → Khôi phục phiên bản**, đồng bộ nóng thẳng vào client Godot qua tín hiệu `GameData.content_reloaded`:
  - **20 Tướng, Kỹ Năng & `models` 3D**: Chỉ số `1★/2★/3★`, ma trận `5×5` Tộc/Hệ, bảng cân bằng nhanh, chiều cao / góc xoay / clip hoạt ảnh.
  - **Luật `arena-v2`**: Biểu đồ SVG nhịp hồi mana 3 pha + 3 Preset, máy tính sát thương phép lên quân & công trình (`spellStructureMultiplier`), cấu hình Draft.
  - **Đồ Hoạ 3D, Khí Hậu 4 Pha, Lật Thẻ 3D & Mobile UX (`presentation` `schemaVersion: 9`)**: **46 thông số** đồ hoạ & UX trực quan gồm 4 preset bầu không khí, sương & tàn lửa vực sâu, cường độ chuyển khí hậu 4 pha, thời lượng & viền cháy tan biến 3D, tỷ lệ sụp đổ công trình, va đập VS Intro, tốc độ chuyển cảnh, VFX riêng cho 8 phép, lật thẻ 3D, Thánh Hoá `2★/3★`, `mobileTouchScale`, `deckGridColumns`, vùng hủy kéo & giữ xem chi tiết thẻ.
  - **Âm Thanh & Meta (`audio` + `meta` `schemaVersion: 5`)**: Cường độ nhạc nền thích ứng 4 tầng (`adaptiveBgmIntensity`), 10 ải Chiến dịch, thưởng 3 bậc rương, cửa hàng, bộ bài mặc định, tên/màu 5 Tộc & 5 Hệ và văn bản băng rôn.

### 3. Bảng Kết Quả Kiểm Định Chất Lượng (`QC Gates`)

| Hạng mục kiểm định | Kết quả xác thực |
|---|---|
| Biên dịch Shader Forward Mobile (`compile_shaders.gd`) | **27 / 27 shader OK** (0 lỗi) |
| Kiểm tra cấu trúc Scene, UID & Tài nguyên (`check_godot_project.py`) | **307 tệp — 0 lỗi, 0 cảnh báo** |
| Bộ Kiểm Thử Godot Headless + Custom UI QC + DSP + 6-Seed PARITY + Live PvP (`run_all.gd`) | **2.063 / 2.063 PASS** (quét 8 màn hình × 9 hộp thoại × 3 độ phân giải, `>= 44px`, `OmniLight3D <= 7`) |
| Benchmark Hiệu Năng CPU 34 Tướng (`bench_frame_stats.gd --frames=240 --units=34`) | **avg `6,84 ms` · p95 `9,18 ms`** (`formation p95 = 0,16 ms`, `hud p95 = 0,37 ms`, `orphans = 0`) |
| Bộ Kiểm Thử TypeScript, Ranh Giới Kiến Trúc & Build Vite (`npm run check`) | **207 / 207 PASS** |
| Kiểm Thử HTTP `/admin` Cô Lập (`presentation` v9 & `audio.adaptiveBgmIntensity`) | **PASS** (chặn HTTP 400 & lưu/phát hành trọn 9 khoá v26) |
| Visual QA Thực Tế Trên Metal GPU (`1280×720`, `1560×720`, `1152×720`) | **9 / 9 v26 + 12 / 12 v25 PASS** (`0 P0`, `0 P1`) |
| Xuất Bản Phát Hành `macOS` (`.app`) & `iOS` (`.pck`) + Smoke Test 60 Khung Hình | **PASS** (`SMOKE_EXIT=0`) |

---

## 🚀 Cài Đặt & Chạy Thử

### A. Chạy Bản Mobile 3D Gốc (Godot 4.7.2)

```bash
# 1. Cài đặt phụ thuộc Node.js 24 LTS & xuất dữ liệu cấu hình cho Godot
npm ci
npx tsx tools/export-godot-data.ts
npx tsx tools/export-godot-golden.ts

# (Tuỳ chọn) Đồng bộ cục bộ mô hình 3D tham khảo vào godot/assets/riot/ (không commit lên Git)
npx tsx tools/export-godot-assets.ts

# 2. Nhập cache tài nguyên lần đầu & chạy game trên macOS
godot --headless --path godot --import
godot --path godot

# 3. Chạy kiểm thử toàn bộ 27 shader, 2.063 bài test Godot Headless & benchmark 34 tướng
godot --headless --path godot --script res://tests/compile_shaders.gd
godot --headless --path godot --script res://tests/run_all.gd
godot --headless --path godot --script res://tests/bench_frame_stats.gd -- --frames=240 --units=34
```

Xem thêm hướng dẫn đóng gói **`macOS` `.app`** và **`iOS` `.pck` / Xcode** tại [`godot/README.md`](godot/README.md).

### B. Chạy Máy Chủ PvP 1v1, Web Admin Studio (`/admin`) & Bản Web Dự Phòng

```bash
# Khởi động backend Node.js + SQLite + Web Admin + PvP 1v1
npm run start
```

- **Game Web (Three.js):** `http://127.0.0.1:8787/`
- **Web Admin Content Studio:** `http://127.0.0.1:8787/admin` (mật khẩu cục bộ sinh lần đầu tại `.data/admin-setup.txt`)
- **Chạy kiểm thử TypeScript, kiểm tra kiến trúc & build production:**
  ```bash
  npm run check
  ```

---

## 🎮 Bảng Điều Khiển (Mobile-First & Desktop)

| Thao tác | Cảm ứng (Mobile) | Chuột / Bàn phím |
|---|---|---|
| Triển khai tướng / tung phép | Kéo thẻ từ khay bài lên 1 trong 3 làn cầu đá | Kéo thả hoặc phím `1–6` chọn thẻ, `W/E/R` chọn làn |
| Hủy thả quân / hủy phép | Kéo thẻ ngược về khay bài khi hiện `✕ THẢ TAY ĐỂ HỦY CHIÊU` | Kéo về khay bài hoặc nhấn `Esc` |
| Xem chi tiết kỹ năng & lật 3D | Giữ lì thẻ trong trận (`0,42s`) hoặc chạm thẻ ở Bộ bài / Cửa hàng / Draft / Chiến dịch / Kết quả | Nhấp chuột / giữ chuột trái |
| Cử chỉ vuốt 3D & chuyển trang | Vuốt ngang lật thẻ mở rương, vuốt dọc lật Mulligan / mặt sau Cốt truyện, vuốt ngang chuyển Bộ bài / Chương Chiến dịch / Tab Nhiệm vụ & đóng Ngăn kéo | Kéo chuột ngang/dọc hoặc nút `‹ / ›` |
| Cộng Hưởng Lõi (100%) | Chạm nút chồng bài sáng rực rồi kéo lên làn mục tiêu | Phím `Q` rồi `W/E/R` |

---

## 📂 Cấu Trúc Kho Mã Nguồn & Tài Liệu

- `godot/`: Dự án **Godot 4.7.2 Native Mobile 3D** (`scripts/core/`, `scripts/presentation/`, `scripts/battle/`, `scripts/scenes/`, `scripts/ui/`, `scripts/vfx/`, `assets/shaders/`, `tests/`).
- `src/`: Dự án **TypeScript + Three.js + Web Admin** (`src/core/`, `src/data/` 19 module rule, `src/admin/`, `src/rendering/`, `src/ui/`, `src/app/`).
- `server/`: Máy chủ **Node.js 24 + SQLite** (HTTP API, PvP 1v1, Matchmaking, Bảng xếp hạng MMR, quản lý revision & asset).
- `docs/media/`: Ảnh động demo, video HD MP4 và thư viện 12 ảnh Metal GPU.
- **Tài liệu kỹ thuật:** [`docs/godot/ARCHITECTURE.md`](docs/godot/ARCHITECTURE.md) · [`docs/godot/ART-BIBLE.md`](docs/godot/ART-BIBLE.md) · [`docs/godot/UX-SPEC.md`](docs/godot/UX-SPEC.md) · [`docs/godot/PERF.md`](docs/godot/PERF.md) · [`docs/ARENA-V2.md`](docs/ARENA-V2.md) · [`docs/GAMEPLAY-CONFIG.md`](docs/GAMEPLAY-CONFIG.md) · [`docs/ADMIN.md`](docs/ADMIN.md) · [`docs/DEPLOY.md`](docs/DEPLOY.md) · [`docs/DECISIONS.md`](docs/DECISIONS.md).

---

## © Bản Quyền

**Copyright © 2026 [huyplay](https://github.com/huyplay). All rights reserved.**

- Toàn bộ mã nguồn, kiến trúc hệ thống, thiết kế lối chơi `arena-v2`, kịch bản thế giới **Elyndra / Aetherfall**, **27 shader thủ tục**, giao diện người dùng và bộ tài liệu kỹ thuật của **Kora War** thuộc bản quyền của **`huyplay`**.
- Dự án có sử dụng **tài liệu & mô hình 3D tham khảo từ Đấu Trường Chân Lý (Teamfight Tactics — TFT / Riot Games)** cho mục đích nghiên cứu kỹ thuật và trình diễn phi thương mại; mọi quyền sở hữu đối với tài sản gốc thuộc về Riot Games. Các tài nguyên nguồn mở đi kèm được ghi rõ giấy phép tại [`godot/assets/ATTRIBUTION.md`](godot/assets/ATTRIBUTION.md).
