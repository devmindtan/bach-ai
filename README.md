# Bách Ải

> Survivors-like nhập vai: chọn class, vượt 100 ải sinh tồn giữa biển quái; mỗi lượt chọn nâng cấp 1/3 theo class,
> sức mạnh lâu dài đến từ cây kỹ năng, trang bị và gacha. Tên tạm.
>
> Thiết kế: [design/game-brief.md](design/game-brief.md) · Kế hoạch theo đợt: [production/roadmap.md](production/roadmap.md) ·
> Quái vật: [design/monsters.md](design/monsters.md)
>
> **Trạng thái:** đợt 0 (nền móng). Chưa có gameplay.

## Chơi

Game mở vào **sảnh chờ** (kiếm sĩ, chỉ số, ải 1); Enter hoặc nút "Bắt đầu" để vào ải.

| Phím | Tác dụng |
|---|---|
| WASD / mũi tên / cần trái | di chuyển (kiếm tự chém quái gần nhất) |
| chuột / 1–3 | chọn nâng cấp khi lên cấp |
| Esc | tạm dừng (Tiếp tục / Chơi lại / Về sảnh) |
| R / Enter | chơi lại khi thắng hoặc thua |

HUD: ngôi sao = cấp, tim = máu, đồng hồ = thời gian, đầu lâu = số quái đã hạ, đồng vàng = vàng.

```bash
gamekit run          # hoặc: make run
```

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

Trên điện thoại khung 1280×720 được phóng vừa màn (viền đen nếu tỉ lệ khác); chạm để hiện cần điều khiển ảo.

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
