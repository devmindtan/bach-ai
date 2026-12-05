# Soát bản mobile (Android) — 2026-12-05

Yêu cầu của người dùng: "cần thiết kế lại bộ giao diện phù hợp hơn với mobile … giống game trên máy tính chỉ bị thu
nhỏ; không hướng dẫn phím; gameplay gần hơn; kiểm tra lại toàn bộ". Đã chốt: **màn ngang**, **giữ bản PC như cũ**
(hai bộ giao diện), soát mọi màn + gameplay trên điện thoại, soát lại sau khi làm xong.

Máy thử: emulator `tta35`, 2340×1080, 440 dpi (~6,1"), APK debug 0.7.2. Ảnh: `evidence/mobile-audit-2026-12-05/`.

## Lỗi tìm được (lượt đầu: tiêu đề, sổ nhân vật, chọn ải, trong trận)

| # | Chỗ | Lỗi | Ảnh |
|---|---|---|---|
| 1 | mọi màn | Không toàn màn hình: thanh trạng thái Android hiện, viền đen hai bên (khung 1280×720 giữ tỉ lệ 16:9 trên màn 19,5:9) | 01–04 |
| 2 | mọi màn | Dòng gợi ý phím ("← → chọn · Enter …", "Esc về sổ", "(H)", "(C)", "(D)", "(Tab)") — điện thoại không có phím | 01–03 |
| 3 | sổ (sảnh, chọn ải…) | Chữ phụ 15–18 px → ~1,2–1,4 mm trên máy, khó đọc; cỡ chữ tối thiểu nên ~2,5 mm | 02, 03 |
| 4 | sổ | Vùng chạm nhỏ: ô ải ~30 px (2 mm), tab "Thường/Vô tận" ~25 px cao, nút ◂ ▸ bộ thẻ ~10 px; Material/Apple khuyên ≥ 7–9 mm | 03 |
| 5 | sổ | Bố cục hai trang 1280×720 nằm giữa, hai bên màn bỏ trống | 02, 03 |
| 6 | trong trận | Camera quá xa: nhân vật ~60 px thật (~3,5 mm), quái nhỏ khó nhìn; người dùng: "gameplay cần gần hơn" | 04 |
| 7 | trong trận | Biểu tượng HUD (đầu lâu, vàng, cài đặt) ~25 px, chữ thời gian nhỏ | 04 |

## Còn phải soát (lượt sau, cùng emulator)

Các màn còn lại trong `production/ui/screens.json` (trang bị, cây kỹ năng, bộ thẻ, quay đồ, nhiệm vụ, album, cài đặt,
lên cấp, tổng kết trận, Ghi công) và cảm giác chơi: cần điều khiển ảo, nhặt đồ, chọn thẻ lên cấp bằng chạm.

## Hướng làm (theo quy trình web trước)

1. Tham khảo ≥ 2 game survivors bản mobile chơi ngang, ghi vào `design-web/games/bach-ai/specs/mobile.md`.
2. Dựng 2–3 hướng giao diện mobile trên `design-web/` (khung ngang 2340×1080 / 19,5:9, chữ ≥ 2,5 mm, nút ≥ 7 mm,
   không gợi ý phím) cho sảnh + chọn ải + HUD trước; người dùng chọn rồi mới port.
3. Camera trong trận: thêm mức phóng riêng cho mobile vào `assets/data/run_config.json` (không đổi bản PC).
4. Soát lại toàn bộ trên emulator sau khi port.
