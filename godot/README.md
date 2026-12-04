# Kora War — Godot 4.7.2 Project

Bản dựng 3D di động (macOS / iOS) của **Kora War** bằng Godot 4.7.2 (`mobile` renderer).

## Lệnh nhanh
```bash
# 1. Xuất dữ liệu & kịch bản golden test từ TypeScript
npx tsx tools/export-godot-data.ts
npx tsx tools/export-godot-golden.ts

# 2. Đồng bộ tài sản 3D Riot/Khada + SFX/Font/Textures (local, không commit .glb)
npx tsx tools/export-godot-assets.ts

# 3. Nạp cache Godot & chạy kiểm thử headless
godot --headless --path godot --import
godot --headless --path godot --script res://tests/run_all.gd
python3 ../.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py godot

# 4. Mở game trực tiếp
godot --path godot
```

## Quy tắc kiến trúc
- `scripts/core/` chỉ chứa lớp `RefCounted` thuần túy (20 Hz cố định, `Prng` xorshift32, `StableSort`) — không phụ thuộc `Node`, GPU hay đồng hồ hệ thống, sẵn sàng dùng cho Godot Headless Server.
- Tài liệu thiết kế đầy đủ nằm tại `docs/godot/`.

