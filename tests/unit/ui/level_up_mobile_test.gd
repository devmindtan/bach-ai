extends RefCounted
## Plan A3 (user chose design-web mobile-levelup direction 3, 2026-12-05): the phone level-up is wide strips with
## the key change big; the PC cards (11-16 px text, white focus frame) are not shown on a phone.

var failures: Array[String] = []


func test_key_line_is_the_first_change() -> void:
	var l := LevelUpMobile.key_line([["Hồi chiêu", "4.2s", "4.2s"], ["Số lượng", "1", "2"]])
	if l.is_empty() or String(l[0]) != "Số lượng":
		failures.append("key line %s, want Số lượng" % [l])
	if not LevelUpMobile.key_line([]).is_empty():
		failures.append("no lines gives a key line")


func test_first_sentence() -> void:
	var s := LevelUpMobile.first_sentence("Đất nứt ở phía quái gần nhất. Mỗi cấp: +25%.")
	if s != "Đất nứt ở phía quái gần nhất.":
		failures.append("first sentence: %s" % s)


func test_phone_routes_to_the_strips() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	if not src.contains("LevelUpMobile.show("):
		failures.append("show_level_up does not build LevelUpMobile on a phone")


func test_short_milestone() -> void:
	if LevelUpMobile.short_milestone("Bậc II · hình mới") != "Bậc II":
		failures.append("milestone not shortened")


func test_every_run_panel_has_its_phone_route() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	for call in ["LevelUpMobile.show_pause(", "LevelUpMobile.show_character(", "LevelUpMobile.show_choices(self, \"%s:", "LevelUpMobile.show_choices(self, \"Mốc"]:
		if not src.contains(call):
			failures.append("run_panels has no phone route: " + call)


## Android step 0 (E3): the phone level-up rail had Ẩn bảng but no Nhân vật (PC: "Nhân vật (Tab)").
func test_rail_has_character_button() -> void:
	var views: Array = []
	for a: Array in LevelUpMobile.TOP_ACTIONS:
		views.append(String(a[1]))
	if not views.has("character") or not views.has("hidden"):
		failures.append("level-up rail top actions %s lack Nhân vật / Ẩn bảng" % [views])


## Android gaps (design-web mobile-gaps levelup / milestone): the phone shows the card odds and the milestone note.
func test_phone_shows_odds_and_note() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/level_up_mobile.gd")
	if not src.contains("rarity_odds_row("):
		failures.append("the phone level-up has no rarity odds line")
	var panels := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	if not panels.contains('items, "Chỉ có tác dụng trong trận này.")'):
		failures.append("the phone milestone pick has no 'only this run' note")
