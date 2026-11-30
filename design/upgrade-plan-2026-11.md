# Kế hoạch nâng cấp (đề xuất 2026-11-30)

Nguồn: đề xuất người dùng dán 2026-11-30 (3 mảng: buildcraft, nhịp độ, UX/cảm giác đánh). Tài liệu này ghi
**kiểm tra với code hiện tại**, rồi **chia giai đoạn**. Chưa làm gì; mỗi giai đoạn bắt đầu khi người dùng chốt.

## 1. Kiểm tra từng đề xuất

| # | Đề xuất | Hiện trạng trong code | Đánh giá |
|---|---|---|---|
| A1 | Keystone đổi cơ chế thay vì burn vs shock/freeze | 57 cây thẻ, 114 keystone; gần như mọi cặp là "+sát thương & trạng thái X" vs "−hồi chiêu & trạng thái Y" (`card_trees.json`) | **Đúng**, đây là điểm yếu lớn nhất của buildcraft. Cần code mới cho từng kiểu biến đổi |
| A2 | Phản ứng trạng thái (Tan chảy, Lan truyền giật) | Có 8 trạng thái (`statuses.json`); shock đã tự nảy khi có đòn kế; Ăn mòn nổ lan khi chết; nội tại Pháp sư +20% lên quái dính trạng thái (`enemies.gd` `vs_status_mul`). Chưa có phản ứng giữa hai trạng thái | **Đúng, chưa có**. "Ướt" chưa tồn tại; dùng Ăn mòn (corrode) thay "Độc/Ướt" |
| A3 | Sát thủ có dòng phụ chí mạng | Dòng phụ của Sát thủ: area, cooldown, magnet, max_hp, move_speed, regen, **không có crit** (`items.json` `equipment`) | **Đúng** |
| A4 | Pháp sư ô thứ 5 | Kiếm sĩ head/chest/feet/weapon/shield, Cung thủ arms/chest/feet/quiver/weapon, Sát thủ arms/chest/feet/head/weapon, **Pháp sư chỉ 4** | **Đúng**, cần ô mới (sách phép / nhẫn): item, sprite đồ, ô trên màn Trang bị |
| B1 | Màn thường 180–240 s, dồn quái 60 s cuối; màn trùm 300 s | Cả 6 file đợt (`waves/stage_001,010,011,020,021,030`) đều 300 s; các ải giữa nội suy | **Thay đổi cân bằng lớn**: ảnh hưởng vàng, kinh nghiệm, mốc cấp 7/14/21, nhiệm vụ. Cần người dùng chốt con số |
| B2 | Đài tế / thương nhân giữa trận | Đã có vòng thử thách (`challenge_ring.gd`), sự kiện vùng (`region_events/`: poison_tide, root_snare, tornado), sự kiện trận (`challenge_events.gd`) | **Hợp lý**, nối vào hệ sự kiện có sẵn; cần thiết kế UI trên web trước |
| C1 | Hitstop 15–25 ms + rung nhẹ khi chí mạng / kết liễu | **Đã có**: hitstop khi chí mạng lên tinh anh / trùm (`run.gd` `_hitstop`, 6C.2) và `screen_shake.gd` | Phần lớn **đã làm**; chỉ còn thêm cho cú kết liễu tinh anh / trùm nếu chưa có |
| C2 | Thanh trượt độ trong của hiệu ứng mình, giữ cảnh báo của quái | Có cài đặt "Hiệu ứng" 3 mức (số lượng hiệu ứng, `Prefs.vfx`), **không có độ trong** | **Đúng, nên làm**: thêm "Độ đậm hiệu ứng" 100/70/50 % cho hiệu ứng của người chơi; telegraph quái không đổi |
| C3 | Thẻ lên cấp hiện tiến độ Cây thẻ | Thẻ lên cấp chưa hiện điểm cây thẻ | **Đúng**, nhỏ |
| C4 | Đặt tên 3 bộ thẻ, đổi bộ ở màn chuẩn bị vào ải | 3 bộ tên cố định "Bộ 1–3"; chỉ đổi ở màn Bộ thẻ | **Đúng**, nhỏ–vừa; màn chi tiết ải cần thiết kế lại trên web |

## 2. Thứ tự đề xuất (mỗi giai đoạn tự kiểm tra và commit được)

1. **G1 · Nhanh, ít rủi ro:** C3 (tiến độ cây thẻ trên thẻ lên cấp), C2 (độ đậm hiệu ứng), C1 phần còn thiếu,
   A3 (crit cho đồ Sát thủ: dữ liệu).
2. **G2 · Phản ứng trạng thái (A2):** Tan chảy (lửa vào quái đóng băng → nổ vùng, gỡ đóng băng), Lan truyền
   (giật vào quái chảy máu / ăn mòn → giật 3 quái gần). Dữ liệu trong `statuses.json` (`reactions`), có test, số
   sát thương phản ứng hiện lên, ghi vào bảng sát thương cuối trận. Tham khảo: Genshin (phản ứng nguyên tố),
   Magicka, Path of Exile (ailment) — ghi nguồn khi làm.
3. **G3 · Keystone đổi cơ chế (A1):** làm mẫu cho 6 chiêu (Cầu lửa, Mưa thiên thạch, Tên nhanh, Tên xuyên, Chém
   kiếm, Lốc xoáy) với các kiểu biến đổi dùng lại được: tách đạn hình quạt, gộp thành một đòn lớn + vùng,
   nảy mục tiêu, tăng tốc khi đứng yên, hút máu / giáp ảo khi trúng nhiều quái. Người dùng chơi thử rồi mới
   nhân ra 57 cây.
4. **G4 · Ô thứ 5 cho Pháp sư (A4):** loại ô, 5 món theo độ hiếm, sprite đồ trong Sprite Lab, màn Trang bị.
5. **G5 · Đặt tên bộ thẻ + đổi bộ ở chi tiết ải (C4):** thiết kế trên design-web trước.
6. **G6 · Đài tế / thương nhân (B2):** thiết kế trên web, rồi nối vào sự kiện trận.
7. **G7 · Nhịp độ màn (B1):** chỉ làm sau khi chốt số; chạy trận demo đo vàng / cấp / thời gian trước và sau.

## 3. Cần người dùng chốt

- B1: màn thường bao nhiêu giây (180 / 210 / 240)? Phần thưởng (vàng, đá) giữ nguyên hay giảm theo thời gian?
- A4: ô thứ 5 của Pháp sư là "Sách phép" hay "Nhẫn"?
- A1: đồng ý làm mẫu 6 chiêu trước rồi mới nhân ra không?
- Thứ tự G1 → G7 có cần đổi không?
