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

## Bước 1: bảng trong trận chưa có bản phone (soát code, `run_panels.gd`)
| Bảng | PC | Phone hiện tại |
|---|---|---|
| Kết thúc trận (thắng / thua) | thẻ số liệu, tab, biểu đồ sát thương, bảng sát thương | dùng bản PC phóng to |
| Cửa hàng giữa trận (`show_shop`) | danh sách hàng | dùng bản PC phóng to |
| Bàn thờ (`show_altar`) | lựa chọn hiến tế | dùng bản PC phóng to |
| Xem nhanh (`show_peek`) | bảng xem lén | dùng bản PC phóng to |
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
