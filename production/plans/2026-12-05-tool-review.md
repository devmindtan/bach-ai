# Kế hoạch 2026-12-05: đánh giá bằng công cụ mới (gamekit 1.33.0)

Đo bằng `gamekit perf` (ms/khung trên Xvfb/CPU của laptop: chỉ so trước/sau trên cùng máy), `gamekit ui-diff`
(so `production/ui` với ảnh đã commit) và `gdlint` (đã có `gdlintrc`: dòng 140 ký tự).

## Đã làm (agent đánh giá)

| Việc | Commit | Kết quả |
|---|---|---|
| Màn tiêu đề: phần đứng yên vẽ một lần | `c43c624b` | 48,6 → 33,0 ms/khung |
| Đốm lửa màn tiêu đề cố định seed khi chụp | `b3e622b8` | `ui-diff` không còn báo nhiễu |
| Sảnh: chỉ vẽ lại nhân vật mỗi khung | `f8ee8d9f` | 28,4 → 19,0 ms/khung |
| `gdlintrc` của dự án | `7012cc40` | 2.048 → 137 cảnh báo |

## Task cho agent làm game (mỗi dòng một commit, theo thứ tự)

| # | Việc | Số đo / chỗ | Cách làm | Kiểm |
|---|---|---|---|---|
| T1 | Trận pháp sư nhiều chiêu chậm dần | `gamekit perf bach-ai res://src/run/run.tscn 600,1200,1800 -- --class=mage --demo --god --seed=1 --sim-steps=8 --monster-hp=8 --skills=arcane_bolt:5,fireball:3,frost_nova:3,lightning:3,thunder_javelin:3,meteor:4`: avg 24 → 35 ms, p95 31 → 47 ms, `process_ms` 40–92 | tìm bước nặng trong `run.gd` (bấm giờ từng `_step_*` bằng `Time.get_ticks_usec`, in `GK:`), sửa đúng bước đó; không tối ưu đoán | cùng lệnh perf trước/sau, ghi số vào commit; `gamekit test` |
| T2 | `stage_select.detail_timeline` nhận `region_events`, `n`, `min_stage`, `cfg_events` mà không dùng (gdlint `unused-argument`, dòng 883) | chú thích hàm nói dòng thời gian có sự kiện của vùng; từ `48dee671` sự kiện bốc ngẫu nhiên mỗi trận | hỏi người dùng: trang chi tiết ải còn hiện sự kiện không? Có → hiện "sự kiện có thể gặp"; không → bỏ tham số và sửa chú thích | test `stage_select` + ảnh `01f2-stage-detail` |
| T3 | Bộ ảnh `production/ui` cũ so với code | đã gặp 00a và 5 ảnh sảnh chụp trước `7e18bd72` | một lần `gamekit ui-shots bach-ai` cả bộ (lúc máy rảnh), đọc từng dòng `diff` của `ui-diff`, mở ảnh đỏ trong `builds/ui-diff/` ×2; đổi không chủ ý thì sửa, đúng thì commit | `ui-diff: 0` sau commit |
| T4 | Màn front khác vẽ lại cả màn mỗi khung | `queue_redraw()` trong `_process` của `loading.gd`, `skill_sim.gd`, `equipment.gd` (`_m_pic`), `missions.gd` | `gamekit perf` từng màn; màn > 20 ms thì tách phần động sang node con như `title.gd` / `lobby.gd` | perf trước/sau + `ui-diff` không đổi pixel |
| T5 | E5 của kế hoạch 12-05 (đo FPS ải đông quái) | | dùng `gamekit perf` thay `--bench` đoán; ghi số chuẩn vào `production/qa/perf-baseline.md` để lần sau so | |

Tuỳ chọn, chỉ làm khi người dùng muốn: rút 105 dòng > 140 ký tự; tách 5 file > 1.000 dòng (đi cùng E4).

## Kết quả (2026-12-05, cùng ngày)

| # | Trạng thái |
|---|---|
| T1 | **Không cần sửa.** Số 24 → 35 ms là do `--sim-steps=8`; tách ra: 1 bước mô phỏng 1,4 ms ở 57 quái, `_draw` 2 ms. `gamekit perf` giờ cảnh báo khi có `--sim-steps` (gamekit 1.33.1) |
| T2 | **Chờ người dùng.** Từ `48dee671` trang chi tiết ải không còn nhắc sự kiện nào (chú thích nói "trang liệt kê danh sách sự kiện" nhưng code không làm). Hỏi: thêm dòng "Sự kiện có thể gặp: …" theo vùng không? |
| T3 | Xong: `ui-shots` cả bộ, soát 44 vùng đổi, commit 43 ảnh (bỏ 05b vì chụp lúc `settings_panel.gd` đang sửa dở); mẹo màn tải cố định khi chụp |
| T4 | **Không cần sửa:** loading 6 ms, missions 14, equipment 15, skill tree 18 (< 20 ms) |
| T5 | Xong: `production/qa/perf-baseline.md`; `gamekit perf` in tải máy (1.33.2) |
