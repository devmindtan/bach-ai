# Kế hoạch 2026-12-05: soát giao diện mobile + góp ý của người dùng

Nguồn: người dùng 2026-12-05 ("Giao diện còn rất nhiều chỗ lỗi hãy tiến hành đánh giá và lên kế hoạch đầy đủ",
kèm 14 góp ý). Ảnh soát: 16 màn chụp 1560×720 `--mobile-ui` (tỉ lệ của máy tta35), xem cả màn rồi cắt từng vùng ×2.

Mỗi dòng dưới đây là **một task nguyên tử** (một commit, tự kiểm được), làm theo thứ tự. Mục có dấu ❓ cần người dùng
trả lời trước khi làm.

## A. Lỗi giao diện tìm được khi soát

| # | Màn | Lỗi | Hướng sửa | Kiểm |
|---|---|---|---|---|
| A1 | Mọi màn có "×" (lên cấp: "Đổi ×2", "Cỡ − → ×1.49"; Quay đồ: "Quay ×1") | "×" lấy từ font dự phòng, nằm cao hơn dòng chữ, nhìn như "X" in nhỏ | thêm glyph × vào font chính, hoặc đổi sang chữ "x" của font chính; test `glyph_coverage_test` phủ "×" | test fail trước; ảnh lên cấp ×2 |
| A2 | Lên cấp: nút Đổi / Loại / Bỏ qua (góp ý số 10) | chữ trong nút căn không đều: "Đổi ×2" lệch trái, "Loại ×1" ở giữa, "Bỏ qua ×2 · +10 vàng" chạm viền | ba nút cùng bề rộng theo nội dung dài nhất, chữ căn giữa cả ngang lẫn dọc | ảnh vùng nút ×2 |
| A3 | Lên cấp, các bảng trong trận trên mobile | chữ trong thẻ 11–16 px (dòng tỉ lệ hiếm, mô tả, "Ẩn bảng"): khó đọc trên điện thoại 6" | bản mobile riêng của bảng lên cấp: thẻ to hơn, ít chữ hơn (mô tả cắt gọn, chi tiết khi chạm); `panel_scale` không đủ | ảnh 1560×720 + emulator |
| A4 | HUD trong trận | vòng cấp: chữ "cấp" bên dưới số bị cắt ở mép dưới vòng tròn | căn lại theo cỡ font sau khi nhân `hud_scale` | ảnh HUD ×2 |
| A5 | Ghi công (Credits) | trên điện thoại không có nút quay lại (PC dùng Esc), chữ nhỏ | thêm ◂ (cùng loại với `MobileKit.top_bar`), cỡ chữ mobile; mở rộng `mobile_back_test` phủ cả màn không dùng top_bar | test fail trước; emulator |
| A6 | Cây kỹ năng | ô nút 76 px (< 96 px nên chạm); nhãn "2/3" đè lên viền ô | ô theo số hàng nhưng tối thiểu 88 px, cho cột cuộn được; nhãn cấp nằm trong ô | ảnh ×2 |
| A7 | Bộ thẻ | số giá thẻ ("0", "1", "2") và dấu ✓ ở góc ô quá nhỏ (≈12 px) | cỡ tối thiểu 22 px trên mobile | ảnh ×2 |
| A8 | Trang bị | nhân vật ở giữa các ô rất nhỏ; ô trống chỉ có chữ | phóng nhân vật theo khoảng trống; ô trống có icon mờ của loại ô | ảnh |
| A9 | Mọi lớp phủ mobile mở từ màn không full_width | lỗi lệch layer chỉ thấy trên máy thật (bài học 2026-12-05) | một lượt thử trên emulator cho từng màn và từng lớp phủ (cài đặt, hỏi xác nhận, bảng trong trận); ghi ảnh vào `production/qa/evidence/mobile-port/` | ảnh emulator |
| A10 | Tổng quan font (góp ý số 11) | ngoài A1: kiểm mọi ký tự đặc biệt đang dùng (◂ ▸ → · ✓ ★ ×) trên mọi màn | lập danh sách ký tự từ `src/` + `assets/data`, so với font; sửa từng ký tự thiếu | `glyph_coverage_test` |

## B. Góp ý của người dùng (2026-12-05)

| # | Góp ý | Chỗ trong code / dữ liệu | Hướng làm | Kiểm |
|---|---|---|---|---|
| B1 | Bỏ quái dí ở màn tải trận | `src/front/loading.gd` (`_chasers`, V8 "loading-chase") | bỏ hàng quái, giữ tên ải + thanh tải + mẹo | `loading_test` + ảnh |
| B2 | Các cục đá có hình dạng tự do, không giống nhau | `src/run/obstacles.gd`, `obstacle_view.gd` | mỗi cục đá sinh hình riêng từ seed (đa giác lệch, cỡ, vết nứt), vẫn pixel art; hitbox theo hình | ảnh nhiều đá trong một cảnh |
| B3 | Chạm đúp vào nhân vật là vào luôn, không cần nút "Dùng sổ này" | `src/front/characters.gd` (cả PC lẫn mobile) | đúp chuột / chạm đúp vào dòng sổ = "Dùng sổ này"; chạm một lần vẫn chỉ chọn | test input + emulator |
| B4 | Quái nấm bắn: không hiện vòng đỏ báo | `ed1a0669` (đĩa tối + viền đỏ nhấp nháy cho đạn quái), `src/run/enemies.gd` | bỏ vòng đỏ báo ở **mọi** đạn của quái (người dùng chốt), giữ đĩa tối nếu cần đọc hướng | ảnh lúc nấm bắn |
| B5 | Lên cấp hơi nhanh | `assets/data/run_config.json` `xp` (base / growth / flat), `xp_mul`, `xp_drop_chance` | tăng `growth`, chạy `--demo` so số lần lên cấp trước/sau; con số chốt ghi vào `design/` | `/balance-check`, dòng "Run over" |
| B6 | Rương của quái tinh anh rơi 15% | `run_config.json` mục elite (hiện tinh anh **luôn** rơi rương) | thêm `elite_chest_chance: 0.15`, code đọc từ dữ liệu; Săn tinh anh (sự kiện) vẫn chắc chắn có rương (người dùng chốt) | test rơi rương với seed cố định |
| B7 | Vào trang ải thì chọn sẵn ải mới nhất | `src/front/stage_select.gd` (`_n`) | mặc định `_n` = ải cao nhất đã mở, vùng của ải đó | test + ảnh |
| B8 | Hoả y hiện vòng đỏ mờ cho phạm vi chiêu | `assets/data/upgrades_mage.json` "Hoả y", vẽ chiêu trong `src/run/` | vòng đỏ mờ (alpha thấp, không nhấp nháy) theo bán kính thật của chiêu, đi theo nhân vật | ảnh trong trận |
| B9 | Chữ ở nút đổi, huỷ… của thẻ chưa đều | = A2 | | |
| B10 | Thanh máu boss chưa về như cũ | `src/run/run_hud.gd` / `boss_view.gd`: thanh máu boss đang có nền giấy | người dùng chốt: về kiểu cũ **không có nền giấy**; tìm commit đã thêm nền giấy (`git log -S` trên file vẽ thanh) để lấy lại kiểu trước đó | ảnh `production/ui` 03d-boss so với bản cũ |
| B11 | Font nhiều chỗ lỗi | = A1, A10 | | |
| B12 | Hiệu ứng cháy trên boss nhỏ quá to | vẽ hiệu ứng cháy trên quái (`src/run/`), đang theo cỡ boss/hạng chứ không theo sprite | cỡ lửa theo khung sprite thật của quái (`SpriteAnchor`), có trần | ảnh boss nhỏ đang cháy |
| B13 | Đánh hộ vệ của boss mà máu boss không tụt | người dùng chốt: chính **quái hộ vệ** của boss đánh không mất máu, rõ nhất là hộ vệ giáp; tra giáp / khiên / `shell` của hộ vệ trong `enemies.gd` và `monsters.json` | tái hiện bằng ải boss có hộ vệ giáp + test hồi quy (sát thương lên hộ vệ giáp > 0) fail trước | test + ảnh thanh máu hộ vệ |

## C. Câu trả lời của người dùng (2026-12-05)

1. B10: thanh máu boss bản cũ **không có nền giấy**.
2. B13: quái **hộ vệ** đánh không mất máu, nhất là hộ vệ giáp.
3. B4: bỏ vòng đỏ báo ở **mọi** quái bắn.
4. B6: 15% cho tinh anh thường; Săn tinh anh vẫn chắc có rương.

## E. Bản đánh giá người dùng gửi (2026-12-05), đã kiểm trên code

| # | Ý của bản đánh giá | Kiểm thật | Kết luận / task |
|---|---|---|---|
| E1 | Cây thẻ trùng khung (template fatigue) | `card_trees.json`: **56/56** cây đúng 8 nút, cùng khung sát thương → vùng/hồi chiêu → hiệu ứng → +1 số lượng → 2 keystone | Đúng. Giữ khung cho chiêu khởi đầu của 4 lớp; chiêu bậc cao (Hố đen, Bão tuyết, Quạ bóng đêm, Lưới bẫy…) mỗi cây có keystone đổi cơ chế riêng. Thiết kế trước trong `design/` (mỗi chiêu: keystone cũ → mới, lý do), người dùng duyệt danh sách rồi mới sửa dữ liệu + code |
| E2 | Keystone Hút máu 10% dùng quá nhiều | có trong **30/56** cây, gồm cả chiêu pháp sư / cung thủ (frost_nova, blizzard, arrow_rain, hawk…) | Đúng. Hút máu chỉ giữ ở chiêu cận chiến / hệ huyết của Kiếm sĩ và Sát thủ; pháp sư / cung thủ đổi sang keystone khác (giảm hồi chiêu khi hạ quái, khiên ảo…). Đi cùng E1, cùng bước duyệt |
| E3 | Thêm thử thách | `challenges.json`: **3** (Đêm dơi, Hội tinh anh, Vua trở lại) | Đúng. Đề xuất 3 cái mới dùng hệ có sẵn: Sương mù (tầm nhìn/tầm đánh giảm), Triều độc lan (dùng `poison_tide.gd`), Đua tốc độ (90 s hạ hết tinh anh). Thiết kế luật trong `design/challenge.md`, người dùng duyệt rồi làm từng cái |
| E4 | Tách `src/run/` (32 file phẳng) thành thư mục con | đúng 32 file `.gd` cùng cấp | Hợp lý nhưng rủi ro (đường dẫn `preload`, scene, test nguồn đọc theo đường dẫn). Làm **sau cùng**, một commit chỉ di chuyển (`git mv`), không đổi logic; `gamekit test` + chạy thử trận |
| E5 | Object pooling cho ngọc XP, số sát thương, vùng hiệu ứng | ngọc/vùng/quái là **mảng dữ liệu** vẽ trong `_draw` (không phải node); số sát thương có trần `max_damage_numbers` 96 | Phần lớn **không cần**: không có node để tái dùng. Thay bằng: đo FPS thật trên emulator ở ải đông quái nhất (thử thách Đêm dơi, burst 60) bằng `--bench`, chỉ tối ưu chỗ đo ra chậm |
| E6 | Dọn tài liệu / `_doc` cũ vào `design/archive/` | `design/archive/` đã có; nhiều `_doc` trong `run_config.json` ghi lịch sử | Đúng. Định kỳ: kế hoạch đã xong chuyển vào `production/plans/archive/`; `_doc` chỉ giữ quy tắc hiện hành, lịch sử chuyển vào `design/` |

## D. Thứ tự làm

1. Lỗi rõ, nhỏ: A1/A10 font, A2 nút lên cấp, A4 HUD, A5 Credits, B1, B7, B6.
2. Gameplay: B3, B5, B8, B12, B4, B13, B10.
3. Giao diện mobile lớn hơn: A3 bảng lên cấp mobile (dựng bản thử trên `design-web/` trước, người dùng duyệt), A6, A7, A8.
4. Đá B2 (làm trong Sprite Lab / code vẽ, xem ảnh nhiều mẫu).
5. Lượt emulator A9 cho mọi màn, kèm đo FPS (E5).
6. Thiết kế E1/E2/E3 trong `design/` → người dùng duyệt → làm.
7. E6 dọn tài liệu, E4 tách thư mục (cuối cùng).

Mỗi task: `gamekit test bach-ai` → commit chỉ khi `grep -q " 0 failed"`; thứ người chơi thấy thì có ảnh trong
`production/qa/evidence/<việc>/`.

## Trạng thái (2026-12-05, soát lại cuối ngày)

| # | Trạng thái |
|---|---|
| A1, A2, A5, A6, B1, B3–B8, B10, B12, B13 | xong (xem `git log`) |
| A4 | không tái hiện: "CẤP" nằm trọn trong vòng cả PC lẫn phone (font VT323 từ `b9a7707a`) |
| A7 | đã đạt khi dựng màn Bộ thẻ phone: số giá cỡ 26, ✓ cỡ 30 (≥ 22) |
| A8 | xong: nhân vật to hơn (`cff50785`), ô trống có icon mờ (`c1ea9134`) |
| A9 | ảnh emulator ở `production/qa/evidence/mobile-port/` |
| A10 | test `test_every_shown_character_is_in_the_main_font` (`3a472989`): 18 ký hiệu đang vẽ bằng DejaVu (← ↑ ↓ → ▸ ▶ ◂ ▲ ▼ ✓ ♥ ⚔ ★ ✦ ⚗ ♣ ◆ ■), giữ trong `FALLBACK_OK` chờ người dùng chọn cách thay; ký hiệu mới bị chặn |
| A3 | agent khác đang làm (`level_up_mobile.gd`) |
| B2 | xong (`8ccac431`) |
| E1, E2, E3 | chờ người dùng duyệt thiết kế |
| E4 | làm sau cùng, khi không còn agent nào sửa `src/run/` |
| E5 | `production/qa/perf-baseline.md` |
| E6 | kế hoạch xong đã vào `production/plans/archive/` (`0bea4896`) |
