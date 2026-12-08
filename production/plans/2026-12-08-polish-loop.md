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
