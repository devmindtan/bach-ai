# Thêm chiêu cho các lớp

Người dùng 2026-11-29: "Thiết kế thêm chiêu cho các class đi hiện đang khá thiếu chiêu để chọn".

## Hiện trạng

| Lớp | Chiêu | Ghi chú |
|---|---|---|
| Kiếm sĩ | 10 | 6 vật lý cận chiến, 2 ánh sáng |
| Pháp sư | 10 | lửa, băng, sét, hư không |
| Cung thủ | 10 | nhiều đạn bay (projectile) |
| Sát thủ | 7 | ít nhất; chưa có triệu hồi, chưa có bẫy |

Lướt tính trong số trên (chung 4 lớp). Kiểu ra chiêu đã có trong code: projectile, random, nearest, self, crowd,
wave, orbit, trap, pet, mark, active.

## Tham khảo

- **Vampire Survivors**: 58 vũ khí thường (tính cả DLC, chưa tính tiến hoá) cho mọi nhân vật dùng chung
  ([Gamerant](https://gamerant.com/vampire-survivors-best-weapons-ranked/)). Học: kho lớn, mỗi lượt chọn ít trùng.
  Tránh: nhiều vũ khí chỉ khác số liệu.
- **HoloCure**: 94 vũ khí tính cả collab; collab ghép từ hai vũ khí đã max
  ([wiki](https://holocure.wiki.gg/wiki/Weapon), [Collab](https://holocure.wiki.gg/wiki/Collab)). Học: mỗi vũ khí một
  hành vi khác hẳn (bay, xoay, rơi, đặt). Tránh: chưa cần hệ ghép ở bước này.
- Quyết định: mỗi lớp lên **15 chiêu** (sát thủ +8, ba lớp kia +5). Mỗi chiêu mới phải khác chiêu cũ của lớp
  đó ở **hành vi** (hình dạng vùng, cách bay, điều khiển quái), không chỉ ở số. Dùng lại kiểu ra chiêu đã có
  để ít rủi ro; chiêu cần kiểu mới được đánh dấu ★.

## Đề xuất

### Kiếm sĩ (+5)

| Chiêu | Độ hiếm | Hệ | Kiểu | Làm gì |
|---|---|---|---|---|
| Thương đâm | Thường | vật lý | wave | đâm một đường thẳng dài, xuyên quái; cấp 3 đẩy lùi |
| Khiên xoay | Hiếm | vật lý | orbit | khiên bay quanh người, đẩy lùi quái chạm vào |
| Tiếng hét chiến | Hiếm | vật lý | self | sóng âm đẩy lùi và choáng quái gần |
| Kiếm bay | Sử thi | vật lý | projectile | 3 thanh kiếm tự bay tìm quái, xuyên 2 con |
| Phán quyết | Huyền thoại | ánh sáng | crowd | kiếm sáng cắm xuống chỗ đông, 1 giây sau nổ lớn |

### Pháp sư (+5)

| Chiêu | Độ hiếm | Hệ | Kiểu | Làm gì |
|---|---|---|---|---|
| Gai băng | Thường | băng | wave | hàng gai băng mọc thẳng về phía quái, làm chậm |
| Cầu phép xoay | Hiếm | phép | orbit | 3 quả cầu xoay quanh người |
| Xích sét | Hiếm | sét | projectile | tia sét nảy qua 4 quái gần nhau |
| Tường lửa | Sử thi | lửa | nearest + vùng cháy | tường lửa dựng ở quái gần nhất, để lại đất cháy |
| Hố đen | Huyền thoại | hư không | crowd + vùng pull | hút quái vào tâm gần 1 giây rồi sụp (dùng vùng pull đã có; trùm không bị hút) |

### Cung thủ (+5)

| Chiêu | Độ hiếm | Hệ | Kiểu | Làm gì |
|---|---|---|---|---|
| Tên xuyên | Thường | vật lý | wave | mũi tên dài bay xuyên cả hàng quái |
| Tên quạt | Hiếm | vật lý | projectile | 5 mũi xoè hình quạt về phía trước |
| Tên băng | Hiếm | băng | projectile | trúng thì làm chậm; cấp 3 đóng băng ngắn |
| Mìn nổ | Sử thi | lửa | trap | mìn chôn chờ quái, nổ vùng và gây bỏng |
| Lôi tiễn | Huyền thoại | sét | random | tên rơi từ trời kéo theo sét, giật điện (tên Tên sấm đã là thẻ đặc biệt) |

### Sát thủ (+8)

| Chiêu | Độ hiếm | Hệ | Kiểu | Làm gì |
|---|---|---|---|---|
| Phi tiêu | Thường | vật lý | projectile | phi tiêu bay xa, xuyên 1 quái |
| Dao độc | Thường | bóng tối | projectile | dao gây độc theo thời gian |
| Bom nổ | Hiếm | lửa | crowd | ném bom vào chỗ đông |
| Dây thép | Hiếm | vật lý | trap | căng dây giữa hai điểm, cắt quái đi qua |
| Liên trảm | Sử thi | vật lý | nearest | 5 nhát chém liên tiếp quanh quái gần nhất |
| Lốc phi tiêu | Sử thi | vật lý | orbit | phi tiêu xoay rồi văng ra xa dần |
| Ấn tử | Sử thi | bóng tối | random (báo trước) | ấn nguyền dưới quái ngẫu nhiên, gần 1 giây sau bùng lên (Ăn mòn đã có cơ chế nổ lan) |
| Quạ bóng | Huyền thoại | bóng tối | pet | quạ bóng bay theo, lao vào quái nhiều máu nhất (tên Phân thân đã là thẻ chỉ số) |

## Đã làm (2026-11-29)

Cả 23 chiêu, 4 giai đoạn (Sát thủ → Kiếm sĩ → Pháp sư → Cung thủ); mỗi lớp 15 chiêu. Mỗi chiêu: dữ liệu, hiệu ứng
Sprite Lab 5 bậc (`sprite-lab/families/<lớp>-kit2.py`, `lib/tierkit2.py`), icon vector, tiếng ra chiêu, ảnh trong
`production/qa/evidence/skills-<lớp>/`. Trận demo in tỉ lệ sát thương: chiêu nào cũng gây sát thương.
Cần cân bằng sau (tỉ lệ thấp trong trận demo): Mìn nổ 1%, Tiếng hét chiến 3%, Lốc phi tiêu 4%, Cầu phép xoay 4%.

## Mỗi chiêu cần

Dữ liệu (`upgrades_<lớp>.json`: thẻ + `skills.<id>`), hiệu ứng pixel làm trong Sprite Lab (theo cấp như chiêu cũ),
icon vector game-icons.net (`card_icons.json` skills), code ra chiêu nếu kiểu đó chưa đủ tham số, test, ảnh chụp.
Làm từng lớp một, mỗi chiêu một commit.
