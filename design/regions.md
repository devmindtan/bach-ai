# Vùng đất: bản đồ và nhạc riêng

Người dùng 2026-11-18: "thiết kế bản đồ và âm nhạc các chế độ chơi còn tương đồng, chưa có sự khác biệt".
Trước đây ba vùng chỉ khác bảng màu cỏ, và mọi trận dùng chung một bài nhạc `run`.

## Tham khảo

| Nguồn | Điều lấy |
|---|---|
| Vampire Survivors ([danh sách màn, GameLeap](https://www.gameleap.com/articles/vampire-survivors-all-maps-and-how-to-unlock-them), [BlueStacks stages guide](https://www.bluestacks.com/blog/game-guides/vampire-survivors/vps-stages-guide-en.html)) | Mỗi màn (Mad Forest, Inlaid Library, Dairy Plant) có nền, vật trang trí và bài nhạc riêng, nhận ra ngay từ giây đầu; nền vẫn tối và ít chi tiết để quái và đạn nổi lên. |
| Deep Rock Galactic: Survivor ([biomes](https://bloxodes.com/wiki/deep-rock-galactic-survivor/biomes)) | Mỗi biome có màu đất, vật cản nhỏ và không khí riêng; khác biệt nằm ở **vật rải trên nền**, không chỉ đổi màu. |
| Head Hunter devlog ([music & biome progression](https://matt-burton.itch.io/head-hunter/devlog/875487/music-composition-and-biome-progression-devlog-9)) | Nhạc đổi theo biome: nhịp, âm giai và nhạc cụ nói lên không khí vùng. |

**Học:** mỗi vùng = bảng màu + bộ vật trang trí riêng + bài nhạc riêng; chế độ thử thách có nhạc riêng.
**Tránh:** vật trang trí sáng, to hoặc dày làm lẫn với quái/ngọc (nền phải tối, độ tương phản thấp).
**Quyết định:** vật trang trí vẽ bằng code (`RunGround`, theo `stages.json` `ground.props`), không chặn đường
đi; mỗi vùng và chế độ thử thách khai báo `music` (id trong `audio.json`).

## Nền theo vùng (6B.3, 2026-11-19)

Khác biệt không chỉ ở màu (tham khảo Deep Rock Galactic: Survivor ở trên: mỗi biome một **kiểu đất**): mỗi vùng có
**mảng địa hình** (`ground.patch`: kind, color, share, seed) rải theo **cụm** (khối 4×4 ô, mép lệch ngẫu nhiên) và vẽ
thành **khối tròn liền nhau** có viền tối, nên không lộ lưới ô; mỗi vùng một seed nên hình mảng khác nhau.

| Vùng | Mảng | Chiếm | Chi tiết |
|---|---|---|---|
| Đồng cỏ | cỏ ba lá sáng | 18% | lá ba lá |
| Rừng Âm U | đất trống nâu | 28% | sỏi, rễ cây trồi lên |
| Đầm Lầy Độc | nước nông xanh đen | 32% | gợn sóng, đốm sáng |

Mảng chỉ là nền (không chặn, không gây hại; vũng độc là vật cản riêng, `design/obstacles.md`). Code
`RunGround.patch_at`, test `tests/unit/run/ground_patches_test.gd`.

## Các vùng

| Vùng | Nền | Vật trang trí | Nhạc |
|---|---|---|---|
| Đồng cỏ | cỏ xanh sáng | bụi cỏ, hoa vàng, đá nhỏ | `run`: 132 bpm, ngũ cung La thứ, vui, nhanh |
| Rừng Âm U | cỏ xanh tối | lá rụng, nấm tím, gốc cây, bóng tán cây | `run_forest`: 104 bpm, trầm, thưa, bass kéo dài |
| Đầm Lầy Độc | bùn xanh ô liu | vũng nước độc có gợn, lau sậy, bong bóng | `run_marsh`: 116 bpm, lạc điệu (nửa cung), tiếng sóng tam giác lơ lửng |
| Thử thách | nền của ải gốc | như vùng của ải gốc | `challenge`: 150 bpm, trống dồn |

Boss mọi vùng dùng chung `boss`.

## Kiểm thử

`tests/integration/data/regions_test.gd`: mỗi vùng có `music` khác nhau và có trong `audio.json` (có file `.wav`),
`ground.props` khác nhau; thử thách có `music`.

## Sự kiện riêng của vùng (2026-11-21)

| Vùng | Sự kiện riêng | Dùng thứ có sẵn của vùng |
|---|---|---|
| Đồng cỏ | Lốc cỏ | khoảng trống rộng, ít vật cản |
| Rừng Âm U | Cây đổ | cây `obstacle-tree` |
| Đầm Lầy Độc | Nước độc dâng | vũng độc của đầm |

Chi tiết: [`events.md`](events.md) mục "Sự kiện riêng của vùng".

## Không khí vùng (2026-12-06)

Người dùng 2026-12-06: "làm hiệu ứng môi trường và các vật thể ở trên mỗi map". Mỗi vùng có thêm **vật trang trí
động** trên nền và **hạt bay** trong không khí, vẽ bằng three.js qua `gamekit art fx3d` (sprite-lab, rồi promote).

### Tham khảo

| Nguồn | Điều lấy |
|---|---|
| [RMCAD: The Art of Environmental Effects](https://www.rmcad.edu/blog/the-art-of-environmental-effects-bringing-game-worlds-to-life/) | Hạt môi trường (phấn hoa, bụi, tro) nói lên vùng đất ngay lập tức, nhưng phải chỉnh để không làm rối lối chơi. |
| [Hollow Knight art (PC Gamer)](https://www.pcgamer.com/uk/hollow-knights-charming-art-sets-the-bar-for-hand-drawn-games) | Môi trường tối, chỉ vài nguồn sáng nhỏ (đom đóm, đèn) sáng lên: hợp với nấm phát sáng của rừng. |
| [Indie DB: feeling the environments](https://www.indiedb.com/tutorials/feeling-the-environments-the-magic-of-particle-effects) | Lá đặt quá gần camera làm vỡ cảm giác 2D: lá giữ nhỏ, thưa, cùng một độ sâu. |

**Học:** mỗi vùng một loại hạt riêng, nhận ra ngay. **Tránh:** hạt sáng, to, dày hoặc cùng màu quái/ngọc.
**Quyết định:** hạt bay thưa (1 hạt mỗi ô 220–260 px), vẽ mờ (`alpha` 0.7–0.85) trên các đơn vị; vật trang trí
không chặn, không gây hại, tránh chân vật cản; màu theo bảng màu sẵn có của vùng.

| Vùng | Vật trang trí (`ambient.decor`) | Hạt bay (`ambient.air`) |
|---|---|---|
| Đồng cỏ | khóm hoa dại đung đưa (`decor-wildflower`, 70) | phấn hoa (`amb-pollen`), gió sang phải |
| Rừng Âm U | nấm phát sáng tím (`decor-glowshroom`, 55) | lá rơi lật 3D (`amb-leaf`), rơi xuống |
| Đầm Lầy Độc | cỏ nến (`decor-cattail`, 55), bong bóng độc vỡ (`decor-bubble`, 45) | bào tử độc (`amb-spore`), bay lên |

Code: `src/run/world/ambience.gd` (rải theo seed của ải, hạt bay theo lưới ô quanh camera, trượt theo gió và
quay vòng trong ô nên không giật), `run.gd` `_draw_decor` (dưới vật cản) và `_draw_air` (trên các đơn vị).
Test: `tests/unit/run/ambience_test.gd`, `tests/integration/data/regions_test.gd::test_regions_have_their_own_ambience`.
Ảnh: `production/qa/evidence/region-ambience/`.
