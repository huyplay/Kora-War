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
3. **20 Kỹ năng Đặc trưng (`"skill"` event):** Mỗi tướng trong 20 tướng có tổ hợp Shader 3D riêng biệt (`elemental_pillar.gdshader`, `shockwave_rune.gdshader`, `energy_beam.gdshader`, `energy_dome.gdshader`, `sword_slash.gdshader` + hạt `CPUParticles3D`), kèm **bảng hiệu chiêu thức 3D bay lên (`★ NHẬT TRẢM!`, `★ TINH TIỄN!`, `★ HỐ SAO!`, `★ BĂNG GIÁP!`)**, tuyệt đối không can thiệp vào dữ liệu/RNG của `godot/scripts/core/`.

---

## 4. Quy chuẩn Bộ Icon 3D (`CcIcons`), Phân Hoá 5 Hệ Chiến Đấu & Tương Tác Trụ / Thành (`v4`)

1. **Thư viện Biểu tượng Giả Tưởng 3D (`CcIcons` — `godot/scripts/ui/widgets/cc_icons.gd`):**
   - Toàn bộ biểu tượng Hệ, Tộc và Chỉ số được vẽ trực tiếp bằng đa giác chuyển sắc GPU (`draw_polygon`) thay vì ký tự văn bản đơn điệu:
     - **5 Hệ Chiến Đấu (`draw_role_icon`):** `guardian` (*Đỡ Đòn* — Khiên Tháp Bạc Lam), `vanguard` (*Cận Chiến* — Song Kiếm Vàng Hổ Phách), `ranger` (*Đánh Xa* — Cung Tên Ngọc Lục Bảo), `mage` (*Pháp Sư* — Tinh Thể Cổ Ngữ Tím), `support` (*Hỗ Trợ* — Đôi Cánh Ánh Dương Vàng Kim).
     - **5 Tộc Nguyên Tố (`draw_origin_icon`):** `dawn` (*Bình Minh*), `grove` (*Lâm Linh*), `void` (*Hư Không*), `frost` (*Băng Thệ*), `storm` (*Lôi Đình*).
     - **6 Chỉ Số Lò Rèn (`draw_stat_icon`):** `sword` (Sát thương), `heart` (Máu tối đa), `bow` (Tầm đánh), `boot` (Tốc chạy), `star` (Hệ số sao), `cooldown` (Đồng hồ hồi chiêu).
   - Hiển thị đồng bộ trên góc phải-trên mọi thẻ tướng (`CardView`), 7 thanh lọc hệ ở `DeckBuilder`, 6 hàng chỉ số `CardTooltip`, huy hiệu Cộng Hưởng trên `BattleHUD` và huy hiệu đầu thanh máu 3D (`HPBar3D`).

2. **Phân Hoá Rõ Ràng 5 Hệ Chiến Đấu Trên Sân 3D (`UnitView` + `HPBar3D` + `VfxPool`):**
   - **Đỡ Đòn (`guardian` — Hộ Vệ):** Vòng hào quang pháo đài dưới chân + vòng khiên kim loại bật nảy khi ra đòn nện đất chấn động (`guardian_slam`).
   - **Cận Chiến (`vanguard` — Tiên Phong):** Lao người nghiêng tới trước `0.36 rad`, chém chữ `X` song kiếm (`vanguard_flurry`) hoặc bổ đại kiếm rộng; sát thủ `Nyx` có vệt tàn ảnh tím khi dịch chuyển ra hàng sau.
   - **Đánh Xa (`ranger` — Du Hiệp):** Giật lùi thân khi nhả dây cung, tia lửa đầu nòng xanh ngọc và mũi tên bay quỹ đạo căng ngang tốc độ cao.
   - **Pháp Sư (`mage` — Thuật Sư):** Bay lơ lửng nhẹ trên mặt đất khi tụ phép, vòng cổ ngữ xoay dưới chân và cầu năng lượng bay vòng cung cao kèm đuôi hạt.
   - **Hỗ Trợ (`support` — Dẫn Linh):** Nhịp nhún hài hoà, sóng ánh kim lan toả dưới chân khi truyền linh lực / tạo khiên / hồi máu.
   - **Thanh Nộ / Hồi Chiêu Trực Tiếp & Trạng Thái Khống Chế 3D:** Ngay dưới thanh máu 3D mỗi tướng có **thanh tích năng lượng vàng kim** đầy dần tới lúc tung Tuyệt Kỹ; tướng bị đóng băng/choáng hiện lồng tinh thể băng xoay 3D (`_cc_prism`), tướng tăng tốc hiện vòng gió vàng (`_haste_ring`).

3. **Tương Tác Công Thành Trụ (`Tower`) & Lõi Thành (`Core`) (`StructureView` + `BattleController` + `BattleHUD`):**
   - **Cầu Pha Lê Pháo Đài:** Đỉnh mỗi Trụ và Lõi có khối tinh thể năng lượng xoay lơ lửng theo màu phe; khi Trụ bắn (`projectile` không có `heroId`), tinh thể loé sáng giật nảy và phóng **đạn pháo công thành cỡ lớn** từ độ cao `y = 3.65` cắm xuống mục tiêu.
   - **Phản Hồi Bị Công Phá:** Mỗi đòn tướng đánh vào Trụ làm thân trụ rung lắc đàn hồi, bắn tia lửa đá vỡ và nảy **số sát thương công thành cỡ lớn màu vàng cam** ngay trên thân trụ.
   - **Hư Hại Cấp Tiến:** Trụ dưới `68%` máu bốc khói đen âm ỉ; dưới `36%` máu bùng lửa cháy rực kèm vòng cảnh báo cam nhấp nháy dưới chân trụ trước khi sụp đổ. Khi Lõi Thành bị đánh trúng, vòm khiên năng lượng loé sáng và thanh máu Lõi trên HUD rung giật kèm viền cảnh báo đỏ.

---

## 5. Quy chuẩn Chiều Sâu Chiến Thuật, Âm Thanh 5 Hệ & Góc Máy (`v5`)

1. **Bóng Tướng Hologram 3D, Vòng Tầm Đánh & Báo Hiệu Hợp Nhất Sao (`ArenaBuilder` + `CardDrag`):**
   - Kéo thẻ tướng ra làn đường hiển thị trực tiếp mô hình `HeroModel` bán trong suốt tại điểm thả kèm vòng tròn tầm đánh thực tế (`atk_range`) và tia năng lượng vàng **`★ HỢP NHẤT 2★/3★!`** nối tới tướng đồng minh cùng loại trên làn.
   - Kéo thẻ phép hiển thị vòng tròn bán kính nổ và các vòng khoá mục tiêu màu lục bảo (đồng minh) hoặc cam đỏ (kẻ địch/trụ) nằm trong vùng ảnh hưởng.

2. **Bảng Đếm Sát Thương Trực Tiếp Kiểu TFT & Biểu Ngữ Chiến Sự (`BattleHUD` + `BattleController` + `Result`):**
   - Nút `⚔ DPS` mở ngăn kéo xếp hạng sát thương trực tiếp của 5 tướng chủ lực trên sân kèm huy hiệu hệ 3D và thanh tiến độ theo màu vai trò; màn hình Kết quả hiển thị biểu đồ thanh ngang Top 3 tướng đóng góp sát thương cao nhất.
   - Biểu ngữ hoàng gia giữa trận (`CcRibbonHeader`) tự động công bố khi **Phá Huỷ Trụ Địch**, **Mất Trụ Phòng Thủ**, **Hợp Nhất 2★ / Thánh Hoá 3★** và **Tăng Tốc Năng Lượng X2**.

3. **Cẩm Nang 5 Tộc × 5 Hệ, Đường Danh Vọng & Âm Thanh 5 Hệ Vũ Khí (`Lobby` + `AudioBus` + `CameraRig`):**
   - Thanh dock vàng ở Sảnh mở trực tiếp **Cẩm Nang 5 Tộc Nguyên Tố & 5 Hệ Chiến Đấu** và **Đường Danh Vọng / Bảng Xếp Hạng Cao Thủ**; chạm vào 3 tướng 3D trên bệ dung nham kích hoạt động tác chiến đấu + âm thanh vũ khí + cửa sổ `CardTooltip`.
   - `AudioBus` tổng hợp âm thanh 16-bit riêng cho từng hệ vũ khí (`guardian`, `vanguard`, `ranger`, `mage`, `support`), pháo trụ, cảnh báo lõi thành, kèn đồng chiến sự và tự động hạ nhạc nền (`duck_bgm`) khi nổ trụ hoặc tung tuyệt kỹ; `CameraRig` lia mượt theo trọng tâm giao tranh và thu phóng điện ảnh vào Lõi Thành khi kết trận.

---

## 6. Quy chuẩn Đấu Trực Tuyến PvP 1v1, Hướng Dẫn Tân Thủ & Lưu Trữ Nguyên Tử (`v6`)

1. **Đấu Trực Tuyến PvP 1v1 Thời Gian Thực (`PvpClient` + `Lobby` + `Mulligan` + `BattleController` + `BattleHUD`):**
   - `PvpClient` giao tiếp trực tiếp với máy chủ backend (`/api/player`, `/api/pvp/create`, `/api/pvp/join`, `/api/pvp/state`, `/api/pvp/command`, `/api/pvp/reaction`, `/api/pvp/leave`) kèm cookie phiên `kw_player`.
   - Mọi toạ độ đơn vị, trụ, vùng phép, tay bài và biểu cảm 2 chiều được đồng bộ theo `OnlineState` đối xứng (`side = 0` luôn là người chơi cục bộ bên trái, `side = 1` là đối thủ bên phải).

2. **Hướng Dẫn Tân Thủ Tương Tác Bàn Tay Vàng (`BattleHUD`):**
   - Lần đầu vào trận (hoặc kịch bản `battle-tutorial`), bảng cố vấn chiến thuật góc phải-trên cùng **găng tay hoàng gia 3D chuyển động theo cung chấm vàng** dẫn người chơi qua 4 bước (*Thả Đỡ Đòn → Yểm trợ Đánh Xa/Pháp Sư → Hợp Nhất 2★ → Xung Kích Lõi Cộng Hưởng*), trao thưởng `+200 Vàng` khi hoàn tất và có nút `BỎ QUA` tức thì.

3. **Lưu Trữ Nguyên Tử & Kinh Tế Lò Rèn Thật (`Session` + `CcHeaderBar` + `CardTooltip`):**
   - `Session.save_to_disk` ghi ra tệp tạm `.tmp` rồi đổi tên nguyên tử sang `save.json` kèm bản sao lưu `.bak` tự động khôi phục khi tệp chính hỏng (`test_session.gd`).
   - Toàn bộ Vàng, Ngọc, XP và `cardLevels` cập nhật trực tiếp khi mở rương, mua tướng ưu đãi hằng ngày, rèn thẻ trong `CardTooltip` và kết thúc trận đấu.

---

## 7. Quy chuẩn Cấm Chọn Online 1v1, Rạp Phát Lại Replay 3D & Xuất Bản 4 Nền Tảng (`v7`)

1. **Đấu Trường Cấm & Chọn Trực Tuyến 1v1 (`PvpClient` + `Draft` + `Lobby`):**
   - Sảnh Phòng Đấu PvP cho phép chọn giữa **Bộ Bài 14 Lá (`mode: "custom"`)** và **Cấm Chọn 1v1 (`mode: "draft"`)**; màn hình `draft.gd` đồng bộ trực tiếp `packet.draft` từ máy chủ (`/api/pvp/draft` `ban`/`pick`) và tự động chuyển thẳng sang trận chiến khi hoàn tất 10 lượt chọn.

2. **Nhật Ký Chiến Sự & Rạp Phát Lại Replay 3D Tất Định (`BattleController` + `BattleHUD` + `Lobby`):**
   - `BattleController` ghi lại các lệnh người chơi theo đúng tick 20 Hz vào `Session.matchHistory` (tối đa 8 trận gần nhất) và phát lại khớp 100% trạng thái PRNG từng bit ở tốc độ `1× / 2× / 4×` với thanh điều khiển **Rạp Replay 3D** trên `BattleHUD`.

3. **Hồ Sơ Chiến Tướng, Máy Chủ LAN/Cloud & Cấu Hình 4 Nền Tảng (`SettingsPopup` + `export_presets.cfg`):**
   - Hộp thoại Cài Đặt cho phép đổi Danh hiệu Chiến Tướng, cấu hình địa chỉ máy chủ PvP (`http://...`) và kích hoạt lại **Hướng Dẫn Tân Thủ Bàn Tay Vàng** bất kỳ lúc nào.
   - `export_presets.cfg` cấu hình sẵn đủ 4 nền tảng xuất bản (`macOS`, `iOS`, `Web` tắt `SharedArrayBuffer` tránh lỗi COOP/COEP, và `Android` `arm64-v8a` `ETC2/ASTC`).

---

## 8. Quy chuẩn Độ Sâu Vật Liệu 3D, Nút Ngà Sảnh & Tinh Chỉnh HUD (`v8`)

1. **Vật Liệu Đá Quý, Xu Vương Miện, Cúp Vàng & Đinh Tán Kim Loại (`CcDraw` + `ThemeFactory` + `CcSidePillars` + `CcHeaderBar`):**
   - **Ngọc Lục Bảo 8 Giác (`draw_gem_3d`):** Cắt giác chữ nhật đứng kiểu *Castle Crush* với mặt bàn sáng trắng-ngọc phía trên-trái; nút cộng tiền tệ (`draw_diamond_plus`) vát 4 mặt kim cương xanh lá có dấu `+` viền đậm.
   - **Đồng Xu Vương Miện Dày Cạnh (`draw_coin_3d`) & Cúp Vàng 3D (`draw_trophy_3d`):** Đồng xu có gờ đồng nghiêng 3D và dập nổi vương miện 3 đỉnh ở tâm; toàn bộ huy hiệu cúp trên Thanh Đỉnh, Khiên Danh Vọng và HUD Trận Đấu sử dụng cúp vàng 3D có hai quai, dải phản quang dọc và đế bậc thay cho ký tự văn bản phẳng.
   - **Đinh Tán & Cờ Hiệu Thêu Chỉ Vàng:** Các mối nối bậc trên `CcHeaderBar`, 4 góc kệ rương đá Sảnh, đế hình thang dock và thẻ Hiếm đều đính đinh tán kim loại (`draw_rivet`); cột đá `CcSidePillars` đổ bóng sâu `22px` vào mép màn hình, đầu thanh treo cờ gắn quả cầu vàng 3D và thân cờ dệt huy hiệu thoi hoàng gia chuyển động theo gió.
   - **Ô Nhập Liệu Lõm & Nút Đóng Khối Đỏ 3D (`ThemeFactory`):** Toàn bộ `LineEdit` dùng rãnh lõm tím than viền vàng khi chọn; toàn bộ hộp thoại & ngăn kéo (`Store`, `Clan`, `Event`, `PvP`, `History`, `Settings`, `CardTooltip`, `DPS Drawer`) đồng bộ 100% nút đóng bát giác đỏ vát cạnh 3D (`ThemeFactory.make_close_button`).

2. **Tượng Đài Song Kiếm Khiên Hoàng Gia 3D & Đế Nút Ngà Sảnh (`Lobby` + `CcBevelButton` + `CcHeraldicShield`):**
   - Phía sau bệ dung nham trung tâm Sảnh là **Tượng Đài Khiên Vương Miện & Song Đại Kiếm Chéo 3D** bằng thép bóng và vàng kim kèm tinh thể lam ngọc phát sáng.
   - Sáu nút chức năng ở đế hình thang dưới cùng Sảnh (`THƯ`, `SỰ KIỆN`, `BANG`, `TỘC HỆ`, `SHOP`, `XẾP HẠNG`) sử dụng hệ màu **Ngà Chạm Nổi (`"ivory"` preset)** viền vàng kim tạo độ tương phản sắc nét đúng chuẩn `UI-baseline`.

3. **Thanh Máu Phủ Kính 2 Viền, Công Tắc Trượt Biểu Cảm & Hào Quang Lõi Cộng Hưởng (`BattleHUD` + `CardView`):**
   - Thanh máu Lõi Thành hai phe có lớp phủ phản quang kính phía trên kèm **viền kép (viền trắng trong + viền đen ngoài)** giúp đọc rõ lượng máu trong mọi hiệu ứng giao tranh.
   - Ngăn kéo Biểu cảm sử dụng **công tắc trượt 2 nửa 3D (`[✓|⬜]` bật / `[⬜|✕]` tắt)**; nút Tạm dừng góc trái-dưới là khối đá bát giác khắc biểu tượng `❚❚` rõ nghĩa; chồng bài lam góc phải-dưới có vòng cung tiến trình năng lượng xanh lam và bùng hào quang vàng rực khi Lõi Cộng Hưởng đạt `100%`.

---

## 9. Quy chuẩn Phòng Cấm Chọn Snake, Đổi Bài Lật Thẻ 3D, Ánh Kim Nút Bấm & Mở Rương Đa Bước (`v9`)

1. **Phòng Hội Đồng Cấm & Chọn Snake (`Draft` + `CardView`):**
   - Thanh phụ phía trên hiển thị trực tiếp **Dãy 10 Lượt Snake (`T Đ Đ T T Đ Đ T T Đ`)** với viền sáng vàng ở lượt hiện tại; lưới 20 tướng tự động co giãn từ `5 → 7` cột căn giữa từ điện thoại đến màn hình siêu rộng (`1536×720`).
   - Hai cột Đội Ta / Đội Địch hiển thị trực tiếp **2 ô ảnh chân dung tướng bị cấm gạch chéo đỏ**, 5 ô chọn kèm huy hiệu Hệ + Tộc `CcIcons` và **tổng hợp Tộc/Hệ kích hoạt trực tiếp** ở chân cột; các thẻ trên lưới mang bảng bát giác 3D (`ĐÃ CẤM` kèm xích đỏ gạch chéo, `✓ ĐỘI TA`, `⚔ ĐỘI ĐỊCH`, `CHỌN CẤM`).

2. **Đổi Bài Đầu Trận Lật Thẻ 3D & Màn Khởi Động Hoàng Gia (`Mulligan` + `Boot`):**
   - Màn `Mulligan` bổ sung Thanh Đỉnh `CHUẨN BỊ XUẤT TRẬN`, camera lia chậm trên đấu trường 3D, đồng hồ pha lê đếm ngược, huy hiệu Vai trò / Phép thuật dưới từng lá bài, chỉ báo **Mana TB tay đầu** và hiệu ứng lật ngang 3D (`scale.x`) kèm nhãn nổi `↻ ĐỔI BÀI`.
   - Màn `Boot` đồng bộ khung cột đá hai bên, huy hiệu Khiên Vương Miện & Song Đại Kiếm đính ngọc 3D cùng thanh tiến trình viền vàng đôi.

3. **Hạt Ánh Kim Thời Gian Thực & Mở Rương Lật Bài Đa Bước (`CcBevelButton` + `Lobby`):**
   - Các nút hành động trọng tâm (`CHIẾN ĐẤU`, rương `MỞ NGAY`, `XUẤT TRẬN NGAY!`, `NHẬN THƯỞNG`, `LƯU & VỀ SẢNH`, `OK · VỀ SẢNH`) bật `set_sparkle(true)` tạo dải phản quang quét chéo và các ngôi sao vàng 4 cánh lấp lánh theo chu kỳ.
   - Hoạt cảnh Mở Rương tại Sảnh cho phép nhấn chồng bài lam có huy hiệu đếm lùi đỏ-vàng hoặc nút `LẬT THẺ TIẾP` để **lật 3D từng thẻ tướng nhận thưởng** rồi chuyển sang màn **Tổng Kết Báu Vật (3/3 Thẻ)** trước khi cộng Vàng/Ngọc/XP vào hồ sơ.

---

## 10. Quy chuẩn Hiệu Ứng Mở Rương / Rèn Tướng, Bộ Âm Thanh `SFX`, Nhiệm Vụ Ngày & Tập Luyện Sandbox 3D (`v10`)

1. **Bộ Âm Thanh Tổng Hợp 16-bit & Hạt Tiền Tệ Bay (`AudioBus` + `UiFx` + `CcHeaderBar`):**
   - `AudioBus` bổ sung 11 hiệu ứng âm thanh riêng biệt không cần tệp ngoài: `chest_rumble` (rung chốt sắt rương), `chest_burst` (bung nắp rương + hợp âm pha lê 5 nốt), `card_flip`, 4 cấp âm thanh lật thẻ theo phẩm chất (`card_reveal_common` → `rare` → `epic` → `legendary`), `anvil_strike` (búa thép đập đe kèm tiếng xèo tàn lửa), `hero_ascend` (kèn đồng thăng cấp 5 nốt), `coin_fly` và `quest_claim`.
   - `UiFx.spawn_currency_burst` phóng các đồng xu vương miện 3D, ngọc lục bảo 8 giác và khiên XP bay theo đường cong Bezier từ Rương / Lò Rèn / Nhiệm Vụ bay thẳng vào đúng ô Vàng, Ngọc, XP trên `CcHeaderBar` kèm nháy sáng viền ô (`pulse_well`) và rung chấn `shake_control` tuân thủ cài đặt `shakeStrength` / `reduceFlash`.

2. **Nghi Thức Búa Thợ Rèn Thăng Cấp Tướng (`CardTooltip` + `Lobby`):**
   - Mọi thẻ tướng trong `CardTooltip` hiển thị trực tiếp **chỉ số tăng thêm khi rèn (`Rèn → X ▲+Y`)** màu xanh ngọc; nhấn `⚒ RÈN CẤP` kích hoạt hoạt cảnh búa vàng 3D giáng xuống góc thẻ bắn 22 tia lửa kim cương, rung hộp thoại, hiện biểu ngữ **`⚒ THĂNG CẤP RÈN (+5% SỨC MẠNH)`** và phóng 4 vương miện XP bay lên thanh đỉnh.
   - Rương mở tại Sảnh có vòng 10 tia sáng vàng xoay liên tục 60 FPS cùng xu vàng và ngọc lục bảo nhấp nhô bên trong miệng rương phát sáng.

3. **Vòng Lặp Nhiệm Vụ Ngày, Thành Tựu & Tập Luyện Sandbox 3D (`Session` + `Lobby` + `BattleController` + `BattleHUD`):**
   - Sảnh Chính gắn trực tiếp nút **`📜 NHIỆM VỤ`** và ô dock **`NHIỆM VỤ`** có huy hiệu đếm số phần thưởng sẵn sàng nhận (`claimable_quest_count`) cho 5 Nhiệm Vụ Ngày + 5 Thành Tựu Chiến Trường, hỗ trợ nút **`ĐẾN NGAY ▶`** điều hướng thẳng tới hoạt động tương ứng.
   - Nút **`🎯 TẬP LUYỆN`** ở Sảnh mở thẳng **Phòng Tập Sandbox 3D**: Mana & Lõi Cộng Hưởng tự hồi đầy `10/10` (`100%`), bảng điều khiển góc phải cho phép chọn `★ / ★★ / ★★★`, phe Ta / Địch, 3 làn đường, thả tự do mọi tướng trong 20 tướng + 4 phép, gọi **Cọc Thử Đam 5000 Máu**, bật/tắt AI, hồi đầy máu Trụ/Thành và xoá sân đo sát thương trực tiếp cùng bảng `⚔ DPS`.

---

## 11. Nâng Cấp Trải Nghiệm Chiến Đấu & Meta Từ TFT / Liên Quân / Castle Crush (`v11`)

1. **VFX Chiến Đấu Đa Tầng 3D (`VfxPool` + `UnitView` + `HeroModel` + `HpBar3D` + `CameraRig` + `StructureView`):**
   - **Thả Quân Kiểu Castle Crush:** Tướng mới ra sân rơi từ trên cao kèm nén giãn đàn hồi, vòng khói bụi mặt đất (`deploy_dust`) và âm thanh `deploy_drop`.
   - **Hợp Thể Sao Kiểu TFT (`2★` / `3★`):** Trụ sáng thăng sao xoay + vương miện sao vàng 3D quay liên tục trên đầu tướng `3★` (`_crown_piv`) kèm `star_up_3`.
   - **Tuyệt Kỹ Kiểu Liên Quân:** `CameraRig.punch_in` thu nhẹ góc máy hướng tâm giao tranh kết hợp vòng tụ năng lượng, `HeroModel.flash_rim` ánh kim và âm thanh `ult_cast`; đồng thời phát hiệu ứng nổ linh hồn khi tướng ngã xuống (`death_soul_burst`), mảnh vỡ sập trụ + hố cháy (`StructureView`) và chữ sát thương chí mạng parabol vàng viền mượt (`outline_modulate` đồng bộ `modulate`).
   - **Thanh Máu `HpBar3D` Tức Thời & Lõi Thù Địch Đỏ:** Dải máu trễ màu vàng nhạt (`#FEF9C3`) giữ dấu sát thương vừa nhận, chia vạch `250 / 1000 HP`, thanh kỹ năng đầy nhấp nháy, và tinh thể Core địch (`Core_1`) đồng bộ sắc đỏ (`#EF4444`) rõ ràng hai bên chiến tuyến.

2. **HUD Chiến Đấu & Điều Khiển Rút Bài (`BattleHUD` + `CardDrag` + `CardView`):**
   - **Thông Báo Hạ Gục / Đa Sát Liên Quân:** Dải băng trượt ngang 4 giây kèm huy hiệu khiên-kiếm vàng-đỏ (`TAM SÁT!`, `SIÊU VIỆT!`, v.v.) và âm thanh `kill_stinger` / `multikill_rise`.
   - **Cut-In Tuyệt Kỹ & Cảnh Báo Core Yếu:** Khung chân dung cut-in góc trái khi tướng tung chiêu lớn (`ult_cast`), viền đỏ nhấp nháy 4 cạnh khi Core dưới `30%` máu, ánh hổ phách vào giờ tăng tốc Overtime, nhãn ghép sao phát sáng trên lá bài cầm tay (`▲2★` / `★3★`), đường bay rút bài Bezier + hiệu ứng thu gọn thả quân `CardDrag`.

3. **Màn Hình Meta & Chuyển Cảnh Hoàng Gia (`CcVsIntro` + `Router` + `Result` + `Draft` + `Boot`):**
   - **VS Confrontation Splash (`CcVsIntro`):** Màn đối đầu chia chéo phe Đỏ/Lam hiển thị 3 tướng chủ lực mỗi đội (`<= 1.15s`, chạm để bỏ qua, route QA `vs-intro`).
   - **Cổng Sắt Portcullis (`Router`):** Lớp chuyển cảnh `CanvasLayer` cổng sắt-sồi `0.35s` kèm âm thanh `gate_close` giữa các màn (tự bỏ qua ở chế độ headless/QA).
   - **Bảng Kết Quả (`Result`):** Thanh tiến trình hạng/LP chạy mượt với `count_tick` / `rank_up`, thanh DPS so sánh bậc thang và đôi cột spotlight mềm chiếu hậu cảnh tướng MVP.

4. **3 Bộ Bài Lưu Sẵn, Đề Xuất Meta & Bộ 9 `SFX` Bổ Sung (`Session` + `DeckBuilder` + `Lobby` + `AudioBus` + `PortraitCache`):**
   - `Session.save_data` lưu `deckSlots` (3 bộ bài hợp lệ 14 lá) kèm 3 đội hình mẫu `get_meta_presets()` (`Bình Minh`, `Lôi Đình`, `Hư Không`) áp dụng nhanh một chạm trong `DeckBuilder`; Sảnh bổ sung xoay 3D tương tác, tự trình diễn tư thế sau `6s` và đồng hồ mở khóa rương theo thời gian thực.
   - `AudioBus` bổ sung 9 âm thanh tổng hợp 16-bit mới: `ult_cast`, `kill_stinger`, `multikill_rise`, `star_up_3`, `vs_slam`, `gate_close`, `count_tick`, `rank_up`, `deploy_drop`.
   - **Hiệu Chỉnh Visual QA v11 (Round 1 & Round 2):** Tách khoảng hở tab kéo sảnh & badge nút nhỏ, căn giữa dọc chữ hạng sảnh, đồng bộ độ mờ viền FCT `Label3D`, loại trừ xương overhead/vũ khí khi đóng khung chân dung 20 tướng + render theo lô `PortraitCache` cho bảng 5 cột Sandbox 3D không cắt đầu, tăng khoảng trống giữa khiên thắng và bảng rank ở `Result`, mở khóa cấp rèn `Cấp 2` đồng bộ hộp thoại `CardTooltip` và thay lõi rương mở bằng hào quang vàng đa tầng.

---

## 12. Chiến Dịch PvE *Elyndra*, Boss Đa Giai Đoạn & Giọng Thuyết Minh Tiếng Việt (`v12`)

1. **Bản Đồ Chiến Dịch 10 Ải & Hợp Đồng `Session` (`Campaign` + `Session` + `Lobby` + `Result` + `CcVsIntro`):**
   - `Session` quản lý `get_campaign_stages()` gồm 10 ải thuộc 2 chương (*Chương 1 · Rừng Thì Thầm* Ải 1–5; *Chương 2 · Pháo Đài Hư Không* Ải 6–10), độ khó tăng tiến (`story` → `normal` → `hard`), đội hình địch 14 lá hợp lệ, tiểu Boss (`2★`, 1 giai đoạn) ở các ải thường và đại Boss (`3★`, 3 giai đoạn ở `75% / 50% / 25%` máu) tại **Ải 5** và **Ải 10**.
   - Bản đồ `campaign.tscn` trình bày lối đi uốn lượn nối 10 huy chương (trạng thái Khóa kèm ổ khóa, Đang mở sáng viền, Đã qua kèm 1–3 sao vàng đặt trong pill tối tương phản cao tách khỏi đường nối); huy chương Ải 5 & 10 phóng đại hiển thị chân dung Boss từ `Portraits`, kèm bảng chi tiết ải (`XUẤT TRẬN`, giai đoạn Boss, phần thưởng lần đầu / tái đấu `30%`).
   - Nút `⚔ CHIẾN DỊCH (Ải N)` tại Sảnh Chính (`Lobby`) tự điều hướng bản đồ và đồng bộ trạng thái `end_campaign_run()` khi chuyển sang PvP / Đấu Nhanh / Cấm Chọn / Sandbox; `CcVsIntro` hiển thị `"ẢI N · {bossName}"` và đưa Boss lên đầu đội hình; `Result` thay thế thanh LP bằng bảng `ẢI N · CHINH PHỤC!` / `THẤT BẠI`, 3 sao phóng bật tuần tự, thẻ `LẦN ĐẦU!` và các nút `ẢI TIẾP ▶`, `BẢN ĐỒ`, `THỬ LẠI`.

2. **Cơ Chế Boss 3D & HUD Thanh Máu Boss (`BattleController` + `UnitView` + `HeroModel` + `BattleHUD`):**
   - `BattleController` nhân máu trụ địch theo `towerHpMult`, triệu hồi Boss với tỷ lệ phóng đại `1.45×`, vòng hào quang đỏ-vàng mặt đất và vương miện 3D xoay theo vị trí xương `head` thực tế (không bị nâng cao bởi `overhead`/`buffbone`), sau đó kiểm tra các ngưỡng máu Boss trên ranh giới tick để kích hoạt `enrage`, `summon` và `shockwave` (dùng `maxf(1.0, hp - dmg)`, bảo toàn 100% pipeline `core/`). Khi Boss gục ngã, phát `boss_defeated` và trừ `15%` máu tối đa Lõi Chính địch.
   - `BattleHUD` hiển thị thanh máu Boss `420px` căn giữa dưới đồng hồ với dải sát thương trễ, các khấc tam giác vàng dưới viền đánh dấu từng giai đoạn Boss, biểu ngữ `⚠ {label}` / `BOSS ĐÃ BỊ HẠ!` và tên đối thủ `"Ải N · bossName"`.

3. **Giọng Thuyết Minh Tiếng Việt & Tinh Chỉnh QA (`AudioBus` + `SettingsPopup` + `HeroModel` + `BattleHUD` + `CcBevelButton`):**
   - Bật `audio/general/text_to_speech=true` trong `project.godot`; `AudioBus.announce(key)` luôn phát stinger tổng hợp và gọi `DisplayServer.tts_speak(...)` với giọng `"vi"` (khi bật tùy chọn `voiceAnnouncer`, chạy giao diện thật, ngoài QA, không bị chặn cooldown `0.8s` trừ `victory`/`defeat`).
   - Tinh chỉnh các mục P2 từ v11: thay emoji thiếu ký tự trên nút `NHIỆM VỤ` bằng icon cuộn thư `dock_scroll`, giữ bệ đá `Core_1` trung tính chỉ tô đỏ phần tinh thể qua shader, và nới lề phải bên trong bảng Sandbox 3D để nút `[X]` & phép thứ 5 không chạm viền vàng.

---

## 13. Chế Độ Ác Mộng, Thử Thách Ngày & Bộ VFX Độc Quyền 10 Boss (`v13`)

1. **Chế Độ Ác Mộng & Thử Thách Ngày (`Session` + `Campaign` + `Result` + `Lobby` + `CcVsIntro`):**
   - **Ác Mộng (`nightmare`):** Mở khóa riêng từng ải sau khi hoàn thành chế độ Thường; nhân `bossHpMult ×1.6`, `bossAtkMult ×1.35`, `towerHpMult ×1.25`, đặt độ khó `hard` (`bossStar = 3`), thêm pha thứ 4 `"15% HP: Ác Mộng Bùng Phát"`, nhân thưởng Ngọc `×1.5` & XP `×1.2` và lưu tách biệt qua `nightmareStars` / `nightmareCleared` (hiển thị huy hiệu đầu lâu đỏ trên bản đồ, tab `☠ ÁC MỘNG`, sao đỏ-tím và ẩn nút `ẢI TIẾP` tại `Result`).
   - **Thử Thách Ngày (`daily`):** Tính tất định theo `current_day_key()` 1 ải đã mở kèm đúng 2 hiệu ứng phân biệt từ danh mục `DAILY_MODIFIERS` (`iron_towers`, `berserk_boss`, `swift_foes`, `mana_surge`, `fragile_core`, `twin_boss`), thưởng cố định `+300 Vàng · +40 Ngọc · +150 XP` một lần/ngày qua `dailyClaimedDay` (huy hiệu `"!"` trên nút `⚔ CHIẾN DỊCH` tại Sảnh và nút `⚡ THỬ THÁCH NGÀY` trên thanh đỉnh `Campaign`).
   - **Tương Thích Lưu Trữ:** `_migrate_save()` tự bổ sung an toàn `nightmareStars`, `nightmareCleared` và `dailyClaimedDay` từ bản lưu v12 trở về trước mà không chạm `godot/scripts/core/`.

2. **Bộ VFX Độc Quyền 10 Boss, Intro Splash & Tinh Chỉnh `skill_callout` (`VfxPool` + `BattleController` + `BattleHUD`):**
   - `VfxPool.boss_signature_vfx(boss_hero, pos, kind, lane_z)` tạo 10 hiệu ứng thủ tục riêng cho `lyra` (mưa tinh tiễn), `bjorn` (vòng gai băng), `faelynn` (cầu phấn hoa), `kael` (cột bão tuyết), `brann` (gai rễ cổ thụ), `nyx` (khói hư ảnh & phân thân), `orin` (3 tia thiên lôi), `seren` (trụ thánh quang & kiếm rune), `zhar` (xoáy hư không thu vào tâm) và `vesper` (vụ nổ tinh vân lục-tím), kích hoạt ở pha Boss và chiêu thức của Boss cùng `boss_intro_vfx` khi xuất hiện.
   - `BattleHUD` bổ sung thẻ `"BOSS XUẤT HIỆN!"` góc trên-trái, khung thanh máu Boss tím-đỏ cho `nightmare`, tối đa 2 pill hiệu ứng ngày dưới thanh Boss HP, tiêu đề `"☠ Ác Mộng / ⚡ Thử Thách · Ải N · boss"` và giãn khoảng cách cụm pip trụ `e_row2` ở `1536×720`.
   - `VfxPool.skill_callout` nâng `render_priority = 45`, bổ sung `PillBg` tối billboarded (`0.90` alpha, giữ mờ `1.0` trong `0.45s` đầu) và đặt mốc Boss ở `y = 4.35` để chữ kỹ năng đọc sắc nét trên thanh máu lính.

---

## 14. Nhịp Trận 3 Giai Đoạn *Castle Crush*, Tái Cân Bằng Phép & Bộ VFX Phép Độc Lập (`v14`)

1. **Thanh Nhịp Giai Đoạn & Hiệu Ứng `⚡ MANA X2` (`BattleHUD` + `PacingSystem` + `AudioBus` + `CardDrag`):**
   - Ngay bên dưới đồng hồ trận đấu đặt pill pha năng lượng thời gian thực từ `PacingSystem.current_phase(sim.gameplay, sim.time)`: **`KHAI CUỘC · 0.7/s`** (`0:00–1:00`, lam dịu `#38BDF8`) → **`GIAO TRANH · 1.05/s`** (`1:00–2:00`, hổ phách `#F59E0B`) → **`⚡ MANA X2 · 2.1/s`** (từ `2:00`, đỏ-vàng rực rỡ); nút tốc độ `1×` xếp gọn sang phải đồng hồ để không chồng lấn Boss Bar hay pill hiệu ứng.
   - 10 giây cuối trước phút thứ 2 hiện pill đếm ngược **`MANA X2 sau 0:XX`**; khi bước sang pha X2, HUD bật biểu ngữ **`⚡ MANA X2!`**, phát âm báo `AudioBus.announce("mana_double")` (*"Năng lượng gấp đôi!"*), đồng thời thanh Mana đáy màn hình phát hào quang vàng-tím (`_mana_x2_glow`) và nhãn `⚡ MANA X2 · TỐI ĐA: 10`.
   - Quét hồi thẻ tướng toàn cục tính động theo `phase.cardCooldown` (`2.6s → 2.0s → 1.4s`), còn thẻ phép vẫn giữ hồi chiêu riêng (`8–12s`); thả thẻ phép trên `CardDrag` phóng cầu ánh sáng parabol `0.16s` từ tay bài tới điểm mục tiêu trước khi hòa vào `spell_telegraph`.

2. **Bộ VFX Phép Điện Ảnh *Castle Crush* Độc Lập Với `hero_skill_vfx` (`VfxPool` + `UnitView` + `StructureView` + `BattleController`):**
   - **`spell_telegraph` / `spell_activate` / `spell_clear`:** vòng ngắm mục tiêu giãn nhịp kèm điểm báo rơi trên cao; **Lửa** phóng thiên thạch từ hậu phương xuống tạo vụ nổ + vòng cháy 3s + vết cháy xém; **Sét** tụ mây dông bán trong suốt ở `y = 4.4m` giáng 3 tia sét zic-zac kèm choáng; **Băng** tỏa vòng rune tuyết + gai băng + **khối băng lục giác trong suốt** bọc kín từng tướng bị đóng băng trong `UnitView.sync()`; **Gió** tạo lốc xoáy lùa theo hướng đẩy; **Hồi Sinh Lực** dựng cột ánh sáng xanh-vàng + hạt chữ thập `+`; **Khiên Aether** bật vòm lục giác vàng + bong bóng bảo hộ; **Suy Yếu** & **Gia Tốc** lần lượt dựng ấn chú xích tím và vòng tăng tốc lam.
   - Phép gây sát thương kích hoạt trauma/hit-stop theo tỷ lệ và hiện số sát thương trên trụ/lõi qua `StructureView`.

3. **Đồng Bộ Hiển Thị Chỉ Số Phép `Arena v2` (`DeckBuilder` + `CardTooltip` + `GameData`):**
   - `CardTooltip` và `DeckBuilder` đọc trực tiếp `GameData.arena_spell(id)` (đã gộp đè `gameplay.arena.spells`), hiển thị đúng thông số mới (`60 + 30% HP tối đa`, `330 sát thương · 35% trụ/lõi`, `70/s × 3s · 35% trụ/lõi`, v.v.) và thu gọn hàng danh sách bộ bài để dòng thứ 7 hiển thị trọn vẹn ở `1280×720`.

---

## 15. Dự Báo Tác Động Phép Khi Kéo Thả, Nhạc Nền Thích Ứng & Xếp Chồng Nhãn Kỹ Năng (`v15`)

1. **Dự Báo Sát Thương / Hồi Máu / Khiên Trực Quan Khi Ngắm Phép (`BattleController` + `ArenaBuilder` + `CardDrag` + `BattleHUD`):**
   - `BattleController.preview_card()` tính đọc-only sát thương dự kiến khớp `core/` (cộng dồn DoT `damage × duration`, sát thương `35%` lên Trụ và Lõi chính đối phương trong bán kính, hồi máu kẹp trần máu thiếu, khiên kẹp `min(cap, capPercentMaxHp × maxHp)`), đồng thời trả về từ điển `summary` (`targets`, `lethal`, `structure_dmg`, `heal_total`, `shield_total`).
   - `ArenaBuilder` dựng sẵn pool `Label3D` billboarded (`render_priority = 48`) + `PillBg` (`46`) trên từng mục tiêu: `-330` hoặc `-330 / ☠ HẠ GỤC` kèm vòng đỏ nhấp nháy ở tướng địch đủ kết liễu, `TRỤ -116` / `LÕI -116` cam-vàng trên công trình, `+HP` lục trên đồng minh và `KHIÊN +X` vàng.
   - `CardDrag` hiển thị chip tóm tắt phía trên thẻ ma (ví dụ `"3 mục tiêu · 1 hạ gục · Trụ -116"`, `"3 đồng minh · Hồi +1919"`, hoặc báo đỏ lý do lỗi khi không hợp lệ), và tự ẩn ngay khi rời sân hoặc kéo thẻ tướng.

2. **Nhạc Nền Chiến Đấu Thích Ứng Theo Pha & Quá Tải (`AudioBus` + `BattleHUD`):**
   - `AudioBus` bổ sung `_bgm_player_alt` trên bus `BGM` hiện có và `set_bgm_intensity(level)` để chuyển mượt (`~0.8s` crossfade giữ pha phát) giữa `battle` (bình thường), `battle_x2` (nhịp ~`1.25×` kèm arpeggio & trống dồn từ phút thứ 2) và `battle_overtime` (hòa âm trầm căng kèm nhịp tim đập ở giây `180`), chỉ kích hoạt trong trận đấu thật (bỏ qua headless / QA / replay).
   - Hàm tĩnh `AudioBus.build_bgm_preview(intensity)` cho phép kiểm thử headless sinh và đối chiếu 3 luồng PCM riêng biệt.

3. **Xếp Chồng Nhãn Kỹ Năng `VfxPool.skill_callout`:**
   - Theo dõi các callout hoạt động trong `650ms`; khi nhiều tướng cạnh nhau (`<= 1.6m`) tung chiêu cách nhau `< 0.6s`, các nhãn mới tự nâng thêm `+0.42m` mỗi tầng (tối đa 3 tầng) để tránh chồng chữ.




