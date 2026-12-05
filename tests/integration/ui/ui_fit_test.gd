extends RefCounted
## Plan B2 (2026-12-03): layout checks on the real screens, after they have laid out (the runner awaits these).
## Twice this week text overflowed and only screenshots caught it: the Bách khoa stamps widened the page (Ma Trơi,
## four stamps) and a long card text ran the Bộ thẻ links into the "Dùng bộ này" seal (Khiên chấn).

var failures: Array[String] = []
var tree: SceneTree   # set by the runner


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func test_album_page_keeps_its_width_with_four_stamps() -> void:
	var album: Node = (load("res://src/front/album.tscn") as PackedScene).instantiate()
	tree.root.add_child(album)
	await _frames(2)
	album._all = true
	album._sel = 5   # Ma Trơi: yếu Ánh sáng, yếu Phép, kháng Vật lý, kháng Bóng tối
	album._rebuild()
	await _frames(3)
	var w: float = album._right.size.x
	if w > album.RIGHT_PAGE.size.x + 1.0:
		failures.append("the right page column is %.0f px wide, the page is %.0f" % [w, album.RIGHT_PAGE.size.x])
	album.queue_free()
	await _frames(1)


func test_deck_long_card_text_stays_above_the_seal() -> void:
	var deck: Node = (load("res://src/front/deck.tscn") as PackedScene).instantiate()
	tree.root.add_child(deck)
	await _frames(2)
	deck._view = "shield_orbit"
	deck._rebuild()
	await _frames(10)   # the text shrinks a size per frame until it fits
	if deck.overlaps_seal():
		failures.append("the Bộ thẻ column reaches the Dùng bộ này seal with Khiên chấn's text")
	deck.queue_free()
	await _frames(1)


## A1 (2026-12-03): adding Cỡ số made the in-run settings column taller than the screen (its frame ran off the top
## and bottom). The column plus the panel's frame margins must fit 720 px.
func test_in_run_settings_fit_the_screen() -> void:
	var col: VBoxContainer = SettingsPanel.build(func() -> void: pass)
	tree.root.add_child(col)
	await _frames(2)
	var h := col.get_combined_minimum_size().y
	var frame := 2.0 * 26.0   # the pause panel's padding above and below the column
	if h + frame > 720.0:
		failures.append("the in-run settings column is %.0f px tall (+%.0f frame), the screen is 720" % [h, frame])
	col.queue_free()
	await _frames(1)


## User 2026-12-03 ("bị đè"): the worn tick sits 6 px above a bag cell and the bag's scroll clipped it on the first
## row. The bag grid must sit inside the scroll with at least that much room above and to the left.
func test_equipment_bag_keeps_room_for_the_first_row_badges() -> void:
	var eq: Node = (load("res://src/front/equipment.tscn") as PackedScene).instantiate()
	tree.root.add_child(eq)
	await _frames(3)
	var found := false
	for sc: Node in eq.find_children("*", "ScrollContainer", true, false):
		var grid: Array = sc.find_children("*", "GridContainer", true, false)
		if grid.is_empty():
			continue
		found = true
		var g: Control = grid[0]
		var top := g.global_position.y - (sc as Control).global_position.y
		var left := g.global_position.x - (sc as Control).global_position.x
		if top < 6.0 or left < 4.0:
			failures.append("the bag grid starts %.0f px below / %.0f px right of its scroll; the worn tick sticks out 6 / 4 px" % [top, left])
	if not found:
		failures.append("no bag grid found on the equipment screen")
	eq.queue_free()
	await _frames(1)


## U3 (plan 2026-12-03-player-feedback): every menu screen, laid out at 1280 x 720, keeps each visible text and
## button inside the screen (a long name or an extra row ran a frame off the edge three times this week).
const SCREENS := ["res://src/front/album.tscn", "res://src/front/card_tree.tscn", "res://src/front/characters.tscn",
	"res://src/front/deck.tscn", "res://src/front/equipment.tscn", "res://src/front/gacha.tscn",
	"res://src/front/missions.tscn", "res://src/front/skill_tree.tscn", "res://src/front/stage_select.tscn",
	"res://src/lobby/lobby.tscn"]


func test_every_screen_keeps_its_text_on_screen() -> void:
	var view := Rect2(Vector2(-1, -1), Vector2(1282, 722))
	for path: String in SCREENS:
		var s: Node = (load(path) as PackedScene).instantiate()
		tree.root.add_child(s)
		await _frames(3)
		for c: Node in s.find_children("*", "", true, false):
			if not (c is Label or c is Button or c is RichTextLabel) or not (c as Control).is_visible_in_tree():
				continue
			var r := _screen_rect(c as Control)   # rotated tabs (album / stage bookmarks) count as drawn
			if r.size.x <= 0.0 or _scrolled(c as Control):
				continue
			if not view.encloses(r):
				failures.append("%s: %s '%s' at %s runs off the 1280x720 screen" % [path.get_file(), c.get_class(), _text(c), r])
		s.queue_free()
		await _frames(1)


## Inside a ScrollContainer: off-screen there is fine (it scrolls).
func _scrolled(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _text(c: Node) -> String:
	return String(c.get("text")).left(24) if c.get("text") != null else ""


## [param c]'s box as drawn on screen (its global transform applied, so a rotated label is measured upright).
func _screen_rect(c: Control) -> Rect2:
	var xf := c.get_global_transform()
	var s := c.size
	var pts := [xf * Vector2.ZERO, xf * Vector2(s.x, 0), xf * Vector2(0, s.y), xf * s]
	var r := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		r = r.expand(p)
	return r


## User 2026-12-05: "Kinh nghiệm", "Cách đánh" lost their feet (g, y, the dot under ệ): clip_text cut them at the
## label's box. Long names are trimmed with … by the overrun setting alone.
func test_album_ledger_labels_keep_their_descenders() -> void:
	var album: Node = (load("res://src/front/album.tscn") as PackedScene).instantiate()
	tree.root.add_child(album)
	await tree.process_frame
	album._all = true
	album._sel = 0
	album._rebuild()
	await tree.process_frame
	for l: Node in album.find_children("*", "Label", true, false):
		if (l as Label).clip_text and not (l as Label).text.begins_with("·"):   # the dot leader is meant to clip
			failures.append("'%s' clips its text (descenders cut)" % (l as Label).text)
	album.queue_free()
