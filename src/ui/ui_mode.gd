class_name UiMode
extends RefCounted
## Which interface the game shows: the phone one (bigger HUD and text, closer camera, no key hints) or the PC one.
## User 2026-12-05: "cần thiết kế lại bộ giao diện phù hợp hơn với mobile … gameplay cũng cần gần hơn"; PC kept as is.
## Sizes: assets/data/run_config.json "mobile"; design: design-web/games/bach-ai/specs/mobile.md (direction 1, Thanh đáy).
##
## Example:
##   if UiMode.mobile(): camera.zoom = Vector2.ONE * UiMode.camera_zoom()


## True on a phone, or with --mobile-ui (shots and tests of the phone interface on a desktop).
static func mobile() -> bool:
	return mobile_for(OS.has_feature("mobile"), OS.get_cmdline_user_args())


## The rule behind [method mobile], with its inputs passed in (testable).
static func mobile_for(is_phone: bool, args: Array) -> bool:
	return is_phone or args.has("--mobile-ui")


static func _cfg() -> Dictionary:
	return GameData.load_json("res://assets/data/run_config.json").get("mobile", {})


## How much closer the run camera is on a phone (1.0 on PC).
static func camera_zoom() -> float:
	return float(_cfg().get("camera_zoom", 1.0)) if mobile() else 1.0


## How much bigger the in-run HUD is drawn on a phone (1.0 on PC).
## How much bigger the run's panels (level-up, pause, end) draw on a phone.
static func panel_scale() -> float:
	return float(_cfg().get("panel_scale", 1.0)) if mobile() else 1.0


static func hud_scale() -> float:
	return float(_cfg().get("hud_scale", 1.0)) if mobile() else 1.0


static var _key_re: RegEx
static var _line_re: RegEx


## [param text] without key hints when [param phone] (user 2026-12-05: "không hướng dẫn phím ... vì có phím đâu"):
## " (Esc)", " (Enter)", " (Tab)", " (C)" go; a line made of key hints ("↑ ↓ chọn · Enter nhận · Esc về sổ",
## "D / Esc đóng") becomes "". PC text is unchanged.
static func strip_keys(text: String, phone := mobile()) -> String:
	if not phone or text == "":
		return text
	if _key_re == null:
		_key_re = RegEx.create_from_string("\\s*\\((?:Esc|Enter|Tab|Space|[A-Z]|[A-Z] / [A-Z]|LB|RB|Start|Select)\\)")
		_line_re = RegEx.create_from_string("(?:← →|↑ ↓|←↑↓→|\\bEsc\\b|\\bEnter\\b|\\bTab\\b|^[A-Z] / )")
	var out := _key_re.sub(text, "", true)
	if _line_re.search(out) != null:
		return ""
	return out
