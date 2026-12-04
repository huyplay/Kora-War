# Kora War — Godot 4.7.2 Native Mobile 3D

Bản dựng game mobile 3D gốc (macOS / iOS) của **Kora War** trên **Godot Engine 4.7.2** (`mobile` Forward Mobile renderer, Jolt Physics, chỉ màn hình ngang, tiếng Việt hoàn chỉnh).

## 1. Thiết lập & Đồng bộ Tài nguyên

```bash
# Tại thư mục gốc Kora-War/:
# 1. Xuất dữ liệu cấu hình & bộ fixture đối chiếu tất định từ TypeScript
npx tsx tools/export-godot-data.ts
npx tsx tools/export-godot-golden.ts

# 2. Đồng bộ 20 tướng 3D GLB + 3 công trình 3D vào godot/assets/riot/ (local, bị .gitignore loại trừ)
npx tsx tools/export-godot-assets.ts

# 3. Nhập cache tài nguyên Godot lần đầu
godot --headless --path godot --import
```

## 2. Chạy Trực tiếp & Bộ Kiểm thử Headless

```bash
# Chạy game trực tiếp trên macOS
godot --path godot

# Chạy toàn bộ 1,019 kiểm thử đơn vị + đối chiếu Parity 6 seed trận & Draft với TypeScript
godot --headless --path godot --script res://tests/run_all.gd

# Kiểm tra biên dịch toàn bộ 61 script GDScript, cây cảnh & bus âm thanh
godot --headless --path godot --script ../.agents/skills/godot-gdscript/assets/check_scripts_compile.gd
python3 ../.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py godot
godot --headless --path godot --script ../.agents/skills/godot-audio/assets/check_audio_buses.gd
```

## 3. Chụp Ảnh QA Tự động & Đo Hiệu năng

```bash
# Các kịch bản hỗ trợ: models, lobby, deck, draft-ban, draft-pick, mulligan, battle, battle-spell, battle-perf, result, settings
godot --path godot --resolution 1280x720 -- --qa=lobby --qa-out=/tmp/lobby.png --qa-frames=90
godot --path godot --resolution 1280x720 -- --qa=battle-perf --qa-out=/tmp/perf.png --qa-frames=220
```

## 4. Đóng gói Xuất bản (macOS `.app` & iOS Xcode)

```bash
mkdir -p godot/build/macos godot/build/ios

# Xuất bản ứng dụng gốc macOS Universal (.app đã ký ad-hoc)
godot --headless --path godot --export-release "macOS" build/macos/KoraWar.app

# Xuất bản dự án iOS cho Xcode 27.2+ (mở bằng Xcode để ký Team ID & chạy trên iPhone/iPad)
godot --headless --path godot --export-release "iOS" build/ios/KoraWar.xcodeproj
xcodebuild -list -project godot/build/ios/KoraWar.xcodeproj
```

## 5. Cấu trúc & Tài liệu Thiết kế

- `scripts/core/`: Lõi mô phỏng tất định 20 Hz thuần `RefCounted` (`Prng` xorshift32, `StableSort`, `BattleSim`, `DraftState`, `AiHeuristic`, `systems/*`) — **không phụ thuộc `Node`, GPU, đồng hồ hệ thống hay RNG toàn cục**, khớp từng tick với bản TypeScript và sẵn sàng chạy trên Godot Headless Server.
- `scripts/presentation/` & `scripts/battle/`: `HeroModel`, `PortraitCache`, `StructureView`, `UnitView`, `ArenaBuilder`, `CameraRig`, `VfxPool`, `BattleController`.
- `scripts/scenes/` & `scripts/ui/`: Luồng đầy đủ `Boot` → `Lobby 3D` → `Deck Builder` / `Draft vs AI` → `Mulligan` → `Battle 3D` → `Result` + `Settings Popup`.
- Hồ sơ kỹ thuật chi tiết tại `../docs/godot/`:
  - [VERTICAL-SLICE.md](../docs/godot/VERTICAL-SLICE.md)
  - [ARCHITECTURE.md](../docs/godot/ARCHITECTURE.md)
  - [ART-BIBLE.md](../docs/godot/ART-BIBLE.md)
  - [UX-SPEC.md](../docs/godot/UX-SPEC.md)
  - [PERF.md](../docs/godot/PERF.md)
