# Kế hoạch cải thiện từ đánh giá người chơi (người dùng 2026-12-03)

Yêu cầu: "đưa ra kế hoạch cải thiện cái cũ: tái cấu trúc code, nâng cấp giao diện, nâng cấp trải nghiệm (xem đánh giá
của người chơi các game tương tự)". Nguồn: bình luận itch.io và trang tổng hợp đánh giá Steam (Vaporlens) về các game
survivors-like (Vampire Survivors, Brotato, Halls of Torment, Rogue: Genesia, Army of Ruin…), hướng dẫn trợ năng của
Brotato. Đây là chủ đề lặp lại trong các bình luận, không phải số đo; mỗi mục ghi điều người chơi nói → áp vào Bách Ải.

Việc đã được chọn trước (vẫn làm): quái chia đôi + quái né đạn; trùm 2 pha.

## 1. Cảm giác đánh và phản hồi (người chơi chê nhiều nhất)

Người chơi nói: đòn đánh "lờ đờ, không đã tay"; khi bị đánh chỉ có "một nháy nhỏ giữa bầy quái" nên không biết mình
đang mất máu.

| # | Việc | Vì sao |
|---|---|---|
| F1 | Bị đánh: viền đỏ mép màn hình theo % máu mất, số máu mất hiện trên đầu nhân vật, tiếng "hự" | phản hồi bị đánh rõ giữa bầy quái |
| F2 | Đòn nặng (trùm, quái tinh anh, chiêu Huyền thoại): khựng hình 30–50 ms + rung nhẹ, có thể tắt | đòn có trọng lượng |
| F3 | Quái chết: bung mảnh + vệt sáng ngắn theo nguyên tố của đòn kết liễu | thấy rõ mình hạ được quái |

## 2. Rối mắt và trợ năng

Người chơi nói: cuối trận hiệu ứng che hết màn hình; muốn tắt số sát thương, chỉnh độ mờ hiệu ứng, tắt rung (Brotato có
các mục này, Vampire Survivors không có và bị phàn nàn).

| # | Việc | Vì sao |
|---|---|---|
| A1 | Cài đặt "Số sát thương": Tất cả / Chỉ chí mạng / Tắt; cỡ chữ số | giảm rối khi đông quái |
| A2 | Thanh trượt độ mờ hiệu ứng chiêu (0–100%) thay cho 3 mức hiện có | nhìn thấy quái và đạn |
| A3 | Tắt/giảm rung màn hình; viền sáng cho đạn của quái (luôn đọc được) | trợ năng, an toàn |

## 3. Nhịp trận và bị vây kẹt

Người chơi nói: đầu trận chậm, ít quái; giữa trận bị quái vây kín không thoát được.

| # | Việc | Vì sao |
|---|---|---|
| P1 | Đo thời điểm lên cấp 2/3/5 và mật độ quái phút đầu; mục tiêu lên cấp 2 trong 15 s, cấp 5 trong 60 s | đầu trận vào nhịp nhanh |
| P2 | Khi bị vây kín (quái chạm từ ≥ 3 phía), lần bị đánh kế tiếp đẩy lùi quái quanh người (hồi 8 s) | không chết vì kẹt cứng |
| P3 | Sự kiện giữa trận ở phút 2–3 (đợt tinh anh có báo trước, rương có quái canh) | bớt đoạn nhàm |

## 4. Build và kết hợp

Người chơi nói: build "thành hình trong vài phút đầu hoặc không bao giờ"; tiến trình ngoài trận toàn "+10% chỉ số" là
nhàm; kết hợp (synergy) bị khoá sau cày cuốc.

| # | Việc | Vì sao |
|---|---|---|
| B1 | Thẻ lên cấp ghi kết hợp: "Gây Bỏng → với Độc thành Nổ khí độc", nhãn khi thẻ hợp với chiêu đang có | thấy được build |
| B2 | Màn tạm dừng (Esc) hiện build đang có: chiêu, cấp, trạng thái gây ra, phản ứng có thể kích | đọc build giữa trận |
| B3 | Rà cây kỹ năng ngoài trận: nút "+x% chỉ số" thuần đổi bớt thành nút mở lựa chọn mới (thẻ, chiêu) | tiến trình có ý nghĩa |

## 5. Giao diện

| # | Việc | Vì sao |
|---|---|---|
| U1 | Màn chọn thẻ lên cấp: so sánh trước/sau (sát thương, hồi chiêu) ngay trên thẻ | quyết định nhanh |
| U2 | Màn hình Cài đặt gom các mục trợ năng A1–A3 thành một trang rõ ràng | dễ tìm |
| U3 | Mọi màn có test bố cục thật (ui_fit_test) cho trường hợp chữ dài nhất | chặn tràn chữ |

## 6. Kỹ thuật

| # | Việc | Vì sao |
|---|---|---|
| T1 | Tách tiếp `run.gd` (3.895 dòng): phần ra chiêu `_cast` (~300 dòng) thành `RunCasts` | dễ thêm chiêu, ít lỗi |
| T2 | Bench hiệu năng 500 quái + nhiều hiệu ứng (Halls of Torment bị chê crash/giật): mục tiêu ≥ 60 fps | ổn định |
| T3 | Test dữ liệu: mọi thẻ có mô tả khớp `on_hit`/`zone` (hiệu ứng ghi trong mô tả phải có trong dữ liệu) | mô tả đúng |

**Kết quả T2 (2026-12-03, `--bench`, Xvfb vẽ bằng CPU):** game giới hạn 200 quái sống cùng lúc (`run_config.max_enemies`), nên
`--bench=500` thực tế giữ ~190 quái. Logic (sim) với mọi chiêu cấp 5: hiệp sĩ avg 3,1 / p95 6,9 ms; pháp sư 2,4 / 8,6;
cung thủ 1,6 / 6,9; sát thủ 1,2 / 7,2 ms, đều dưới ngân sách 16,6 ms của 60 fps. Thời gian khung trên Xvfb (60–140 ms) là
vẽ bằng CPU, không đại diện cho GPU. Bench giờ in thêm `draw_calls_max`: sân trống 479, 200 quái 1.372 (~4,5 lệnh vẽ mỗi
quái, vì quái khác loại xen nhau nên không gộp lô được). Tuỳ chọn, chỉ làm khi bạn muốn: vẽ quái gom theo loại để gộp lô
(có ích nhất cho bản web).

## 7. Trình bày ngoài gameplay (người dùng 2026-12-03: "icon game, UI… những thứ ngoài lề cũng phải nâng cấp")

Người chơi đánh giá game qua icon, ảnh cửa hàng và màn tiêu đề trước khi chơi. Mọi mục thiết kế lại đi theo skill
`ui-redesign`: tham khảo ≥ 2 game, dựng 2–3 hướng trên `design-web/`, bạn chọn rồi mới port. Icon và logo dùng nhân vật
minifig do bạn vẽ, không tự tạo nhân vật mới.

| # | Việc | Hiện trạng → mục tiêu |
|---|---|---|
| V1 | Icon game: bản riêng cho 16/32/48/256 px (đầu + mũ đỏ, nền tròn) | `icon.png` là cả người hiệp sĩ, ở 32 px không còn nhận ra |
| V2 | Favicon web, icon `.ico` cho Windows, màn khởi động (boot splash) theo màu game | đang dùng mặc định |
| V3 | Logo chữ "BÁCH ẢI" vẽ pixel (nét, viền, bóng) thay chữ font thường ở màn tiêu đề | chữ font mịn, lệch phong cách pixel |
| V4 | Màn tiêu đề sống động: mây/chim bay, cổng lồng đèn đung đưa, nhân vật đứng gió thổi | nền tĩnh |
| V5 | Chuyển màn (mờ/quét) và hiệu ứng nút khi chọn (nảy nhẹ, tiếng "tách") ở mọi menu | đổi màn tức thì, nút chỉ đổi màu |
| V6 | Một bộ font pixel có dấu tiếng Việt cho mọi màn (tiêu đề, số, nội dung) | trộn font mịn và font pixel |
| V7 | Rà bộ icon chiêu/thẻ/vật phẩm: cùng cỡ, cùng kiểu viền, khung theo độ hiếm | icon vẽ ở nhiều đợt, viền và cỡ chưa đều |
| V8 | Màn tải: mẹo chơi + hình nhân vật/quái; con trỏ chuột pixel; màn Credits trau chuốt | màn tải chỉ có thanh |
| V9 | Ảnh cửa hàng (capsule, 5 ảnh chụp, GIF ngắn) từ `gamekit ui-shots` | tuỳ chọn, chỉ làm khi bạn muốn phát hành |

## Thứ tự đề xuất

1. Đã chọn: quái chia đôi + né đạn → trùm 2 pha.
2. F1–F3 (cảm giác đánh) và A1–A3 (rối mắt): người chơi chê nhiều nhất, làm nhanh.
3. P1–P3 (nhịp trận), B1–B2 (đọc build).
4. V1–V3 (ấn tượng đầu: icon, logo), rồi U1–U3, V4–V8.
5. T1–T3, B3; V9 tuỳ chọn.

## Nguồn

- https://itch.io/post/5844812, https://itch.io/post/9481670, https://itch.io/post/12532306 (bình luận người chơi)
- https://vaporlens.app/app/2218750/halls_of_torment (tổng hợp đánh giá Steam)
- https://vaporlens.app/app/2067920/rogue_genesia, https://vaporlens.app/app/3008340/day_of_the_shell
- https://www.ludo.guide/guide/brotato/getting-started/controls-keybindings/accessibility-options
- https://steamcommunity.com/app/1794680/discussions/0/4631482569784862180 (Vampire Survivors, hiệu ứng che màn hình)
- https://scribe.disroot.org/comment/9255518 (meta progression)
