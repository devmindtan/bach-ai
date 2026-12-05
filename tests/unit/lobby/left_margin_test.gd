extends RefCounted
## User 2026-12-05: the left page's portrait, notes and purse start under the title ("Nhân vật 1"), not 20 px in.

const Lobby := preload("res://src/lobby/lobby.gd")
var failures: Array[String] = []


func test_portrait_lines_up_with_the_title() -> void:
	var title_x := Lobby.BOOK.position.x + Lobby.PAGE_PAD
	if Lobby.PORTRAIT.position.x != title_x:
		failures.append("portrait x %d, title x %d" % [Lobby.PORTRAIT.position.x, title_x])
