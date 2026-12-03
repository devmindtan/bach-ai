# Kế hoạch cải thiện (người dùng 2026-12-03: "lên kế hoạch và thực hiện hết")

Nguồn: đề xuất ngày 2026-12-03 (cân bằng, lối chơi, hình ảnh, giao diện, kỹ thuật, nội dung).
Mỗi việc: làm → `gamekit test` → xem ảnh (nếu người chơi thấy) → commit. Không build/tag khi chưa được yêu cầu.
Việc thiết kế mới (quái, trùm, phản ứng nguyên tố, chiêu mới) phải tham khảo game cùng thể loại và hỏi người dùng
những chỗ có nhiều hướng, theo AGENTS.md.

## A. Cân bằng (làm trước)

| # | Việc | Trạng thái |
|---|---|---|
| A1 | Công cụ đo: cờ `--skill-dps=<id>:<cấp>` chạy một chiêu một mình trên bãi quái cố định, in DPS; script `tools/skill_dps.py` chạy mọi chiêu, ghi `production/balance/skill-dps.md` | |
| A2 | Đọc bảng, đặt dải mục tiêu DPS theo độ hiếm; chỉnh `damage_mul`/hồi chiêu các chiêu lệch dải (Sóng kiếm…) | |
| A3 | Test chặn: mọi chiêu ở cấp 5 nằm trong dải DPS của độ hiếm (đọc bảng đã đo) | |
| A4 | Phân bố độ hiếm mỗi lớp về cùng khung (3 Thường / 4 Hiếm / 4 Sử thi / 3–4 Huyền thoại): agent chọn theo số đo DPS (người dùng 2026-12-03), báo danh sách | |

## B. Kỹ thuật

| # | Việc | Trạng thái |
|---|---|---|
| B1 | Tách `run.gd`: các kiểu ra chiêu mới (beam, lob, rain, wire, pet) ra file riêng `src/run/casts/*.gd` | |
| B2 | Test bố cục UI chạy thật: gamekit hỗ trợ test có chờ khung hình (`await`), kiểm chữ không tràn khung trên các màn Bộ thẻ, Bách khoa, Vượt ải | |

## C. Hình ảnh

| # | Việc | Trạng thái |
|---|---|---|
| C1 | Số sát thương gộp: cùng chiêu trên cùng quái trong 0,25 s cộng dồn thành một số | |
| C2 | Hiệu ứng hạt cho băng (Đóng băng) và độc (Trúng độc) giống lửa | |

## D. Giao diện

| # | Việc | Trạng thái |
|---|---|---|
| D1 | Bộ thẻ: lọc theo độ hiếm (phím) | |

## E. Lối chơi / nội dung (cần người dùng chọn hướng)

| # | Việc | Trạng thái |
|---|---|---|
| E1 | Phản ứng Bỏng + Độc = Nổ khí độc (người dùng chọn) | |
| E2 | Quái khiên trước: chặn đòn phía trước (người dùng chọn) | |
| E3 | Chiêu mới cho Kiếm sĩ | bỏ (người dùng: không thêm) |
| E4 | Biểu đồ sát thương theo thời gian ở màn Vượt ải | |
