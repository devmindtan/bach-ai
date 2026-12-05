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
static func hud_scale() -> float:
	return float(_cfg().get("hud_scale", 1.0)) if mobile() else 1.0
