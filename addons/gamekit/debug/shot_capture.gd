extends SceneTree
## Fast screenshots for `gamekit shot`: runs a scene with a fixed 60 fps step
## (deterministic, like the movie writer) but without vsync or real-time waits,
## and saves only the requested frames, several per run.
##
## Run (gamekit does this):
##   godot --path <game> --fixed-fps 60 -s res://addons/gamekit/debug/shot_capture.gd \
##     -- --gk-scene=<res://...tscn> --gk-capture=300,600,900 --gk-out=<dir> [game args]
## Prints one "GK_SHOT <path>" line per saved frame. The game reads its own
## arguments from OS.get_cmdline_user_args() as usual (the --gk-* ones are ignored).

var _frames: Array[int] = []
var _out := ""
var _count := 0
var _size := Vector2i(1280, 720)
var _view: SubViewport
var _audit := false   # --gk-audit: print "GK: UI <problem>" lines (UiAudit) at the last frame


func _initialize() -> void:
	var scene := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gk-scene=") and a.get_slice("=", 1) != "":
			scene = a.get_slice("=", 1)
		elif a.begins_with("--gk-capture="):
			for f in a.get_slice("=", 1).split(",", false):
				_frames.append(maxi(1, int(f)))
		elif a == "--gk-audit":
			_audit = true
		elif a.begins_with("--gk-out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--gk-size="):
			var wh := a.get_slice("=", 1).split("x")
			_size = Vector2i(int(wh[0]), int(wh[1]))
	_frames.sort()
	if _frames.is_empty() or _out == "" or scene == "":
		push_error("shot_capture: need --gk-capture=<frames>, --gk-out=<dir> and a scene")
		quit(1)
		return
	# The scene renders into a fixed-size SubViewport and that is what we save, so the
	# OS window does not matter. (Capturing the window failed twice: the window manager
	# shrank a decorated 1280x720 window to 1237x696, and later grew it to 1280x728.)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_view = SubViewport.new()
	_view.size = _size
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST \
		if int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)) == 0 \
		else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	root.add_child(_view)
	_mirror_project_stretch()
	var packed: PackedScene = load(scene)
	if packed == null:
		push_error("shot_capture: cannot load %s" % scene)
		quit(1)
		return
	_view.add_child(packed.instantiate())


# Frames are counted in _process (it always runs) and a capture forces a draw.
# Counting on RenderingServer.frame_post_draw hung at random (lesson 2026-11-17):
# when the window was covered or on another workspace Godot skipped drawing, the
# signal never came and the run spun at 100% CPU until the time limit.
func _process(_delta: float) -> bool:
	_count += 1
	# The game may scale its root viewport (content_scale_factor, e.g. below 1 when the
	# window is smaller than its design size). Mirror that on the capture viewport so a
	# shot at --gk-size shows the layout the player gets at that window size (lesson
	# 2026-11-17: shots were always laid out at 1280x720 and missed a small-window bug).
	var f := root.content_scale_factor
	if not is_equal_approx(f, 1.0) and f > 0.0:
		var logical := Vector2i((Vector2(_size) / f).round())
		if _view.size_2d_override != logical:
			_view.size_2d_override = logical
			_view.size_2d_override_stretch = true
	if _frames.has(_count):
		RenderingServer.force_draw(false)
		var img := _view.get_texture().get_image()
		if img.get_size() != _size:   # never hand over a scaled screenshot
			printerr("ERROR shot_capture: frame is %s, expected %s" % [img.get_size(), _size])
			quit(1)
			return true
		var path := _out.path_join("%06d.png" % _count)
		img.save_png(path)
		print("GK_SHOT ", path)
	if _count >= _frames[-1]:
		if _audit:
			var audit: Script = load("res://addons/gamekit/debug/ui_audit.gd")
			for p: String in audit.run(_view):
				print("GK: UI ", p)
		quit()
	return false


# A game with a small design size (mobile 640x360) and window/stretch/mode = canvas_items is scaled up to
# the window by the engine; the capture SubViewport is not, so the shot showed the scene at 1:1 in one
# corner (lesson 2026-11-23, that-tinh-an). Lay the capture out at the logical size the player gets.
func _mirror_project_stretch() -> void:
	if str(ProjectSettings.get_setting("display/window/stretch/mode", "disabled")) == "disabled":
		return
	var base := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", _size.x)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", _size.y)))
	var s := minf(_size.x / base.x, _size.y / base.y)
	var logical := Vector2i((Vector2(_size) / s).round()) \
		if str(ProjectSettings.get_setting("display/window/stretch/aspect", "keep")) == "expand" else Vector2i(base)
	if logical != _size:
		_view.size_2d_override = logical
		_view.size_2d_override_stretch = true
