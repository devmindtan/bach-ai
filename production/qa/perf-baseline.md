# Số đo hiệu năng chuẩn (gamekit perf)

Đo bằng `gamekit perf` (gamekit ≥ 1.33.2 in kèm tải máy). Xvfb vẽ bằng CPU trên laptop 8 nhân: số này **chỉ để so
trước/sau trên cùng máy**, không phải FPS của người chơi. Máy bận (tải > 4) làm số cao lên tới ~30%: khi so, chạy
bản cũ và bản mới liền nhau, cùng tải. Không dùng `--sim-steps` > 1 để đo (mỗi khung chạy nhiều bước mô phỏng).

## 2026-12-05 (máy bận: tải ≈ 8, có emulator chạy cạnh)

| Cảnh | Lệnh | avg ms | p95 ms | node |
|---|---|---|---|---|
| Tiêu đề | `gamekit perf bach-ai "" 300 -- --force-slots` | 43,8 | 50,9 | 25 |
| Sảnh | `gamekit perf bach-ai res://src/lobby/lobby.tscn 300` | 25,2 | 30,3 | 188 |
| Chọn ải | `gamekit perf bach-ai res://src/front/stage_select.tscn 300 -- --stage-pick=10` | 22,7 | 25,5 | 117 |
| Trận, đầu ải 1 | `gamekit perf bach-ai res://src/run/run.tscn 600 -- --demo --seed=1` | 23,3 | 28,8 | 22 |
| Trận pháp sư 6 chiêu | `gamekit perf bach-ai res://src/run/run.tscn 600 -- --class=mage --demo --god --seed=1 --monster-hp=8 --skills=arcane_bolt:5,fireball:3,frost_nova:3,lightning:3,thunder_javelin:3,meteor:4` | 23,0 | 28,8 | 31 |

Cùng ngày, máy rảnh (tải ≈ 3): tiêu đề 33,0 ms, sảnh 19,0 ms.

Tách mô phỏng / vẽ trong trận (đo tạm trong `run.gd`, đã gỡ): ở 57 quái, một bước mô phỏng 1,4 ms, `_draw` 2 ms; phần
còn lại của khung là Xvfb vẽ bằng CPU.
