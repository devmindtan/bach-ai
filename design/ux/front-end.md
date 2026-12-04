# Màn tiêu đề, chọn nhân vật, sảnh chuẩn bị

Người dùng 2026-11-17: sảnh còn nhiều lỗi; cần một màn mở đầu riêng như các game khác, chọn nhân vật ở đó;
thiết kế theo các game cùng loại, không đoán.

## Tham khảo

| Nguồn | Điều lấy |
|---|---|
| Vampire Survivors, [wiki Main menu](https://vampire.survivors.wiki/w/Main_menu) | Luồng: "nhấn để bắt đầu" → menu chính → **Start** → chọn nhân vật → (chọn màn khi đã mở nhiều màn) → vào trận. Menu chính là một cột nút lớn; Options/Quit ở thanh trên. |
| Vampire Survivors, [wiki Character](https://vampire.survivors.wiki/w/Character) (mục Interface) | Màn chọn nhân vật: **lưới nhân vật**; **bảng chỉ số** cạnh lưới; **bảng dưới** có tên, hình, vũ khí khởi đầu, mô tả; bảng phải có tiến độ (ải đã vượt); nút xác nhận vào trận. |
| [Snackbar Games: menus](https://www.snackbar-games.com/features/new-game-truly-great-games-need-intuitive-menus) | **Tiếp tục** đặt trên **Chơi mới**: người chơi bấm "Tiếp tục" gần như mọi lần. |
| [Apple WWDC 2017 · 811](https://developer-rno.apple.com/videos/play/wwdc2017/811/), [ORK start menu](https://orkframework.com/guide/documentation/ui-system/start-menu) | Nút chơi là thứ nổi bật nhất; menu 3–5 mục; ẩn "Tiếp tục" khi chưa có save. |
| [Phân tích màn chọn nhân vật (Hades)](https://docs.google.com/presentation/d/1jsvllj2sBSOSasFaSqI4e9R211R_tVyEhe_RB9Kx0zU/htmlpresent) | Thấy **mọi** nhân vật cùng lúc, mỗi nhân vật có nét nhận diện riêng (hình, màu). |
| [Roblox devforum: save slot UI](https://devforum.roblox.com/t/having-trouble-with-a-save-slot-ui-feedback-needed/413770) | Ô save phải cho biết lần chơi trước (hình nhân vật, tiến độ) để nhận ra ngay. |


**Icon cho nút sảnh (2026-11-20).** Tham khảo: [hướng dẫn thanh điều hướng có icon](https://blog.appmysite.com/bottom-navigation-bar-in-mobile-apps-heres-all-you-need-to-know/)
(mỗi mục chính một icon dễ nhận, 3–5 mục quan trọng nhất dễ với tới), [Zach Gage's three reads](https://rymdkraftverk.itch.io/tails/devlog/86052/applying-zach-gages-three-reads-to-our-ui)
(đọc được bằng hình trước, chữ sau). Học: icon riêng cho từng nút. Tránh: icon trùng icon chỉ số, chữ nhỏ. Quyết định:
bộ `card-icons` `nav_*` (24 px). Hàng nút trên **chỉ icon** (×2, 64×56), tên và mô tả trong tooltip, Nhiệm vụ có huy hiệu đỏ đếm thưởng chờ nhận (người dùng 2026-11-20); ba nút dưới icon ×2 + chữ; hàng trên căn phải theo độ rộng thật.

## Luồng

```text
Mở game → Màn tiêu đề ──Tiếp tục──────────────→ Sảnh chuẩn bị (nhân vật chơi lần trước)
                      └─Chọn nhân vật → Màn chọn nhân vật ──Chơi──→ Sảnh chuẩn bị
Sảnh chuẩn bị ──Trang bị──→ Màn trang bị (design/ux/equipment.md)
              └─Chọn ải ▶─→ Màn chọn ải / chế độ (design/ux/stage-select.md) ──Bắt đầu──→ Trận → Kết quả → Sảnh
                                           └─ + Tạo nhân vật (chọn class, đặt tên)
```

- Mọi lượt chơi đều thuộc một nhân vật (slot). Sảnh không còn chế độ "không slot" và không đổi class.
- Esc ở mỗi màn quay về màn trước: chọn nhân vật → tiêu đề; sảnh → chọn nhân vật.

## Màn tiêu đề (`src/front/title.tscn`, là màn chạy đầu tiên)

Thiết kế lại 2026-11-26, hướng C "Hoàng hôn trước trận" (người dùng chọn trong Design Lab, sửa theo góp ý: chữ liền nét,
bỏ nhân vật, cổng lớn, cổng xa cắm chân xuống đất; `design-web/games/bach-ai/specs/title.md`). Trời hoàng hôn kẻ dải,
mặt trời thấp, bốn dãy đồi với các cổng ải xa dần, một cổng lớn trên đồi gần in bóng lên mặt trời; tên "BÁCH ẢI" (font
chữ của game) và "VƯỢT TRĂM ẢI" lệch trái trên một vệt tối bầu dục; menu chữ ngang: **Tiếp tục** (dòng phụ "Ải N ·
class"; "Chơi" khi chưa có nhân vật), Chọn nhân vật, Cài đặt, Thoát. ←/→ chọn (gạch chân màu than hồng), Enter.

## Màn chọn nhân vật (`src/front/characters.tscn`)

- Trên: tiêu đề "Chọn nhân vật" bên trái, "Quay lại (Esc)" bên phải.
- Trái (cột 360 px): danh sách nhân vật (tối đa 4) dạng ô: hình nhân vật, tên, class, "Ải n". Ô đang chọn viền
  trắng. Ô cuối "+ Tạo nhân vật" khi còn chỗ. File hỏng: ô đỏ "Không đọc được".
- Phải (bảng lớn), nhân vật đang chọn:
  - hình nhân vật lớn trên bệ, tên, "class · vai trò";
  - tiến độ: ải cao nhất, vàng, đá;
  - 4 ô chỉ số (máu, sát thương, tốc độ, tầm hút) đã tính trang bị;
  - nội tại; trang bị đang mặc (5 ô);
  - dưới cùng: **Chơi ▶** (nút chính), Đổi tên, Xóa (bấm hai lần).
- Khi chọn "+ Tạo nhân vật": bảng phải đổi thành hai **thẻ class** cạnh nhau (hình, tên, vai trò, chỉ số gốc,
  nội tại, chiêu khởi đầu); bấm thẻ để chọn; ô nhập tên; **Tạo nhân vật**. Tạo xong thì nhân vật mới được chọn.

## Sảnh chuẩn bị (`src/lobby/lobby.tscn`)

Thiết kế lại 2026-11-26: người dùng xem 3 hướng trong Design Lab (`design-web/#bach-ai/lobby/1`, đặc tả + tham khảo ở
`design-web/games/bach-ai/specs/lobby.md`) và chọn **B "Sổ hành trình"**. Một cuốn sổ bìa da mở trên bàn gỗ, có dải
đánh dấu trang:

- Trang trái: tên nhân vật, "class · vai trò · đã qua Ải N", chân dung (nhân vật mặc đồ đang mặc), 6 chỉ số kẻ sổ
  (Máu, Sát thương, Giáp, Tốc độ, Chí mạng, Hồi chiêu) + "Xem đủ chỉ số (C) ▸", nội tại và chiêu khởi đầu viết mực
  đỏ, túi đủ 5 nguyên liệu ở chân trang (vàng, đá, Tinh hoa, Mảnh thẻ, Tẩy Tủy Đan).
- C: trang phải thành **Phụ lục: chỉ số** (11 chỉ số, cột Gốc / Trang bị / Cây / Tổng, tính từ PlayerStats.breakdown
  của trang bị + cây kỹ năng; chí mạng cộng nền run_config).
- Hai dải đánh dấu (icon) ở mép sổ: Cài đặt, Tiêu đề (bỏ Đổi nhân vật, người dùng 2026-11-28: đổi nhân vật thì về Tiêu đề; Esc cũng về Tiêu đề); → sang dải, ↑ ↓ giữa dải, ← về Mục lục.
- Trang phải: **Mục lục** (Trang bị, Cây kỹ năng, Bộ thẻ, Quay đồ, Nhiệm vụ, Album; số trang La Mã, dòng chấm dẫn), dòng mô tả chương đang chọn (mục chưa mở ghi "Qua ải N"), con dấu sáp
  **Lên đường ▶** (mục chính, focus sẵn, mở màn chọn ải).
- ↑/↓ đi vòng qua các chương và con dấu, Enter mở, Esc đổi nhân vật.
- Không có nhân vật nào (file bị xoá) → chuyển sang màn chọn nhân vật.

## Tải trận (`src/front/loading.tscn`)

Mới 2026-11-26 (người dùng: "màn hình tải trận nhẹ khi vào trận"; `design-web/games/bach-ai/screen-loading.html`). Màn
chọn ải mở màn này thay vì mở thẳng trận. Màu hoàng hôn phẳng, tên vùng (nhỏ) + "Ải N" / "Trùm · Ải N" / "Vô tận" /
tên thử thách (lớn), một vạch mực đứt nét làm thanh tải với nhân vật (đồ đang mặc) chạy dọc theo, một dòng mẹo. Nạp
`run.tscn` bằng luồng nền (ResourceLoader.load_threaded_request) và mở khi nạp xong, ít nhất 1,2 s. `--loading-hold`:
đứng yên ở giữa thanh (ảnh chụp).

## Kiểm tra

- `gamekit ui-shots`: `00-title`, `00b-characters`, `00c-characters-new`, `01g-lobby-slot`; soi từng vùng ×2.
- `tests/integration/ui/ux_spec_test.gd`: mỗi màn trong `production/ui/screens.json` có `spec` thì file đó tồn tại
  và có mục "Tham khảo" với ít nhất một liên kết; màn của `src/front/` và `src/lobby/` bắt buộc có `spec`.

**Icon sảnh bằng ảnh vector (người dùng 2026-11-21).** Icon pixel 24 px trên nút sảnh trông giả; thay bằng icon SVG của
game-icons.net (CC BY 3.0, ghi công ở `assets/credits/icons-game-icons-net.txt`), màu kem, 36–40 px, lọc mịn
(`UiKit.with_vector_icon`). Icon thẻ trong trận vẫn là pixel art (`card-icons`).

## Ghi công (plan V8, 2026-12-04)

Mở từ menu tiêu đề, mục "Ghi công" (trước "Thoát"). Cảnh hoàng hôn và cổng ải của màn tiêu đề, không có chữ BÁCH ẢI;
chữ tự cuộn lên trong một khung cắt cố định bên trái cổng (70, 70, 640×560), dòng phím ở y 680 ngoài khung nên không
bị đè. ↑ ↓ cuộn nhanh, Esc về tiêu đề. Nội dung: `assets/data/credits.json`; `credits_test` buộc mọi file trong
`assets/credits/` có mục tương ứng. Người dùng chọn hướng "Cuộn trước cổng" trên design-web (screen-credits-roll).

### Tham khảo

Nguồn, điều học và điều tránh: `design-web/games/bach-ai/specs/v8.md` mục "## Tham khảo" (bugnet, "How to design a game's
credits sequence": Credits trình bày để người chơi muốn xem, gắn với cảnh quen của game).
