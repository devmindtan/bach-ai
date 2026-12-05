extends RefCounted
## User 2026-12-05: "khi vào trang ải cần trỏ ngay màn mới nhất": the stage page opens on the newest open stage,
## not on the last one played.

const StageSelect := preload("res://src/front/stage_select.gd")

var failures: Array[String] = []


func test_opens_on_the_newest_open_stage() -> void:
	for c in [[3, 12, 12], [12, 12, 12], [1, 1, 1], [0, 5, 5]]:   # [last played, unlocked, expected]
		var got := StageSelect.entry_stage(int(c[0]), int(c[1]))
		if got != int(c[2]):
			failures.append("last %d, unlocked %d → %d, want %d" % [c[0], c[1], got, c[2]])
