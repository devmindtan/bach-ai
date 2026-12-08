# Giao diện Android: bổ sung phần thiếu so với PC (2026-12-08)

Người dùng 2026-12-08 (emulator tta35): "hãy tiếp tục lên kế hoạch cải thiện giao diện cho android thêm nhìn nó
sơ sài quá", "còn rất nhiều thứ thiếu mà android không có so với pc".
Quy trình mỗi màn: thiết kế trên `design-web/games/bach-ai/` (khung 1560×720, `"size": [1560, 720]`) → người dùng chọn
→ port → `gamekit android bach-ai` + `gamekit android shot bach-ai <màn>` → soi ×2 → commit.

## Đã sửa (2026-12-08)
- Gạch cam ở màn tiêu đề đè dòng "Ải 0 · Kiếm sĩ" (7b11c791).
- Mũi tên trở về lệch khỏi tâm nút (7b11c791).
- Có lệnh `gamekit android` (build + cài + mở + chụp).

## Bước 0: nhìn được bản phone của mọi màn (làm trước)
`production/ui/` có 60 màn nhưng đều là ảnh PC 1280×720; không có ảnh phone nên không so được.
- Thêm biến thể phone vào `production/ui/screens.json` (args `--mobile-ui`, 1560×720), để `gamekit ui-shots`
  chụp cả hai. Dashboard đặt ảnh PC cạnh ảnh phone.
- Lập bảng so từng màn: PC có gì, phone thiếu gì. Bảng này là danh sách việc của các bước sau.

### Kết quả bước 0 (2026-12-08): 56 màn `-phone` trong `production/ui/`, so 24 màn chính cạnh bản PC
Lỗi (sửa ngay, không cần thiết kế):
- **E1** `01d2/01d3/01d4-equipment-*-phone`: số cường hoá "+3", "+10" tràn khỏi viền ô đồ (ui-shots báo). **Đã sửa** `32ee5377`.
- **E2** `01f2-stage-detail-phone`: bảng "Chi tiết" là trang giấy của bản PC đè lên màn phone (khác phong cách, che mất cột phải). **Đã sửa:** phone không mở trang giấy PC nữa, bỏ ảnh `01f2-stage-detail-phone`; bảng Chi tiết kiểu phone vào bảng thiếu thông tin dưới đây.
- **E3** `04-level-up-phone`: thiếu nút **Nhân vật** (PC có "Nhân vật (Tab)"; bảng mốc cấp bản phone có). **Đã sửa.**

Thiếu thông tin so với PC (cần thiết kế trên web trước):
| Màn | PC có, phone không |
|---|---|
| Thua / Thắng (06, 07) | bản PC thu nhỏ đặt giữa: chữ bảng sát thương ~10 px, không đọc được trên điện thoại; nửa dưới trống. **Đã làm:** hướng 2 của design-web mobile-runend (người dùng chọn 2026-12-08) |
| Nhân vật trong trận (05c) | thẻ từng chiêu (sát thương, hồi chiêu, vùng, cấp ■■□), dòng "gốc + thẻ" của từng chỉ số. **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Sảnh (01) | chiêu khởi đầu và mô tả ("Chém kiếm…"), "Xem đủ chỉ số". **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Chọn ải (01f) / Thử thách (01j) | chọn **bộ thẻ** mang vào trận, độ khó so với Ải 1 (máu/sát thương/mật độ quái), phần thưởng khi thắng; bảng **Chi tiết** (chỉ số từng quái, mốc thời gian, sự kiện). **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Bộ thẻ (01i2) | mô tả thẻ đang chọn, thanh điểm hiếm, đặt tên bộ, tỉ lệ thẻ. **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Trang bị (01d) | bảng tổng chỉ số nhân vật (Máu, Giáp, Sát thương, Tốc độ…). **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Lên cấp (04) | dòng tỉ lệ độ hiếm (Thường 70% · Hiếm 25%…). **Đã làm** (design-web mobile-gaps, 2026-12-08) |
| Mốc cấp (08) | ghi chú "Chỉ có tác dụng trong trận này". **Đã làm** (design-web mobile-gaps, 2026-12-08) |

Giống PC, ổn: tiêu đề, cuốn sổ, quay đồ, nhiệm vụ, bách khoa, cây thẻ, cây kỹ năng, cài đặt, tạm dừng, HUD.

## Bước 1: bảng trong trận chưa có bản phone (soát code, `run_panels.gd`)
| Bảng | PC | Phone hiện tại |
|---|---|---|
| Kết thúc trận (thắng / thua) | thẻ số liệu, tab, biểu đồ sát thương, bảng sát thương | **Đã làm:** `RunEndMobile` |
| Cửa hàng giữa trận (`show_shop`) | danh sách hàng | **Đã làm:** `EventMobile.show_shop` |
| Bàn thờ (`show_altar`) | lựa chọn hiến tế | **Đã làm:** `EventMobile.show_altar` |
| Xem nhanh (`show_peek`) | bảng xem lén | **Đã làm:** `LevelUpMobile.show_peek` (nút 72 px) |
| Tạm dừng / Nhân vật | ô chiêu có thông tin, buff, mốc, chỉ số | dải rút gọn: cần so lại xem mất thông tin nào |

## Bước 2: HUD trong trận
- So HUD PC và phone ở cùng thời điểm (thanh kinh nghiệm, ô chiêu và hồi chiêu, buff đang có, cảnh báo boss).
- Nút cài đặt góc phải: chờ người dùng chỉ rõ chỗ lệch (cao hơn chữ số ~3 px, hay lề phải 37 px so với lề trái 17 px).

## Bước 3: các màn ngoài trận
Màn đã có bố cục phone (stage_select, characters, album, equipment, card_tree, skill_tree, deck, gacha,
missions, settings): theo bảng của bước 0, bổ sung phần thiếu và soát cỡ chữ / vùng chạm (≥ 64 px).
Màn gần như chưa có bố cục phone: credits, loading.

## Thứ tự đề xuất
Bước 0 → Kết thúc trận → Tạm dừng / Nhân vật → HUD → Cửa hàng / Bàn thờ → các màn ngoài trận.

## Soát phone 2026-12-08 (chiều, tự soát)
Đi từ hành động người chơi và soi ảnh phone ×2; mỗi lỗi có test fail trước:
- Không mở được xe hàng / tế đàn trên phone (chỉ có phím E) → đi vào sự kiện là mở (`map_event_touch_test`).
- Chữ hướng dẫn phím trên phone: mẹo màn tải, câu báo thương nhân, thẻ Lướt (`loading_tips_test`, `phone_desc_test`).
- Câu báo giữa màn và mũi tên mép tính sai khung HUD phone (`hud_view_test`).
- Mũi tên ◂ ▸ của Cài đặt lệch / khác cỡ (`stepper_arrow_test`); thông báo đáy nhỏ, lệch tâm (`notice_phone_test`).
- Dải lên cấp dài cắt mất "…" (`level_up_sub_clip_test`); dải xem chiến trường nút nhỏ (`peek_phone_test`).
- Danh sách thử thách thiếu luật (`stage_mobile_test`).
- Ảnh chụp phone của tiêu đề / credits / màn tải không dời vào giữa như máy thật (đã sửa `_center_menus`).
- Nút bị tắt không nói lý do: tab sảnh khóa, chế độ khóa, Quay đồ thiếu đá, Cây kỹ năng, Cây thẻ → nhận chạm và báo lý do; chặn bằng `phone_dead_button_test`.
- Nút Quay lại của Android thoát hẳn game (mặc định Godot) → giống Esc; ở màn tiêu đề phone thì thoát; trang phủ thì đóng trang (`android_back_test`, `overlay_back_test`).
