# UX Spec — Kora War (Mobile Landscape 3D)

> **Ngôn ngữ:** Tiếng Việt · **Chuẩn tham chiếu:** `1280×720` (Landscape-only)

## 1. Nguyên tắc cốt lõi (Mobile-First Game Feel)
1. **Không giống trang web:** Mọi màn hình đều mở trên không gian 3D sống động (Sảnh 3D có tướng xoay, Đấu trường có ánh nắng/mây trôi) với các thẻ bài nổi, viền kim loại, nút bấm có độ nảy (`tween` scale `0.94 → 1.0`) và âm thanh phản hồi tức thì.
2. **Định cỡ chạm chuẩn ngón tay cái:** Vùng chạm tối thiểu **`88×88 px`** ở độ phân giải tham chiếu `1280×720` (~9mm thực tế trên iPhone ngang).
3. **Vùng an toàn tai thỏ (`Safe Area`):** Mọi thanh HUD quan trọng (Máu Trụ, Năng lượng, Tay bài, Nút Thoát/Cài đặt) nằm trong `SafeMarginContainer` tự động đọc `DisplayServer.get_display_safe_area()` khi chạy trên iOS/Android; nền 3D tràn toàn màn hình.
4. **Dẫn động theo sự kiện:** UI lắng nghe tín hiệu từ `Session` và `BattleController`, không polling mỗi frame.

## 2. Bản đồ luồng màn hình (Screen Flow)
```text
[Boot & Warmup]
      │
      ▼
[Sảnh 3D (Lobby)] ──► [Cài đặt (Overlay Popup)]
      ├──► [Xếp Bộ Bài (Deck Builder)] ──► Lưu về Sảnh
      ├──► [Đấu Draft (Cấm 2 → Chọn 8)] ──┐
      └──► [Vào Trận Nhanh] ──────────────┴──► [Đổi Bài Đầu Trận (Mulligan)]
                                                      │
                                                      ▼
                                               [Đấu Trường 3D (Battle)]
                                                      │
                                                      ▼
                                               [Kết Quả Trận Đấu (Result)]
                                                 ├──► Chơi Lại (Draft/Mulligan)
                                                 └──► Về Sảnh 3D
```

## 3. Đặc tả từng màn hình (Wireframe & Tương tác)

### 3.1. Sảnh 3D (`lobby.tscn`)
- **Nền:** Sân đấu thu nhỏ với 3 tướng đứng đầu bộ bài trình diễn hoạt ảnh `idle` trên bệ phát sáng, camera trôi nhẹ hình sin.
- **Trái trên:** Huy hiệu người chơi (Tên, Rank/Điểm, Tổng số trận thắng), nút `Cài đặt` góc phải trên.
- **Giữa dưới / Phải:** Card tóm tắt Bộ Bài hiện tại (8 chân dung mini + biểu tượng kích hoạt Tộc/Hệ dự kiến) + 3 nút hành động lớn:
  - `ĐẤU DRAFT VS AI` (nổi bật vàng-xanh)
  - `VÀO TRẬN NHANH` (bỏ qua Draft nếu muốn vào ngay Mulligan)
  - `BỘ BÀI & TƯỚNG` (mở Deck Builder)

### 3.2. Xây dựng bộ bài (`deck_builder.tscn`)
- **Trên:** Thanh lọc theo Tộc, Hệ, Giá Năng lượng (`Tất cả`, `1-2`, `3-4`, `5+`) và tab `Tướng (8)` / `Phép (3)`.
- **Trái (62%):** Lưới thẻ 3D chân dung tướng (nhấn để Thêm/Gỡ; nhấn giữ 0.35s mở Tooltip chi tiết kỹ năng & chỉ số).
- **Phải (38%):** Khay Bộ bài đang chọn + Bảng Cộng Hưởng Tộc/Hệ cập nhật trực tiếp mốc `2 / 4 / 6` + Nút `Mặc định`, `Lưu & Quay lại`.

### 3.3. Cấm & Chọn (`draft.tscn`)
- Giai đoạn 1 (**CẤM TƯỚNG**): Người chơi & AI mỗi bên cấm luân phiên tướng khỏi hồ 20 tướng (hiển thị dấu X đỏ).
- Giai đoạn 2 (**CHỌN ĐỘI HÌNH**): Chọn luân phiên tới đủ 8 tướng mỗi bên; thanh trên hiển thị đồng hồ gợi ý lượt & đội hình đã chọn hai bên; có nút `Chọn nhanh` để người chơi test/vào trận nhanh nếu muốn.

### 3.4. Đổi bài đầu trận (`mulligan.tscn`)
- 4 thẻ bài khởi đầu bày ngang giữa màn hình trên nền đấu trường làm mờ nhẹ.
- Chạm vào thẻ để đánh dấu `ĐỔI LÁ NÀY` (tối đa 2 lá); nút `XÁC NHẬN & XUẤT TRẬN` thực hiện đổi bài từ bộ bài và bắt đầu trận.

### 3.5. Đấu trường 3D (`battle.tscn` HUD)
- **Top Bar:**
  - Trái: Thanh máu Nhà Chính Ta + 2 Trụ Phụ (`xanh lam`).
  - Giữa: Đồng hồ trận (`03:00` → Phút Tăng Tốc `2x` ở `01:30` đổi màu vàng rực) + nút Tốc độ (`1× / 2×`), Tạm dừng/Cài đặt.
  - Phải: Thanh máu Nhà Chính Địch + 2 Trụ Phụ (`đỏ`).
- **Trái giữa (thu gọn được):** Dải huy hiệu Tộc/Hệ đang kích hoạt trên sân ta (`1/2`, `2/2`, `4/4` sáng màu theo `traits.ts`).
- **Bottom Bar (Tay bài & Mana):**
  - Trái: Ô `Bài Kế Tiếp` thu nhỏ + Thanh Năng lượng chia 10 vạch (`0.0 – 10.0`, chớp sáng khi đủ mana đặt thẻ).
  - Giữa-Phải: 4 lá bài lớn (`>= 108×136 px`). Khi kéo một lá lên:
    - Thẻ thu gọn thành **Hình chiếu 3D (Hologram)** chạy theo ngón tay/chuột trên mặt phẳng sân `y = 0`.
    - Vùng nửa sân ta (`x <= -1.0` và hợp lệ) tô **xanh lam phát sáng**; vùng cấm thả tô **đỏ** kèm dòng nhắc ngắn (`Chưa đủ Năng lượng` hoặc `Ngoài vùng triển khai`).
    - Thẻ **Phép** hiển thị vòng tròn bán kính tác dụng `AOE` trên toàn sân.
    - Trả thẻ về dưới tay bài tự động huỷ lệnh mà không mất mana.
- **Điều khiển Camera trong trận:** Kéo 1 ngón trên vùng trống (không kéo thẻ) để lia nhẹ `X` dọc chiến tuyến (`-10..+10`); chụm 2 ngón hoặc cuộn chuột để zoom `11m..22m`; nhấn đôi nút tâm để đưa về góc nhìn chuẩn.

### 3.6. Kết quả (`result.tscn`)
- Biểu ngữ `CHIẾN THẮNG!` (vàng kim) hoặc `THẤT BẠI` (đỏ thép) nổi bật trên sân 3D làm chậm.
- Thẻ **Tướng MVP** đứng bệ 3D giữa màn hình kèm tổng sát thương gây ra, số lượt nâng sao cao nhất (`2★/3★`), các mốc Tộc/Hệ đã kích.
- Nút `ĐẤU LẠI` và `VỀ SẢNH`.

## 4. Ma trận kiểm thử đa màn hình (Responsive Matrix)
Mọi màn hình phải vượt qua `test_ui_layout.gd` và kiểm tra trực quan qua ảnh chụp QA ở 4 tỷ lệ:
1. `1280×720` (16:9 chuẩn tham chiếu)
2. `844×390` (2.16:1 iPhone 14/15/16 ngang — kiểm tra tai thỏ & nút >= 44pt)
3. `1536×720` (21:9 siêu rộng — kiểm tra neo HUD 2 cạnh & nền 3D tràn)
4. `1024×768` (4:3 iPad — kiểm tra tay bài không che sân đấu)

