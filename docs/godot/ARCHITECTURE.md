# Architecture ADR — Kora War (Godot 4.7.2)

> **Ngôn ngữ:** Tiếng Việt · **Engine:** Godot 4.7.2 (`mobile` renderer, Jolt Physics 3D mặc định)

## 1. Bản đồ các lớp (System Layers)

```text
+-------------------------------------------------------------------+
|  PRESENTATION & UI LAYER (godot/scenes/ + godot/scripts/ui,vfx/)  |
|  - Scenes: boot, lobby, deck_builder, draft, mulligan, battle,     |
|            result, settings_popup                                  |
|  - 3D View: HeroModel, ArenaBuilder, CameraRig, UnitView, VfxPool  |
|  - Autoloads: Router, AudioBus, QA                                 |
+------------------------------▲------------------------------------+
                               │ Gọi lệnh (deploy/spell) & Lắng nghe Events
+------------------------------▼------------------------------------+
|  DATA & SESSION LAYER (godot/scripts/autoload/)                    |
|  - GameData: Nạp res://data/content.json + model_bindings.json     |
|  - Session: Lưu/đọc user://save.json, bộ bài, kết quả Draft,       |
|             tùy chọn đồ họa/âm thanh (có migration theo version)   |
+------------------------------▲------------------------------------+
                               │ Chỉ gọi hàm thuần, bước mô phỏng 20 Hz
+------------------------------▼------------------------------------+
|  PURE SIMULATION CORE (godot/scripts/core/)                        |
|  - 100% RefCounted / Resource — KHÔNG Node, KHÔNG SceneTree,       |
|    KHÔNG Time hệ thống, KHÔNG randi() toàn cục.                    |
|  - Fixed step = 0.05s (20 Hz), PRNG xorshift32 (mask 32-bit),      |
|    Merge Sort ổn định (stable_sort.gd).                            |
|  - Sẵn sàng tái sử dụng cho Godot Headless Server trong tương lai. |
+-------------------------------------------------------------------+
```

## 2. Các Quyết định Kiến trúc (ADRs)

### ADR-001: Tách rời Lõi mô phỏng thuần (`scripts/core/`) chuẩn bị cho Headless Server
- **Bối cảnh:** Người dùng định hướng thay thế dần stack Node/TypeScript bằng toàn bộ hệ sinh thái Godot (bao gồm cả Godot Headless Server cho PvP/Ranked ở giai đoạn sau).
- **Quyết định:** Toàn bộ logic trận đấu (`battle.gd`, `systems/*.gd`, `pipeline.gd`, `draw_deck.gd`, `draft.gd`, `lane_space.gd`, `ai_heuristic.gd`) kế thừa `RefCounted`, hoàn toàn không phụ thuộc `Node`, GPU, vật lý SceneTree hay đồng hồ máy. Mọi ngẫu nhiên đi qua `Prng.gd` (`xorshift32`) và mọi sắp xếp đi qua `StableSort.gd` (merge sort ổn định khớp V8 Timsort).
- **Kiểm chứng:** Bộ test `test_parity.gd` chạy đối chiếu trực tiếp với `golden.json` xuất từ TypeScript (`arenaBattle` & `cycleBattle`) qua 4 seed `arena-v2` và 2 seed `cycle-v1`, bắt buộc trùng khớp 100% HP Trụ/Core, số lần gộp sao và log `GameEvent`.

### ADR-002: Xuất dữ liệu từ nguồn TypeScript làm Single Source of Truth tạm thời
- **Bối cảnh:** File TypeScript gốc (`src/data/`, `src/core/`) và hệ thống `npm run check` (184 tests) vẫn phải giữ xanh làm bản dự phòng trong lúc hoàn thiện Godot.
- **Quyết định:** Viết tool `tools/export-godot-data.ts` để xuất toàn bộ 20 tướng, kỹ năng, Tộc/Hệ, luật `RULES`, đội hình mặc định ra `godot/data/content.json`; và `tools/export-godot-golden.ts` để sinh `godot/tests/fixtures/golden.json`. Không sửa logic trong `src/core/` hay `tests/fixtures/three-baseline.json`.

### ADR-003: Renderer `mobile` & Tối ưu hoá 4.7 trên macOS/iOS
- **Quyết định:** Chọn `rendering/renderer/rendering_method="mobile"` với MSAA 2x, `canvas_items` + `expand` ở độ phân giải gốc `1280×720`, hướng `landscape`.
- **Ràng buộc 4.7:** Không phụ thuộc SDFGI/SSIL/SSR/SSAO/VolumetricFog (không có trên `mobile`). Tận dụng `TONE_MAPPER_AGX`, thiết lập `glow` tính trước tonemap, xử lý dual-focus & `InputEventMouse` / `InputEventKey` thay vì `device == 0`, và đặt rõ `area_mask` cho Audio 3D nếu dùng.

### ADR-004: Đường ống Tài nguyên & Bản quyền Riot/Khada
- **Bối cảnh:** File nhị phân `.glb` Riot/Khada thuộc kho tài sản riêng tại `.data/uploads/*.glb`, dung lượng lớn và không được commit lên Git.
- **Quyết định:** Script `tools/export-godot-assets.ts` đọc `.data/kora.sqlite` (`published.models` & `map`) để sao chép và chuẩn hoá tên sang `godot/assets/riot/{heroes,structures}/` và sinh `godot/data/model_bindings.json`. Thư mục `godot/assets/riot/` và `godot/.godot/` được loại trừ trong `.gitignore`; `HeroModel` tự Fallback sang mesh hình học khi môi trường CI không có file `.glb`.

### ADR-005: Cơ chế Chụp ảnh QA tự động không cần Editor/Chrome
- **Quyết định:** Autoload `QA` đọc cờ `-- --qa=<kịch_bản> --qa-out=<đường_dẫn.png> --qa-frames=<N>`, dựng trạng thái màn hình tương ứng, chờ `N` khung hình (chạy chế độ cửa sổ Metal/OpenGL3), chụp `get_viewport().get_texture().get_image().save_png()` và thoát sạch. Điều này cho phép kiểm tra thị giác tự động trên cả 4 tỷ lệ màn hình mobile/tablet mà không cần thao tác thủ công.

