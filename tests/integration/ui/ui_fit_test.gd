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
