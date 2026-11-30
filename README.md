# Bách Ải

> Game sinh tồn kiểu "survivors" nhập vai, pixel art 2D: chọn một trong 4 lớp nhân vật, vượt 30 ải qua 3 vùng đất giữa
> biển quái. Trong trận, chiêu tự đánh; mỗi lần lên cấp chọn 1 trong 3 thẻ. Ngoài trận, nhân vật mạnh dần nhờ trang
> bị, cây thẻ và quay đồ.
>
> **Trạng thái:** bản demo đầu tiên **v0.7.1** (2026-11-30). Ghi chú phát hành: [docs/releases/v0.7.1-demo.md](docs/releases/v0.7.1-demo.md).
> Thiết kế: [design/game-brief.md](design/game-brief.md).

## Tải và chơi

| Nền tảng | Cách chạy |
|---|---|
| Android (7.0 trở lên, arm64) | cài `bach-ai-0.7.1.apk` (bản chơi thử, cần cho phép "cài ứng dụng không rõ nguồn") |
| Web | mở `index.html` trong `bach-ai-0.7.1-web.zip` qua một máy chủ web (trình duyệt chặn mở file trực tiếp) |
| Linux / Windows | chạy file trong `bach-ai-0.7.1-linux.zip` / `-windows.zip` |

Mỗi máy có tối đa 4 **cuốn sổ** (nhân vật), mỗi sổ giữ túi đồ, vàng, đá và tiến độ riêng.

## Cách chơi

1. **Chọn sổ và lớp:** Kiếm sĩ, Pháp sư, Cung thủ hoặc Sát thủ.
2. **Lên đường:** chọn ải trên bản đồ (Đồng cỏ, Rừng Âm U, Đầm Lầy Độc; trùm ở ải 10, 20, 30). Mỗi ải 5 phút.
   Ngoài chế độ Thường còn có **Vô tận** và **Thử thách**.
3. **Trong trận:** chỉ cần di chuyển, chiêu tự đánh. Nhặt ngọc kinh nghiệm để lên cấp và chọn thẻ: chiêu mới, nâng
   chiêu, chỉ số. Mốc cấp 10 / 20 / 30 cho **thẻ đặc biệt** riêng của từng lớp. Thỉnh thoảng trên bản đồ xuất hiện
   **Tế đàn** hoặc **Thương nhân**: lại gần và bấm E để xem (trận tạm dừng).
4. **Sau trận:** vàng, đá và đồ rơi dùng để mặc và cường hoá **trang bị**, nâng **cây thẻ** bằng Mảnh thẻ, **quay
   đồ**, làm **nhiệm vụ**; Album ghi lại quái và đồ đã gặp.

| Lớp | Lối chơi | Nội tại | Kiểu chiêu riêng |
|---|---|---|---|
| Kiếm sĩ | cận chiến, lì đòn | Bất khuất: máu dưới 30% thì mạnh và cứng hơn | chém, sóng kiếm, đập quanh người, đánh chỗ quái đông |
| Pháp sư | tầm xa, phép thuật | Cộng hưởng nguyên tố: mạnh hơn lên quái dính trạng thái; phản ứng Tan chảy, Dẫn điện | giáng phép xuống quái ngẫu nhiên, đạn phép |
| Cung thủ | tầm xa, cơ động | Mắt ưng: +30% sát thương lên quái ở xa; đứng yên thì bắn xa hơn | tên bắn, bẫy, chim ưng đồng hành, đánh dấu con mồi |
| Sát thủ | tầm gần, chí mạng | Ám sát: chí mạng cao và đau hơn | lốc dao xoay quanh người, lướt, ám kích |

Mỗi lớp có 15 chiêu và 6 thẻ đặc biệt riêng.

### Điều khiển

| Hành động | Bàn phím | Điện thoại |
|---|---|---|
| di chuyển | WASD / mũi tên | kéo cần điều khiển ảo (hiện ở chỗ chạm) |
| lướt (khi có chiêu Lướt) | Space | nút lướt |
| chọn thẻ khi lên cấp | 1–3 hoặc chuột; R đổi bộ thẻ, X loại thẻ | chạm vào thẻ |
| xem sự kiện trên bản đồ | E | chạm |
| tạm dừng | Esc | nút bánh răng |
| trong sổ / menu | mũi tên + Enter, Esc quay lại | chạm |

Cài đặt (bánh răng): toàn màn hình, tỉ lệ hiển thị, số sát thương, thanh máu quái, rung màn hình, hiệu ứng, nhạc, hiệu
ứng âm thanh, cần điều khiển (trên điện thoại).

## Phát triển

```bash
gamekit test         # test unit + integration
gamekit shot         # chạy game và lưu ảnh màn hình vào builds/shots/
gamekit sprites      # nhân vật LPC: assets/source/lpc → SpriteFrames
gamekit export       # build Linux + Windows + Web → builds/dist/
```

Mở AI agent (Claude Code, OpenCode, Codex…) **trong thư mục này** để dùng các skill của framework (`/prototype`, `/dev-story`, `/next-step`…); agent nào cũng bắt đầu từ `AGENTS.md`.

## Build cho Android

Bản chơi thử (debug, ký bằng debug keystore của Godot; bản phát hành cần keystore riêng):

```sh
mkdir -p builds/android
limited godot --headless --path . --export-debug "Android" builds/android/bach-ai.apk
# chạy thử trên emulator trước khi đưa điện thoại (phải -gpu host)
~/Android/Sdk/emulator/emulator -avd tta35 -no-window -no-audio -no-boot-anim -gpu host &
~/Android/Sdk/platform-tools/adb install -r builds/android/bach-ai.apk
~/Android/Sdk/platform-tools/adb shell monkey -p com.devmindtan.bachai -c android.intent.category.LAUNCHER 1
~/Android/Sdk/platform-tools/adb exec-out screencap -p > production/qa/evidence/android/shot.png
```

Trên điện thoại khung hình phủ kín màn: trong trận bản đồ giãn hết chiều ngang, các màn sổ nằm giữa; chạm để hiện cần điều khiển ảo.

## Thư mục nào của ai

| Phần | Thuộc về | Ghi chú |
|---|---|---|
| `src/`, `assets/`, `tests/`, `design/`, `production/`, `project.godot`, `export_presets.cfg`, `README.md` | **game này** | sửa thoải mái |
| `addons/gamekit/`, `Makefile` | gamekit (`../../tools/gamekit`) | bản sao, sửa ở tools/gamekit rồi `gamekit install` |
| `.claude/`, `CLAUDE.md`, `project.yaml`, `docs/` | framework Claude Code Game Studios | cấu hình agent; cập nhật theo `UPGRADING.md` của template |
| `AGENTS.md`, `.agents/skills` | gamekit (`gamekit agents-link`) | lối vào cho mọi agent; `.agents/skills` là symlink tới `.claude/skills` |
| `LICENSES/` | giấy phép của mã bên thứ ba | không xóa |

## Credits

Xem [assets/credits/CREDITS.md](assets/credits/CREDITS.md) (nếu game dùng art LPC).
Framework: [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) (MIT, xem `LICENSES/`).
