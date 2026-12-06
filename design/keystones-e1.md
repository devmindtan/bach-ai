# Thẻ khoá riêng cho chiêu bậc cao (kế hoạch E1, 2026-12-06): CHỜ DUYỆT

## Vấn đề
56/56 cây thẻ cùng khung 8 nút; hai thẻ khoá cuối gần như luôn lấy từ 5 mẫu dùng chung:
Gộp lớn (`count_set`), Hút máu (`leech`), Đà săn (`kill_cd`), Tách ba / Nảy đạn, Tĩnh tâm (`still_cd`).
Ở chiêu Sử thi / Huyền thoại, người chơi đã đầu tư nhiều nhất mà thẻ khoá lại giống chiêu Thường.

## Tham khảo
- **Vampire Survivors: tiến hoá vũ khí**: học: bậc cuối đổi hẳn cách vũ khí hoạt động (Whip → Bloody Tear hút máu, King
  Bible → Unholy Vespers không tắt); tránh: chỉ cộng số; quyết định: thẻ khoá bậc cao đổi **hành vi**, không chỉ cộng %.
- **Path of Exile: keystone**: học: mỗi keystone có lợi + hại rõ ràng (Elemental Overload, Point Blank); tránh: keystone
  chỉ có lợi; quyết định: mỗi thẻ khoá mới có một cái giá ghi rõ trong mô tả.

## Quy tắc
- Giữ khung 8 nút và **một** thẻ khoá dùng chung (người chơi quen); thay thẻ khoá **thứ hai** bằng cơ chế riêng của chiêu.
- Chiêu Thường / Hiếm giữ nguyên.
- Mỗi cơ chế mới là một `mods` mới trong `card_trees.json`, đọc trong code chiêu đó, có test riêng.

## Danh sách đề xuất (25 chiêu Sử thi / Huyền thoại)

| Chiêu | Lớp | Thẻ khoá bỏ | Thẻ khoá mới | Cơ chế | Cái giá |
|---|---|---|---|---|---|
| Lốc xoáy | Kiếm sĩ | Hút máu | **Mắt bão** | lốc hút quái vào tâm | sát thương −20% |
| Dậm đất | Kiếm sĩ | Hút máu | **Dư chấn** | sau 0,6 s dậm lần hai 50% | hồi chiêu +20% |
| Cột thánh quang | Kiếm sĩ | Hút máu | **Thánh địa** | cột để lại vùng hồi máu 3 s | số cột −1 |
| Phán quyết | Kiếm sĩ | Hút máu | **Tử hình** | quái dưới 15% máu chết ngay | sát thương −15% |
| Địa chấn | Kiếm sĩ | Hút máu | **Đứt gãy** | vết nứt lan theo hướng chạy | vùng −25% |
| Kiếm mặt trời | Kiếm sĩ | Hút máu | **Nhật thực** | tia xoay quanh người 1 vòng | hồi chiêu +30% |
| Búa thần | Kiếm sĩ | Hút máu | **Sấm truyền** | búa rơi nảy sang 2 quái gần | sát thương mỗi lần −30% |
| Băng nổ | Pháp sư | Đà săn | **Vỡ băng** | quái bị đóng băng chết thì nổ băng | hồi chiêu +15% |
| Giáo sấm | Pháp sư | Nảy đạn | **Cột thu lôi** | giáo cắm đất, phóng sét 3 s | số giáo −1 |
| Mưa thiên thạch | Pháp sư | Tách ba | **Sao chổi** | thiên thạch lăn thành vệt | rơi chậm hơn 0,3 s |
| Tường lửa | Pháp sư | Đà săn | **Vòng lửa** | tường thành vòng quanh người | thời gian −30% |
| Hố đen | Pháp sư | Đà săn | **Siêu tân tinh** | hố đen tan thì nổ theo số quái hút | hút yếu hơn |
| Cầu hư không | Pháp sư | Nảy đạn | **Kép hư** | cầu tách đôi khi chạm tường/hết tầm | sát thương −25% |
| Bão tuyết | Pháp sư | Đà săn | **Mắt bão tuyết** | bão đi theo người | vùng −30% |
| Bão sét | Pháp sư | Đà săn | **Siêu dẫn** | sét ưu tiên quái đang ướt/đóng băng, x2 | đánh ngẫu nhiên khi không có |
| Mìn nổ | Cung thủ | Đất cháy | **Mìn dây** | mìn nổ dây chuyền mìn trong 80 px | số mìn tối đa −1 |
| Lôi tiễn | Cung thủ | Đà săn | **Giông** | mỗi tên trúng tích điện; 5 điện = sét lớn | sát thương tên −15% |
| Mưa tên | Cung thủ | Đà săn | **Bắn bọc** | mưa tên rơi thành vòng quanh người | vùng mỗi đợt −20% |
| Chim ưng | Cung thủ | Đà săn | **Đàn ưng** | thêm 1 chim, chim săn tinh anh trước | sát thương mỗi chim −20% |
| Liên trảm | Sát thủ | Hút máu | **Ảnh sát** | mỗi nhát để lại bóng chém lại sau 0,5 s | hồi chiêu +20% |
| Ấn tử | Sát thủ | Hút máu | **Lây ấn** | quái mang ấn chết thì ấn nhảy sang quái gần | thời gian ấn −30% |
| Quạ bóng | Sát thủ | Hút máu | **Quạ đêm** | quạ ở lại lượn quanh người 4 s | số quạ −1 |
| Lốc dao | Sát thủ | Hút máu | **Dao bay** | khi hết vòng, dao bắn ra ngoài | thời gian vòng −30% |
| Ám kích | Sát thủ | Hút máu | **Bóng đôi** | dịch chuyển về chỗ cũ sau đòn | sát thương −10% |
| Độc vụ | Sát thủ | Hút máu | **Mây độc trôi** | mây trôi theo quái đông nhất | vùng −20% |

Hút máu vẫn còn ở các chiêu Thường / Hiếm của Kiếm sĩ và Sát thủ.

## Làm thế nào
Mỗi dòng một commit (mod mới + test + ảnh). Thứ tự: theo lớp, Kiếm sĩ → Pháp sư → Cung thủ → Sát thủ.
