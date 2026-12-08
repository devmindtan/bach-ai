# Vòng nâng cấp tổng thể · 2026-12-08

Người dùng 2026-12-08: "lên kế hoạch (phát triển, chỉnh sửa, nâng cấp mọi mặt của dự án từ code, giao diện, tối
ưu…) → chia nhỏ → làm → kiểm tra; một vòng lặp như thế đến khi hoàn thành kế hoạch lớn". Mỗi việc dưới đây là một
task nguyên tử: một thay đổi, có test (fail trước nếu là lỗi), chụp ảnh nếu người chơi thấy, một commit.

Không nằm trong vòng này (cần người dùng duyệt thiết kế trên web trước): logo chữ V3, màn tiêu đề động V4,
chuyển màn V5, icon game V1/V2, ảnh cửa hàng V9 (tuỳ chọn).

## 1. Âm thanh: soát từ hành động người chơi (AGENTS.md)
| # | Việc | Kiểm tra |
|---|---|---|
| S1 | Lập bảng hành động (chạm nút bị từ chối, tab khoá, mua hàng, hiến tế, mở/đóng trang phủ, nút Back) → tiếng đang phát | test ghi `Sfx.played` |
| S2 | Bổ sung tiếng còn thiếu, dùng lại tiếng có sẵn trước khi tạo tiếng mới | `gamekit audio test` + test |

## 2. Tối ưu
| # | Việc | Kiểm tra |
|---|---|---|
| P1 | Đo `gamekit perf` cảnh đông quái (ms/khung avg/p95, node, orphan) làm mốc | số liệu ghi vào đây |
| P2 | Sửa điểm nóng rõ ràng nếu p95 vượt ngân sách 16,6 ms, đo lại | trước/sau |

## 3. Chất lượng code
| # | Việc | Kiểm tra |
|---|---|---|
| Q1 | `gdlint src/`: sửa lỗi thật (biến/hàm không dùng, so sánh sai), không sửa hàng loạt kiểu chữ | `gamekit test` |
| Q2 | Cảnh báo GDScript khi chạy test (biến che, giá trị trả về bỏ qua…) | log test sạch hơn |

## 4. Giao diện phone
| # | Việc | Kiểm tra |
|---|---|---|
| U1 | Vùng chạm ≥ 64 px trên mọi màn phone: test đo mọi Button của các trang phone | test |
| U2 | Tạm dừng / Nhân vật phone so với PC: thông tin nào bị mất (kế hoạch android-ui bước 1) | ảnh ×2 |
| U3 | HUD phone so với PC cùng thời điểm (thanh kinh nghiệm, hồi chiêu, buff, cảnh báo boss) | ảnh ×2 |
| U4 | Credits / màn tải trên phone: cỡ chữ đọc được | ảnh ×2 |

## Nhật ký
- S1: lời từ chối trên phone mất tiếng "ui_deny" khi nút hết bị tắt → `Notice.note(warn)` phát ui_deny (0b… `notice_deny_sound_test`).
- S1: mua hàng bằng vàng ở xe hàng phát tiếng "chest" → "buy" (`event_buy_sound_test`).
- Người dùng chen: Lôi tiễn bậc II–V chỉ khác hào quang → vẽ lại từng bậc (tia sét trời, nhánh, vòng điện, mây giông), giữ vùng trúng.
  70 sprite chiêu khác cũng có bậc II–V do `tierkit2` "mặc áo": chờ người dùng chọn có làm lại không.
- Người dùng chen: dashboard báo giao diện cũ hơn code → chụp lại cả bộ `gamekit ui-shots`.

## R. Repo / tool / skill mã nguồn mở (người dùng 2026-12-08)
Tra 2026-12-08; theo AGENTS.md mỗi tool phải chạy thử nhỏ rồi mới kết luận. Trạng thái: chưa thử = chỉ mới đọc.
| Tool | Dùng vào đâu | Trạng thái |
|---|---|---|
| gdtoolkit (`gdlint`, `gdformat --check`) | đã có `gdlint` trong `tools/free-tools`; `gdformat --check` chưa dùng | thử ở Q1 |
| GDgdtoolkit (addon editor, Godot 4.7+) | chạy gdlint/gdformat trong editor | chưa thử; ít giá trị khi agent chạy CLI |
| Horde (forum Godot: mảng phẳng + lưới đếm + MultiMesh) | quái đông: game đã dùng mảng phẳng (`Enemies`); MultiMesh chỉ đáng thử nếu P1 cho thấy vẽ quái là điểm nóng | chờ P1 |
| htdt/godogen, jame581/godotprompter, wshobson/agents (godot-gdscript-patterns) | skill Claude cho Godot | chưa thử; godogen sinh cả project từ mô tả → trái quy tắc "không dùng công cụ sinh project bằng AI" |
