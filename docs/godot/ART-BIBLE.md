# Art Bible — Kora War (Godot 4.7 Mobile 3D)

> **Ngôn ngữ:** Tiếng Việt · **Tham chiếu thị giác:** TFT Mobile / Đấu Trường Chân Lý + Clash Royale + Liên Quân Mobile

## 1. Tuyên ngôn bản sắc thị giác (Visual Identity Statement)
Sáng rõ, rực rỡ sắc kim loại vàng-đồng trên nền đá cổ sáng màu và dòng sông năng lượng lam ngọc. Khác biệt hoàn toàn với nền web tối u ám, **Kora War 3D** đặt trận chiến dưới ánh mặt trời vàng ấm chếch 48° và bầu trời HDRI trong trẻo để từng silhouette tướng Liên Quân/Riot và hiệu ứng sao nâng cấp 1★/2★/3★ bật nổi tức thì ở góc nhìn chiến thuật trên màn hình điện thoại 6.1 inch.

## 2. Bầu không khí & Ánh sáng (Mood & Lighting)
- **Renderer:** `mobile` (Vulkan/Metal Forward+ rút gọn cho iOS & macOS, MSAA 2x, không dùng SDFGI/SSIL/SSR/SSAO/VolumetricFog).
- **Mặt trời chính (`DirectionalLight3D`):** Góc cao `-50°` X, `-30°` Y, màu `#FFF2D6` (vàng nắng ấm), năng lượng `1.35`, đổ bóng mềm `2048×2048` với `shadow_bias = 0.03`.
- **Ánh sáng môi trường (`WorldEnvironment`):**
  - `Sky` HDRI Poly Haven 1K (`background_mode = BG_SKY`, năng lượng bầu trời `0.9`) + `ProceduralSkyMaterial` dự phòng.
  - `ambient_light_source = AMBIENT_SOURCE_SKY`, `tonemap_mode = TONE_MAPPER_AGX` (tận dụng AgX của Godot 4.6+), `glow_enabled = true` nhẹ nhàng (`intensity = 0.45`, xử lý trước tonemapping theo chuẩn 4.6+/4.7).
- **Mặt sân 3D (`arena_builder.gd`):** Vật liệu PBR từ texture Gemini `public/design/arena/*.webp` (đá lát sa thạch sáng, thảm cỏ xanh rêu hai cánh, dòng sông phản xạ xanh ngọc `roughness = 0.18`).

## 3. Ngôn ngữ hình khối (Shape Language)
- **Tướng Đồng minh (Xanh Lam):** Đế chân tròn phát sáng màu `#38BDF8`, thanh máu mảnh bo tròn trên đầu kèm huy hiệu cấp sao (`★`, `★★`, `★★★`).
- **Tướng Địch (Đỏ Cam):** Đế chân tròn `#FB7185`, hướng nhìn `-X` về phía Nhà Chính người chơi.
- **Trụ & Nhà Chính:** Khối tháp đá bát giác vát cạnh mạnh, tinh thể lõi xoay nhẹ trên đỉnh; khi mất máu xuất hiện vòng sáng nứt & tia lửa.
- **Thẻ bài trên tay:** Khung bo góc `14px`, viền vàng cổ điển `#D4AF37` (đổi viền Bạch Kim cho 2★ và Hoàng Kim rực sáng cho 3★), nền tối bán trong suốt `#111827CC` để tương phản tối đa với chân dung 3D render sẵn qua `SubViewport`.

## 4. Hệ thống màu sắc (Color System)
Kế thừa trực tiếp bảng màu Tộc/Hệ từ `src/data/traits.ts` để giữ sự thống nhất giữa dữ liệu mô phỏng và giao diện:
- **Nền tối UI & Panel:** `#0F172A` (Slate 900, alpha 88%) · Viền kim loại: `#D4AF37` (Vàng) / `#475569` (Thép).
- **Nhấn chính & Năng lượng (Mana):** `#38BDF8` → `#0284C7` (Lam Năng lượng).
- **Phê duyệt / Chiến thắng:** `#22C55E` · **Cảnh báo / Sát thương:** `#EF4444` · **Thăng cấp Sao:** `#FACC15`.
- **Bảng màu 12 Tộc/Hệ (`traits.ts`):** Giữ nguyên mã hex gốc (`Đế Quốc`, `Bóng Đêm`, `Tinh Linh`, `Hư Không`, `Vệ Binh`, `Xạ Thủ`, `Pháp Sư`, `Đấu Sĩ`, `Sát Thủ`, `Hỗ Trợ`, v.v.) để đồng bộ badge HUD và hiệu ứng aura chân tướng.

## 5. Chỉ dẫn mô hình nhân vật & Chuẩn hoá kích thước (Character Direction)
- Sử dụng 20 mô hình GLB Khada/Riot hợp pháp bản quyền trong `assets/riot/heroes/`.
- Mọi mô hình khi nạp qua `HeroModel` đều được tính **AABB thực tế** để ép chiều cao chuẩn:
  - Tướng nhỏ / Xạ thủ / Pháp sư: `1.55 m`
  - Đấu sĩ / Đỡ đòn / Boss chi phí cao: `1.85 m – 2.10 m`
  - Hệ số phóng đại theo cấp sao: `1★ = 1.0×`, `2★ = 1.15×`, `3★ = 1.32×` + vòng hào quang vàng xoay dưới chân.
- **Hoạt ảnh (`AnimationPlayer`):** Hòa trộn mượt (`blend_time = 0.12s`) giữa `idle`, `run`, `attack`, `cast`, `death`; tự suy diễn tên animation theo từ khoá nếu GLB đặt tên khác nhau.
- **Fallback thủ tục:** Nếu không tìm thấy file GLB (ví dụ môi trường test nhẹ), tự sinh tượng hình khối chuẩn màu Tộc/Hệ có hướng mặt rõ ràng để game không bao giờ mất hình hoặc crash.

## 6. Kiến trúc chữ & Biểu tượng (Typography & Iconography)
- **Phông chữ chính:** `Be Vietnam Pro` (Regular, SemiBold, Bold) hỗ trợ đầy đủ dấu tiếng Việt không bị lỗi glyph trên iOS/macOS.
- **Cỡ chữ tối thiểu:** `14px` cho thông số phụ, `16px–18px` cho mô tả kỹ năng/HUD, `24px–32px` cho tiêu đề và số sát thương bay.
- **Biểu tượng:** Bộ SVG vector tự vẽ sắc nét trong `assets/ui/icons/` (vương miện, kiếm, khiên, mana, sao, cài đặt, âm thanh, đổi bài).

## 7. Ngân sách hiệu năng đồ hoạ (Technical Art Budgets)
- Số tam giác mỗi tướng: **≤ 15,000 tris**.
- Tổng đơn vị hiển thị tối đa đồng thời trên sân: **≤ 40 units**.
- Tổng Draw Calls mục tiêu trong trận: **≤ 120 calls** (dùng chung material PBR cho mặt sân, MultiMesh/Pool cho thanh máu & hạt VFX).
- Thời gian dựng khung hình mục tiêu: **≤ 16.6 ms (60 FPS)** trên macOS Apple Silicon & iPhone đời mới; preset **"Thấp"** tắt shadow mềm & giảm hạt VFX xuống 50% để bảo đảm pin/nhiệt trên thiết bị yếu.

