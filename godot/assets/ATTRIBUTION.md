# Ghi nhận Nguồn Tài nguyên & Giấy phép — Kora War (Godot 4.7)

> Mọi tệp dưới đây đều có giấy phép rõ ràng. Riêng các mô hình GLB Khada/Riot thuộc `godot/assets/riot/` được giữ cục bộ (`.gitignore` loại trừ khỏi Git) theo tuyên bố bản quyền thương mại của chủ dự án ngày `2026-12-04`.

## 1. Phông chữ (Fonts)
| Tên | Nguồn URL | Tác giả | Giấy phép | SHA-256 |
|---|---|---|---|---|
| `BeVietnamPro-Regular.ttf` | https://github.com/google/fonts/tree/main/ofl/bevietnampro | Lâm Bảo, Việt Anh Nguyễn | SIL OFL 1.1 (`fonts/OFL.txt`) | `cd1ef6e9d7db28ad5cdb88a65ccbe693870e60d340b791f349d248342b4fe4c3` |
| `BeVietnamPro-SemiBold.ttf` | https://github.com/google/fonts/tree/main/ofl/bevietnampro | Lâm Bảo, Việt Anh Nguyễn | SIL OFL 1.1 (`fonts/OFL.txt`) | `bd8e27eb02720b9d91e59e4f10a90878643219f25ce6a8d9a4f06a8a88d3bb71` |
| `BeVietnamPro-Bold.ttf` | https://github.com/google/fonts/tree/main/ofl/bevietnampro | Lâm Bảo, Việt Anh Nguyễn | SIL OFL 1.1 (`fonts/OFL.txt`) | `7f738fe5c43c8872807b20e2d30d42163618de8a4daf7f48a939adac32c16847` |
| `OFL.txt` | https://github.com/google/fonts/raw/main/ofl/bevietnampro/OFL.txt | SIL International | SIL OFL 1.1 | `6b7f8f73609a25ea78c891e34cf37b06f8a676b7ea986e941e43b009110f2a85` |

## 2. Bầu trời HDRI (Sky Environment)
| Tên | Nguồn URL | Tác giả | Giấy phép | SHA-256 |
|---|---|---|---|---|
| `hdri/sky_1k.hdr` (`kloofendal_48d_partly_cloudy_puresky_1k.hdr`) | https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky | Greg Zaal, Jarod Guest (Poly Haven) | CC0-1.0 | `fd94c84997b8a3c353b62c2125a9b44e19509956986a126e472684432a02d798` |

## 3. Âm thanh (SFX)
| Tên | Nguồn URL | Tác giả | Giấy phép | SHA-256 |
|---|---|---|---|---|
| `audio/sfx/magical_2.ogg` | https://opengameart.org/content/magic-spell-sfx | JaggedStone | CC0-1.0 | `84a70f63f3f21e5ba4a48285b760a663d422ad3feddba2f3cbadd94b76cdc52e` |
| `audio/sfx/magical_3.ogg` | https://opengameart.org/content/magic-spell-sfx | JaggedStone | CC0-1.0 | `9fac648a1de869cf9ca2f4b3f1cd47f1766a3ee9d2fdec45831234401d7b2392` |
| `audio/sfx/deploy.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `ea4f41c49c5740a851ef4b460eead6c5bd97c57f6c710fab9b4f6da026515f9a` |
| `audio/sfx/hit.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `937285121260e9c5406ea168208c71dbc3ec0e006d8fa5038c8920082d3d9a93` |
| `audio/sfx/merge.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `8b61ee5946eea55283541d139ef402d30600f87478f3f7cd49ddb22a49537afd` |
| `audio/sfx/tower_boom.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `f9fe47eb71de5bd4187d729a8611ead091696bd93a34255e8f5b50c995661e25` |
| `audio/sfx/ui_click.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `fb065e223d4079936ce228a9330f54bedf3390a7e019a3a536aaf1e3b66d2589` |
| `audio/sfx/ui_confirm.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `1e12326b4a36fd411d68f750dfdc56561574c45040cad9c6b479ae46e2bdf595` |
| `audio/sfx/ui_error.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `65f4dd8b88832340e7125f09b228f8fee547a8e4a3f7f82c1bc933250dbfb27c` |
| `audio/sfx/victory.wav` | Tổng hợp nội bộ bằng script Python (`wave`) | Kora War Project | CC0-1.0 | `8dfb47aeeb10ff0c4dc6c3a4609fb4840becc8eb10e6516ffa019cbbca3cb294` |

*(Ghi chú: Kenney.nl trả về HTTP 403 trong môi trường tự động nên các SFX UI/combat bổ sung được tạo sạch theo chuẩn CC0).*

## 4. Vật liệu PBR Sân đấu (Arena Textures)
Sao chép từ `public/design/arena/` thuộc kho dự án Kora War:
| Tên | Nguồn | Giấy phép | SHA-256 |
|---|---|---|---|
| `textures/arena/arena-stone-diffuse.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `93e3cb798a1da24ce203a222bd40e85441dee0b6663544fba0e6de9d9f6e4719` |
| `textures/arena/arena-stone-normal.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `1843eec73fed4a17b16a2531f3d764cb6f03a69f2c311acab6ad8fdf53aec1f9` |
| `textures/arena/arena-stone-roughness.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `fc809d3a8d9df0f54c5a670be98a4a78a97aa2ef6eb8a13c7d5899af7fc74404` |
| `textures/arena/arena-wall-diffuse.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `d82afb7df5629cb919ea289a83a6b38e2a641ecc97b4fa068b16927dc9d37d11` |
| `textures/arena/arena-banner-blue.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `67bd5b2f348391bcff4f2e638674aa0ce04561b144557907fa8fc49180d017ed` |
| `textures/arena/arena-banner-red.webp` | `public/design/arena/` (Kora War) | Tài sản dự án | `e6cc470e8fdf5990a54e9ae9eed74a95876c6fe122e3530a2ac0ded3701084ea` |

## 5. Biểu tượng Giao diện (UI Icons SVG)
Vẽ vector thuần 24×24 cho HUD/Menu Kora War (CC0):
- `ui/icons/crown.svg` (`67c579659ae2b4f444f764e569c57806e55ce1b990ffc550eee844afc9d80ac3`)
- `ui/icons/mana.svg` (`986314eed72967713f3ff4a0cba26040ed8dc17505c00cc4c392d7c4c92c5281`)
- `ui/icons/settings.svg` (`689515ea1a73f588226a42ceb3f7ff5bc20f83a09899002b21b5b6f20069a048`)
- `ui/icons/shield.svg` (`a2375535ce667068d3189feee3de438aca1b60982111e757080bf69de8bdc860`)
- `ui/icons/sound.svg` (`d23673748c6b960a3a61478a42c9fddeda43f3558f36400643e455e7e4a016b6`)
- `ui/icons/star.svg` (`985812922c6e7b4307d335b6c51c3b62b5c7cb9a9ee242831767fd559c1be656`)
- `ui/icons/swap.svg` (`04a371397a71313c5489325c15e3e90522ecc7187bbcdadec7fda88afe5f4efe`)
- `ui/icons/sword.svg` (`0a2ee150d002e157f456b477263d53862ba390e3f3d8d77cb76a49d3b3b086aa`)
- `ui/icons/spells/fire.svg` (`6afc55eac945dac102ebe197dcf53989975b4dccf08bb94faaf58aab8a26ab03`)
- `ui/icons/spells/haste.svg` (`2f1acd848516fffab32bd5eba400ce7a35ee50c3610b4b784614a63ed4fe0a5c`)
- `ui/icons/spells/heal.svg` (`f5b77ab09cf6a91dd0a20a83760385d87ba355196c32bd11684c94d12b6ff338`)
- `ui/icons/spells/ice.svg` (`fc4b9a22ab4e351a48137ecef76592e7c84137a50d3058760f30d066f9ee3f1d`)
- `ui/icons/spells/lightning.svg` (`08412629630be91fdbd544251fe0eff747f0259caaac27d1e47dee42cee5d29d`)
- `ui/icons/spells/shield.svg` (`ad54dfb6646ebe60cd1d8c254070477229c2b82b913a2a992df840c478818fe3`)
- `ui/icons/spells/weaken.svg` (`49eb26490286599553d3cae4fb9363e3101dac813f330c92e4ba055396264988`)
- `ui/icons/spells/wind.svg` (`b54c8603c79022417d9f4c538662749274eca3caf6c4ffc41eda7e21e7ae4953`)
- `ui/icons/app_icon_opaque.svg` (`4855c6daa2dbe89169bed536f096b58524d8d10e19755380266ed5dd1d9cae7f`) — Biểu tượng ứng dụng 1024×1024 không kênh alpha cho App Store iOS / macOS (CC0).

## 6. Biểu cảm Tương tác Nhanh (Quick-Chat Reaction Emotes)
Sao chép từ `assets/design/reactions/webp/` thuộc kho dự án Kora War phục vụ ngăn kéo biểu cảm trong trận theo chuẩn `UI-baseline`:
| Tên | Nguồn | Giấy phép | SHA-256 |
|---|---|---|---|
| `ui/reactions/cheer.webp` | `assets/design/reactions/webp/cheer.webp` (Kora War) | Tài sản dự án | `e37be91e1b0f73852fb9477f96a94a0ad2b5eb06703b97ff407b37f4ee0d2217` |
| `ui/reactions/cry.webp` | `assets/design/reactions/webp/cry.webp` (Kora War) | Tài sản dự án | `519389dee6bea04f9e023e00a62f6417a0fa5dc60899aa3c5379024123595fa9` |
| `ui/reactions/fire.webp` | `assets/design/reactions/webp/fire.webp` (Kora War) | Tài sản dự án | `56c0d88f718c8a16a11b33e9e88eac7aaf03a9ae56c4c326c961fb44431391eb` |
| `ui/reactions/happy.webp` | `assets/design/reactions/webp/happy.webp` (Kora War) | Tài sản dự án | `0706379a6d0249931544441e1243dd961842e02eb07585c3a1f68d551f414e65` |
| `ui/reactions/heart.webp` | `assets/design/reactions/webp/heart.webp` (Kora War) | Tài sản dự án | `57476873396e123831a9c8f17a04914cda327b740f52f2ba93cdad47bd79f93b` |
| `ui/reactions/laugh.webp` | `assets/design/reactions/webp/laugh.webp` (Kora War) | Tài sản dự án | `a89786134090daf4c5dee43c028b5f61c5da0064d3e6f1abfc5ad73b59a897e1` |
| `ui/reactions/respect.webp` | `assets/design/reactions/webp/respect.webp` (Kora War) | Tài sản dự án | `5c3a18684f8e42cb009a5e66c08705a99d1261fac5925da1387e1017091b0b` |
| `ui/reactions/wow.webp` | `assets/design/reactions/webp/wow.webp` (Kora War) | Tài sản dự án | `e9731ae083d18d88d194b42900b2907e1115732405ffbabb66bb557e52e00dbc` |

## 7. Shader Giao diện & Hiệu ứng Kỹ năng 3D (`godot/assets/shaders/`)
Viết nội bộ cho Godot 4.7 (`Forward Mobile`, CC0-1.0, Kora War Project):
- `shaders/ui/card_portrait.gdshader` — Khử bão hoà xám khi thiếu mana & vệt kính chéo trên thẻ bài.
- `shaders/ui/shine_sweep.gdshader` — Ánh kim quét chéo trên viền thẻ Huyền Thoại (5 mana).
- `shaders/vfx/sword_slash.gdshader` — Vệt chém lưỡi liềm toả sáng cộng tính (`blend_add`) cho đòn đánh cận chiến & tuyệt kỹ kiếm khí.
- `shaders/vfx/shockwave_rune.gdshader` — Vòng cổ ngữ 8 cánh & sóng xung kích mặt đất cho kỹ năng diện rộng / phép thuật.
- `shaders/vfx/energy_beam.gdshader` — Cột tia năng lượng / cầu vồng quang năng / hư không xuyên tuyến.
- `shaders/vfx/energy_dome.gdshader` — Khiên cầu lục giác Fresnel bao quanh tướng đang mang lá chắn (`unit.shield > 0`).
- `shaders/vfx/elemental_pillar.gdshader` — Cột lốc xoáy nguyên tố (Lửa, Băng, Gió, Sét, Sao Rơi, Thuỷ Triều) xoay ốc 3D.
- `shaders/env/arcane_portal.gdshader` (`godot/assets/shaders/env/arcane_portal.gdshader`) — Màng xoáy cổng cổ ngữ phát sáng trên vòm xuất quân Thành Lũy 3D (CC0-1.0, Kora War Project).
- `shaders/vfx/ground_scorch.gdshader` (`godot/assets/shaders/vfx/ground_scorch.gdshader`) — Vết cháy sém mặt đất, nứt than hồng & tàn tro phai dần sau đòn nổ phép thuật / kỹ năng (CC0-1.0, Kora War Project).
- `shaders/ui/mana_bar_fill.gdshader` (`godot/assets/shaders/ui/mana_bar_fill.gdshader`) — Dòng chảy chất lỏng Aether, sóng gợn & ánh kim tràn thanh Mana trên HUD chiến đấu (CC0-1.0, Kora War Project).
- `shaders/ui/card_flip.gdshader` (`godot/assets/shaders/ui/card_flip.gdshader`) — Shader lật thẻ phối cảnh 3D thủ tục nội bộ (perspective warp), ánh kim Foil và đổ bóng mặt nghiêng theo góc xoay (CC0-1.0, Kora War Project).
- `shaders/ui/arcane_war_table.gdshader` (`godot/assets/shaders/ui/arcane_war_table.gdshader`) — Shader thủ tục thứ 25 (25th shader, procedural Kora War original): bàn chiến thuật cổ ngữ Aether với vòng la bàn, vân năng lượng chuyển động và viền phát sáng cho màn hình Draft / Mulligan (CC0-1.0 / MIT, Kora War Project).
- `shaders/env/abyss_mist.gdshader` (`godot/assets/shaders/env/abyss_mist.gdshader`) — Shader thủ tục thứ 26 (26th shader, procedural Kora War original): làn sương mù Aether trôi cuộn dưới đáy vực sân đấu 3D, phản ứng theo pha năng lượng và cấu hình `abyssMistIntensity` (CC0-1.0 / MIT, Kora War Project).
- `shaders/vfx/unit_dissolve.gdshader` (`godot/assets/shaders/vfx/unit_dissolve.gdshader`) — Shader thủ tục thứ 27 (27th shader, procedural Kora War original): hiệu ứng tan biến hoá bụi ánh sáng với viền cháy cạnh khi tướng tử trận, điều khiển qua `unitDissolveDuration` và `unitDissolveEdgeGlow` (CC0-1.0 / MIT, Kora War Project).
