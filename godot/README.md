# Kora War — Godot 4.7.2 Native Mobile 3D

Bản dựng game mobile 3D gốc (macOS / iOS) của **Kora War** trên **Godot Engine 4.7.2** (`mobile` Forward Mobile renderer, Jolt Physics, 27 procedural shaders, Studio DSP & nhạc nền thích ứng 4 mức, màn hình ngang ưu tiên thao tác vuốt chạm `>= 44px`, tiếng Việt hoàn chỉnh).

> **Lưu ý nguồn tài nguyên:** Ngoại hình 3D tướng tham khảo từ hệ sinh thái **Đấu Trường Chân Lý (TFT / Riot Games)** cho mục đích nghiên cứu kỹ thuật và demo phi thương mại; các tệp nhị phân `.glb` không được commit lên Git (`godot/.gitignore`) và bản kê nguồn tài nguyên nằm tại [`assets/ATTRIBUTION.md`](assets/ATTRIBUTION.md).

## 1. Thiết lập & Đồng bộ Tài nguyên

```bash
# Tại thư mục gốc Kora-War/:
# 1. Xuất dữ liệu cấu hình (presentation v9, meta v5) & fixture đối chiếu tất định từ TypeScript
npx tsx tools/export-godot-data.ts
npx tsx tools/export-godot-golden.ts

# 2. Đồng bộ cục bộ 20 tướng 3D GLB + công trình 3D vào godot/assets/riot/ (bị .gitignore loại trừ)
npx tsx tools/export-godot-assets.ts

# 3. Nhập cache tài nguyên Godot lần đầu
godot --headless --path godot --import
```

## 2. Chạy Trực tiếp & Bộ Kiểm thử Headless

```bash
# Chạy game trực tiếp trên macOS
godot --path godot

# Biên dịch kiểm tra toàn bộ 27 shader thủ tục Forward Mobile
godot --headless --path godot --script res://tests/compile_shaders.gd

# Chạy toàn bộ 2.063 kiểm thử đơn vị + Custom UI QC đa tỷ lệ + DSP + Parity 6 seed & Live PvP
godot --headless --path godot --script res://tests/run_all.gd

# Chạy benchmark khung hình tải 34 tướng (240 khung hình headless)
godot --headless --path godot --script res://tests/bench_frame_stats.gd -- --frames=240 --units=34
```

## 3. Chụp Ảnh QA Tự động & Quay Demo trên Metal GPU

```bash
# Kịch bản tiêu biểu: lobby, chest-flip-mid, store-flip-mid, quests, settings, deck-clean,
# draft-pick, draft-flip-mid, mulligan-flip, campaign-stage, campaign-ch2,
# battle-spells, battle-x2, battle-cancel, battle-perf, result-campaign, result-defeat
godot --path godot --resolution 1280x720 -- --qa=battle-spells --qa-out=/tmp/battle.png --qa-frames=34
godot --path godot --resolution 1560x720 -- --qa=draft-pick --qa-out=/tmp/draft-wide.png --qa-frames=28
```

## 4. Đóng gói Xuất bản (`macOS` `.app` & `iOS` `.pck` / Xcode)

```bash
mkdir -p godot/build/macos godot/build/ios

# Xuất bản ứng dụng gốc macOS (.app) & smoke test 60 khung hình
godot --headless --path godot --export-release "macOS" build/macos/KoraWar.app
godot/build/macos/KoraWar.app/Contents/MacOS/"Kora War" --headless -- --qa=lobby --qa-frames=60

# Xuất gói tài nguyên iOS (.pck) hoặc dự án Xcode
godot --headless --path godot --export-pack "iOS" build/ios/KoraWar.pck
```

## 5. Cấu trúc & Tài liệu Thiết kế

- `scripts/core/`: Lõi mô phỏng tất định 20 Hz thuần `RefCounted` (`Prng` xorshift32, `StableSort`, `BattleSim`, `DraftState`, `AiHeuristic`, `systems/*`) — **không phụ thuộc `Node`, GPU, đồng hồ hệ thống hay RNG toàn cục**, khớp từng tick với bản TypeScript.
- `scripts/presentation/` & `scripts/battle/`: `HeroModel`, `PortraitCache`, `StructureView`, `UnitView`, `ArenaBuilder`, `CameraRig`, `VfxPool`, `BattleController`.
- `scripts/scenes/` & `scripts/ui/`: Luồng đầy đủ `Boot` → `Lobby 3D` (7 hộp thoại + 2 ngăn kéo bên) → `Deck Builder` / `Draft` / `Campaign` (2 chương vuốt ngang) → `Mulligan` → `Battle 3D` → `Result` (bục bát giác 3 tầng + Vương Miện 3D) + `Settings 2 Cột`.
- `assets/shaders/`: 27 shader thủ tục Forward Mobile (`env/`, `ui/`, `vfx/`), gồm `card_flip.gdshader`, `arcane_war_table.gdshader`, `abyss_mist.gdshader` và `unit_dissolve.gdshader`.
- Hồ sơ kỹ thuật chi tiết tại `../docs/godot/`:
  - [VERTICAL-SLICE.md](../docs/godot/VERTICAL-SLICE.md)
  - [ARCHITECTURE.md](../docs/godot/ARCHITECTURE.md)
  - [ART-BIBLE.md](../docs/godot/ART-BIBLE.md)
  - [UX-SPEC.md](../docs/godot/UX-SPEC.md)
  - [PERF.md](../docs/godot/PERF.md)

---

**Copyright © 2026 huyplay.** All rights reserved.
