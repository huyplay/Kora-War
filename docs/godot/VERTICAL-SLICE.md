# Vertical Slice — Kora War (Godot 4.7 Mobile 3D)

> **Ngôn ngữ:** Tiếng Việt · **Trạng thái:** Phê duyệt tiền sản xuất · **Nhánh:** `godot-remake`

## 1. Câu hỏi kiểm chứng (Falsifiable Validation Question)
*"Người chơi mở app Kora War trên macOS/iOS lần đầu tiên, không cần hướng dẫn từ lập trình viên, có thể hoàn tất một vòng lặp đầy đủ — **Sảnh 3D → Xếp bộ bài → Chọn/Cấm AI → Đổi bài đầu trận → Chiến đấu 3D thời gian thực (kéo thả thẻ, ghép sao 1★→2★→3★, kích hoạt tộc/hệ 2/4/6) → Màn hình kết quả** — trong **3–5 phút** với cảm giác game mobile thật 60 FPS không?"*

## 2. Khung sản phẩm & Giả định cốt lõi
- **Thể loại kết hợp:** Thẻ bài thời gian thực theo lane (nhịp Castle Crush / Clash Royale) + Auto-Battler nâng sao & Tộc/Hệ (Teamfight Tactics Mobile) + Tướng/Kỹ năng MOBA (Liên Quân Mobile).
- **Hướng màn hình:** Ngang (Landscape-only), chuẩn tham chiếu `1280×720`, giãn nở an toàn (`canvas_items` + `expand`) cho tai thỏ iPhone (`844×390`), Android rộng (`1536×720`) và iPad (`1024×768`).
- **Quy mô trận đấu (`arena-v2`):**
  - 3 lane (`z ∈ {-4.8, 0, +4.8}`), sân đấu đối xứng 2 bên + Sông Trung Lập ở giữa, mỗi bên có Trụ Phụ & Nhà Chính (Core).
  - Bộ bài 8 thẻ duy nhất + 3 lá phép chiến thuật; tích tụ Năng lượng (`1.0/s`, tăng x2 ở Phút Tăng Tốc `90s`).
  - Lên sao tự động & ghép 1★ → 2★ → 3★, cộng hưởng 12 Tộc/Hệ theo mốc 2/4/6.

## 3. Phạm vi BẮT BUỘC trong Vertical Slice
1. **Boot & Nhập dữ liệu (`boot.tscn`):** Kiểm tra `content.json` & `model_bindings.json`, làm ấm bộ đệm chân dung 3D và chuyển mượt sang Sảnh.
2. **Sảnh chính 3D (`lobby.tscn`):** 3 tướng đại diện (bộ bài đang chọn) đứng trên bệ đá 3D xoay nhẹ; nút lớn `VÀO TRẬN NGAY`, `CHỌN BÀI / BỘ BÀI`, `ĐẤU DRAFT`, `CÀI ĐẶT`.
3. **Xây dựng bộ bài (`deck_builder.tscn`):** Đọc bộ 20 tướng + phép từ `content.json`, lọc theo Tộc/Hệ/Chi phí, kiểm tra hợp lệ 8 tướng + 3 phép, lưu `user://save.json`.
4. **Cấm & Chọn vs AI (`draft.tscn`):** Giao diện 3D + thẻ bài cấm 2 tướng, chọn luân phiên 8 tướng đấu với `Draft.aiDraftChoice`.
5. **Đổi bài đầu trận (`mulligan.tscn`):** Mở tay 4 lá đầu trận, đổi tối đa 2 lá trước khi đếm ngược vào sân.
6. **Trận đấu 3D (`battle.tscn`):**
   - Sân đấu PBR đá cổ + sông phát sáng + trụ & nhà chính 3D thực thụ.
   - 20 mô hình GLB Riot/Khada (`assets/riot/`) tự chuẩn hoá chiều cao AABB + fallback thủ tục khi thiếu file.
   - Kéo thẻ trực tiếp từ tay bài trên HUD xuống mặt sân có tia chiếu 3D (hologram xanh hợp lệ / đỏ cấm thả + vòng bán kính phép).
   - Hệ thống VFX gộp pool (`HitFlash`, số sát thương bay, đường đạn, sóng xung kích, hợp thể nâng sao vàng rực, camera shake trauma, hit-stop).
   - Âm thanh `AudioBus` với bus `Master`, `SFX`, `BGM`, `Voice`.
7. **Kết quả (`result.tscn`) & Cài đặt (`settings_popup.tscn`):** Thắng/Thua với thống kê MVP sát thương, cấp sao, cộng hưởng tối đa; cài đặt âm lượng, chất lượng đồ hoạ (Cao/Thấp), rung màn hình.

## 4. Ngoài phạm vi (Hoãn sang Giai đoạn Sản xuất)
- Đấu PvP mạng trực tuyến, đăng nhập tài khoản, bảng xếp hạng, máy chủ Godot Headless (được thiết kế sẵn bằng lõi mô phỏng thuần 20 Hz để gắn vào sau mà không viết lại luật chơi).
- Biên dịch Android SDK (giữ preset chuẩn, tập trung kiểm thử macOS & Xcode iOS trước để tiết kiệm dung lượng ổ đĩa).
- Tạo asset ngoại tuyến mới — sử dụng 100% 20 model Khada/Riot hợp pháp bản quyền đã có trong `.data/uploads/` + texture PBR Gemini & SFX CC0 Kenney.

## 5. Tiêu chí nghiệm thu (Exit Gates)
- `godot --headless --path godot --script res://tests/run_all.gd` đạt 100% PASS, bao gồm **Parity Test** khớp từng tick, RNG, máu trụ và danh sách sự kiện với Node/TS `arenaBattle` & `cycleBattle`.
- Toàn bộ 9 kịch bản QA chụp ảnh màn hình tự động (`models`, `battle`, `battle-spell`, `lobby`, `deck`, `draft-ban`, `draft-pick`, `mulligan`, `result`, `settings`) hiển thị sắc nét trên cả 4 độ phân giải `1280×720`, `844×390`, `1536×720`, `1024×768` không chồng lấp UI hay khung đen.
- Chạy ≥ 60 FPS trên macOS với ~30 đơn vị đang giao tranh đồng thời.

