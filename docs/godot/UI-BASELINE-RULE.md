# Quy chuẩn Thiết kế Giao diện `UI-Baseline` & Hiệu ứng Kỹ năng 3D — Kora War

> **Nguồn tham chiếu gốc:** Toàn bộ 11 ảnh chuẩn trong `Kora-War/UI-baseline/` (chuẩn mực Dark-Fantasy Medieval Mobile Card Battler kiểu *Castle Crush* kết hợp *TFT / Liên Quân*).
> **Phạm vi áp dụng:** Bắt buộc 100% trên mọi màn hình, nút bấm, thẻ tướng/phép, popup, HUD chiến đấu và hiệu ứng đòn đánh/kỹ năng 3D trong `Kora-War/godot/`.

---

## 1. Phân tích Hệ thống Bố cục & Ngôn ngữ Thị giác từ `UI-Baseline`

Qua phân tích chi tiết cả 11 màn hình trong `UI-baseline/`, ngôn ngữ thiết kế đạt cảm giác **game mobile thật 100%** nhờ 6 trụ cột thị giác khác biệt hoàn toàn với giao diện web phẳng:

1. **Khung Cột Đá & Cờ Hiệu Hoàng Gia Hai Bên (`CcSidePillars`):**
   - Mọi màn hình ngang tỷ lệ rộng (`16:9` → `19.5:9`) đều được đóng khung hai mép trái/phải bằng **cột đá thành cổ chạm nổi** kèm **cờ đuôi én treo trên thanh đồng mạ vàng**.
   - Ngoài sảnh / menu: Cờ **Xanh Hoàng Gia** hai bên. Trong trận đấu / kết quả: Cờ **Xanh (Ta)** bên trái — Cờ **Đỏ (Địch)** bên phải.

2. **Thanh Đỉnh Đồng Đúc & Vàng Kim (`CcHeaderBar`):**
   - Khung kim loại đồng sẫm (`#4A3828`) viền vàng vát góc lục giác (`#C89B3C` / `#FDE047`).
   - **Cụm Trái:** Nút Bánh răng vàng 3D (ở Sảnh) hoặc Mũi tên Vàng quay lại (ở màn con) + **Khiên Vương Miện Tím Cấp độ** đè lên thanh tiến trình XP xanh lam (`9468/10000`).
   - **Cụm Giữa:** Bảng tên vát cạnh lõm (`Chiến Tướng` ở Sảnh kèm huy hiệu Cúp Vàng bên dưới; hoặc tên màn hình `Cửa Hàng` / `Bộ Bài & Tướng`).
   - **Cụm Phải:** Hai ô tiền tệ vát cạnh tối màu cho **Ngọc Lục Bảo** và **Vàng**, mỗi ô có nút kim cương xanh lá `+` vát 4 cạnh nổi khối.

3. **Hình học Nút Bấm Vát Cạnh Đa Diện (`CcBevelButton` — Không dùng Bo Tròn CSS Đơn điệu):**
   - Nút hành động chính (`CHIẾN ĐẤU`, `TIẾP TỤC`, `KHÓA CẤM`, `XUẤT TRẬN`) là **khối bát giác vát góc 45°** có **4 lớp ánh sáng thật**:
     1. Viền kim loại vàng ngoài cùng (`#F59E0B` → `#FEF08A`).
     2. Mặt vát sáng phía trên (`#A78BFA` với nút Tím, `#4ADE80` với nút Xanh Ngọc, `#38BDF8` với nút Lam, `#FCD34D` với nút Vàng Cam).
     3. Mặt chính bão hoà cao (`#5B21B6` Tím Hoàng Gia / `#16A34A` Xanh Lục Bảo / `#0284C7` Lam Ngọc / `#D97706` Hổ Phách).
     4. Đế dày sẫm màu phía dưới tạo chiều sâu 3D bấm lún vật lý (`#3B0764` / `#14532D`).
   - Chữ trắng `Be Vietnam Pro Bold` cỡ lớn, **viền đen dày `4–6px`** kèm bóng đổ cứng hướng xuống.

4. **Giải phẫu Thẻ Tướng & Phép Chuẩn `UI-Baseline` (`CardView`):**
   - **Viên Pha Lê Mana Lục Giác Nhô Góc Trái-Trên (`CcManaCrystal`):** Viên ngọc 6 cạnh cắt giác xanh lam (`#38BDF8` / `#0284C7`), nhô nhẹ ra ngoài khung thẻ góc trên-trái, số chi phí trắng viền đen dày.
   - **Khung Phẩm Chất 4 Bậc:**
     - *Thường (`1–2 mana`):* Khung sắt rèn xám thép (`#64748B`).
     - *Hiếm (`3 mana`):* Khung vàng kim rực sáng (`#FACC15`) có quầng sáng ấm.
     - *Sử Thi (`4 mana`):* Khung tím thạch anh (`#D946EF`).
     - *Huyền Thoại (`5 mana`):* Khung vàng cam rực lửa (`#F97316`) đính **2 góc ngọc hồng ngọc tam giác** ở góc trên-phải & dưới-trái (chuẩn mẫu `Storm Elemental`), kèm vệt ánh kim quét chéo (`shine_sweep.gdshader`).
   - **Trạng thái Trên Tay Chiến Đấu (Battle Hand):**
     - Không in thanh chữ tên rườm rà đè lên chân dung khi đang đánh trận để nhìn rõ nghệ thuật tướng/phép.
     - **Khi đủ Mana:** Đầy đủ màu sắc; thẻ đang chọn/kéo **nhô cao `-18px`** kèm hào quang vàng.
     - **Khi thiếu Mana:** Áp dụng shader `card_portrait.gdshader` **khử màu trắng-đen 100% + vệt phản quang kính chéo** và đổi viên pha lê Mana sang xám đá!
   - **Trạng thái Kho Thẻ / Xây Bộ Bài:** Có nhãn cấp sao nhỏ trong ảnh và **thanh tiến độ số bản `▲ x/3`** màu xanh lá/lam ngay dưới đáy thẻ.

5. **Popup Chi Tiết Tướng Chuẩn `Storm Elemental` (`CardTooltip`):**
   - Khung nền Tím Đá Hoàng Gia (`#4C446E`), viền chỉ vàng mảnh (`#D4AF37`), nút `✕` vàng góc phải-trên.
   - Tiêu đề tên tướng trắng viền đen chính giữa + dòng phụ phẩm chất & Tộc/Hệ.
   - **Cột Trái:** Thẻ tướng cỡ lớn (`184×236`) + thanh số bản `1/3`.
   - **Cột Phải:** **6 hàng chỉ số dập nổi (`#5D5482`)** xếp dọc, mỗi hàng có biểu tượng màu bên trái (Kiếm = Sát thương, Tim đỏ = Máu, Cung = Tầm đánh, Giày cánh = Tốc chạy, Sao vàng = Hệ số 2★/3★, Huy hiệu = Tộc & Hệ), nhãn nhỏ phía trên và con số trắng đậm phía dưới.
   - **Hộp Đáy Lõm (`#2B3B4E`):** Mô tả đầy đủ kỹ năng đặc trưng & hiệu ứng cộng hưởng tiếng Việt.

6. **Bố cục Sảnh 3 Cột + Đế Dưới & Chiến Trường `UI-Baseline`:**
   - **Sảnh Chính (`lobby.tscn`):**
     - *Cột Trái:* Giá đá 4 ô Rương (`3` ô rương khóa `3h` + `1` ô đáy sáng xanh lục bảo `MỞ NGAY` mở màn hình nhận thưởng rương 3D!) + tab trượt xanh `<`/`>` mở bảng Tin Bang Hội.
     - *Trung Tâm:* Nền lâu đài tối huyền bí + Bệ Đá Dung Nham & Khiên Danh Hiệu (`Cao Thủ I`) trưng bày 3 tướng 3D sống động + Nút bát giác Tím khổng lồ **`CHIẾN ĐẤU`**.
     - *Cột Phải:* 4 bảng vát cạnh xếp dọc: `RƯƠNG THẮNG (V x/8)`, `ĐẤU DRAFT VS AI` (bảng vàng hổ phách nổi bật), `CỬA HÀNG TINH HOA` (bảng tím hồng có chấm `!` đỏ), `BỘ BÀI & TƯỚNG` (bảng tím hồng có huy hiệu số lượng xanh lá + 3 lá bài xoè & đe rèn) + tab `<` mở bảng Chế Độ Trong Ngày.
     - *Đế Dưới:* Khung hình thang mạ vàng chứa 6 nút vuông biểu tượng (Tin mới 4 tab, Chế độ Draft, Bang hội, Cẩm nang Tộc/Hệ, Cộng đồng, Xếp hạng).
   - **Chiến Trường (`battle.tscn`):**
     - *Thanh Đỉnh:* Khiên Vương Miện Xanh + Thanh Máu Lõi Xanh in số máu chính giữa + Cúp + `[🇻🇳] Chiến Tướng` (Trái) | Xấp Bài Đỏ Của Địch xoè ở mép trên giữa + Đồng hồ/Tốc độ | Thanh Máu Lõi Đỏ + Khiên Đỏ đối xứng (Phải).
     - *Mặt Sân 3D:* 3 làn cầu đá cổ ngăn cách bởi **4 thanh ray đồng & mạch dung nham phát sáng**, mũi tên đá chỉ hướng thả quân (`⇨`) đầu mỗi làn bên trái, tường thành pháo đài & chậu lửa rực cháy hai đầu.
     - *Thanh Đáy:* Nút bong bóng thoại trắng **`...`** (mở bảng **6 câu chat nhanh + 8 biểu cảm Reaction** kèm nút gạt tắt chat địch) + nút Tạm dừng | **Viên Pha Lê Mana Lớn + dãy 10 viên Ngọc Mana 3D** | **6 Thẻ Bài sát nhau** | **Chồng Bài Rút Xanh + Huy hiệu Cộng Hưởng** góc phải-dưới.
   - **Màn Hình Kết Quả (`result.tscn` & Kết thúc trận):**
     - **Khiên Chiến Công Chạm Nổi (`CcHeraldicShield`)** đội Vương Miện Vàng đính ngọc, 4 kèn đồng chiến thắng hai bên, dải ruy-băng uốn lượn in `CHIẾN THẮNG!` (vàng/đỏ) hoặc `THẤT BẠI!` (xanh lam), cúp cộng/trừ điểm, bảng tóm tắt MVP & nút bát giác Xanh Lục Bảo **`TIẾP TỤC`**.

---

## 2. Quy chuẩn Chuyển động Giao diện (UI Motion & Juice)

| Tương tác | Thông số Tween chuẩn |
|---|---|
| Nhấn giữ nút (`button_down`) | Co nhẹ `scale = Vector2(0.93, 0.93)` trong `0.06s` (`EASE_OUT`) |
| Nhả nút (`button_up`) | Bật nảy `scale = Vector2(1.0, 1.0)` trong `0.14s` (`TRANS_BACK`, `EASE_OUT`) |
| Chọn / Rê thẻ trên tay | Nâng `offset_transform_position.y = -18.0`, phóng `1.06×` trong `0.12s` |
| Mở Popup / Modal (`Settings`, `CardTooltip`, `Chest`) | Phóng từ `scale = Vector2(0.84, 0.84)` + `modulate.a = 0 -> 1` trong `0.20s` (`TRANS_BACK`) |
| Khiên Chiến Thắng / Thất Bại | Hạ từ `scale = Vector2(1.35, 1.35)` dập xuống `1.0` trong `0.28s` (`TRANS_BOUNCE` / `TRANS_BACK`) kèm rung nhẹ |
| Bong bóng Biểu cảm (Emote) | Phóng `0.2 -> 1.1 -> 1.0`, lơ lửng `1.8s` rồi mờ dần |

---

## 3. Quy chuẩn Hiệu ứng Đòn đánh & Kỹ năng Tướng 3D (`HeroSkillVfx`)

1. **Đòn đánh Cận chiến (`range <= 2.0`):** Bắt buộc sinh vệt chém lưỡi liềm 3D (`sword_slash.gdshader`) xoay theo hướng đánh của tướng, nhuộm màu nguyên tố Tộc (`Bình Minh` vàng kim, `Lâm Linh` lục bảo, `Hư Không` tím sẫm, `Băng Giá` lam băng, `Bão Tố` điện quang), kèm tia lửa va chạm và nháy sáng mục tiêu (`0.10s`).
2. **Đòn đánh Tầm xa (`range > 2.0`):** Đầu đạn 3D định hướng có lõi phát sáng + đuôi vệt năng lượng và tia loé đầu nòng.
3. **20 Kỹ năng Đặc trưng (`"skill"` event):** Mỗi tướng trong 20 tướng có tổ hợp Shader 3D riêng biệt (`elemental_pillar.gdshader`, `shockwave_rune.gdshader`, `energy_beam.gdshader`, `energy_dome.gdshader`, `sword_slash.gdshader` + hạt `CPUParticles3D`), tuyệt đối không can thiệp vào dữ liệu/RNG của `godot/scripts/core/`.

