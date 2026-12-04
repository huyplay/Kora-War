# Báo cáo Hiệu năng & Ngân sách Phần cứng — Kora War (Godot 4.7.2 Mobile 3D)

> **Phiên bản Engine:** `Godot Engine v4.7.2.stable.official.ed1daf0bf`
> **Renderer:** `mobile` (`Forward Mobile` trên Metal 4.0 / Apple Silicon & iOS Metal)
> **Mục tiêu khung hình:** ≥ 60 FPS (`≤ 16.67 ms/frame` trung bình) khi giao tranh đông (~30–35 đơn vị 3D có xương hoạt ảnh đồng thời).

---

## 1. Số liệu Đo kiểm Thực tế (Stress Benchmark `--qa=battle-perf`)

Kịch bản đo tự động chạy bằng lệnh:

```bash
godot --path godot --resolution 1280x720 -- --qa=battle-perf --qa-frames=220
```

- **Thiết bị đo:** Apple M4 (`Metal 4.0 - Forward Mobile`, macOS)
- **Độ phân giải:** `1280×720` (`MSAA 3D = 2x`, `AgX` tonemapping, `Shadow = High`)
- **Tải thực tế trên sân:** **35 đơn vị tướng 3D** (bao gồm tướng 1★, 2★, 3★ khổng lồ như `Zhar` 3★, vòng sáng đội, thanh máu `HpBar3D` billboard, 6 trụ + 2 nhà chính 3D, vùng phép mặt đất và cộng hưởng hoạt động).

| Chỉ số | Kết quả Đo (`UI-baseline` + 3D Skill VFX) | Ngưỡng Mục tiêu | Đánh giá |
|---|---:|---:|---|
| Số đơn vị hoạt ảnh đồng thời (`units`) | **35** | ≥ 30 | Đạt (vượt tải chuẩn) |
| FPS trung bình (`fps_avg`, 180 mẫu) | **87.2 FPS** | ≥ 60 FPS | Đạt (+45% biên an toàn kèm khiên Fresnel & shader VFX 3D) |
| Khung hình phân vị 95 (`frame_ms_p95`) | **22.65 ms** | ≤ 25.0 ms | Đạt (ổn định khi 35 tướng + dome/slash/rune 3D hoạt động đồng thời) |
| Lệnh vẽ mỗi khung (`draw_calls`) | **1,228** | ≤ 1,500 | Đạt |
| Số đa giác (`primitives`) | **3,966,300** | ≤ 4,500,000 | Đạt |
| Biên dịch 7 shader UI + 3D VFX (`compile_shaders.gd`) | **7/7 SHADERS_CLEAN** | 0 lỗi | Đạt |
| Thời gian chạy 1,019 kiểm thử Headless + 6 seed Parity | **< 2.5 giây** | ≤ 10 giây | Đạt |

---

## 2. Kiến trúc Tối ưu Hoá đã Triển khai

1. **Tách biệt Mô phỏng Tất định 20 Hz (`BattleSim`) và Kết xuất Nội suy (`BattleController`):**
   - Toàn bộ logic di chuyển, tìm mục tiêu, kỹ năng, ghép sao `1★→2★→3★` và cộng hưởng `2/4/6` chỉ chạy cố định **20 lần/giây** (`step_dt = 0.05s`) trên các đối tượng `RefCounted` thuần tuý, không tạo/huỷ `Node` hay dùng vật lý nặng.
   - Khung hình hiển thị (`60–120 Hz`) chỉ đọc vị trí trước/sau để nội suy mượt (`lerp`) và cập nhật hoạt ảnh xương.

2. **Nạp trước Đa luồng (`Boot` Threaded Preloader) & Tái sử dụng `PackedScene`:**
   - `boot.gd` gọi `ResourceLoader.load_threaded_request()` cho toàn bộ 20 mô hình tướng GLB và 3 công trình trụ/nhà chính vào `GameData.preloaded`.
   - `HeroModel` lấy trực tiếp `PackedScene` từ `GameData.preloaded`, triệt tiêu hiện tượng khựng khung hình lần đầu (*first-spawn hitch*) khi thả tướng trong trận.

3. **Hồ tái sử dụng Hiệu ứng (`VfxPool`) không cấp phát rác (Zero-GC Spikes):**
   - Số sát thương/hồi máu bay (`Label3D`), tia đạn phép/cung, vòng nổ kỹ năng/nâng sao, vòng cảnh báo phép trên mặt đất được cấp phát sẵn trong hồ vòng tròn (*ring-buffer pool*), tắt/bật `visible` thay vì `instantiate()`/`queue_free()` liên tục giữa giao tranh.

4. **Bộ đệm Chân dung 3D Bất đồng bộ (`PortraitCache`):**
   - Chân dung 20 tướng (`256×320`, `SubViewport` riêng với căn khung theo xương `Skeleton3D` sau tư thế `Idle`) chỉ kết xuất đúng **1 lần duy nhất** mỗi phiên chạy và lưu vào `_cache` dạng `ImageTexture`, giải phóng ngay `SubViewport` sau khi chụp.

5. **Chế độ Đồ hoạ Cao / Thấp (`SettingsPopup` → `Session`):**
   - Chuyển `Chất lượng đồ hoạ: THẤP` tự động tắt bóng đổ thời gian thực (`DirectionalLight3D.shadow_enabled = false`) và giảm hạt trang trí để tiết kiệm băng thông GPU trên thiết bị di động đời cũ, kết hợp tuỳ chọn `Giảm nháy sáng (bảo vệ mắt)` (`reduceFlash`).

---

## 3. Lộ trình Tối ưu Tiếp theo cho Giai đoạn Sản xuất (Production Mobile)

- **LOD & Giảm Tam giác GLB cho iPhone đời cũ:** Một số mô hình Khada/Riot gốc có mật độ lưới cao (~40k–70k tris/tướng, đẩy tổng `primitives` lên `~2.38M` khi có 35 đơn vị). Bước sản xuất tiếp theo có thể chạy `gltfpack -si 0.35` trong `tools/export-godot-assets.ts` để giảm 65% số tam giác mà vẫn giữ nguyên khung xương hoạt ảnh ở góc nhìn từ trên cao.
- **Gộp Vật liệu `HpBar3D` bằng Per-Instance Uniforms:** Hiện tại mỗi đơn vị có thanh máu & vòng chân riêng (~2–3 draw calls/đơn vị). Chuyển sang `ShaderMaterial` dùng `instance uniform` trong Godot 4.7 `mobile` renderer sẽ giảm ~150–200 draw calls khi sân đông 35 đơn vị.

