extends RefCounted
## Text layout audit for `gamekit ui-shots` (lesson 2026-11-29: eyes on a full-screen shot missed text on rules,
## a link under a button and a line on a row three screens running). Walks the visible Controls of a laid-out scene
## and reports, one string per problem:
## - "text-text": the inked area of two texts meet;
## - "covered": a text is under a button / panel / picture drawn after it;
## - "spill": a text is taller or wider than its own control (cut or drawn over its neighbours);
## - "outside": a text runs out of the button or panel that holds it (its label grew with the text);
## - "tight": a bordered box (StyleBoxFlat) holds text with under MIN_PAD px between its border and the text.
## Only Controls are seen; text drawn with draw_string() in _draw() is not.
##
## Example: for p in UiAudit.run(view): print("GK: UI ", p)

const MIN_PAD := 4.0
const SLACK := 2.0   # px of contact forgiven (antialiasing, rounding)


static func run(root: Node) -> PackedStringArray:
	var texts: Array = []   # [control, ink rect]
	var blocks: Array = []  # opaque-looking controls that can cover text
	_walk(root, texts, blocks)
	var out := PackedStringArray()
	for i in texts.size():
		var a: Control = texts[i][0]
		var ra: Rect2 = texts[i][1]
		var own := a.get_global_rect()
		if ra.size.y > own.size.y + SLACK or (a is Label and (a as Label).autowrap_mode == TextServer.AUTOWRAP_OFF \
				and not (a as Label).clip_text and (a as Label).text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING \
				and ra.size.x > own.size.x + SLACK):
			out.append("spill %s: text %s in a %s box" % [_name(a), ra.size.round(), own.size.round()])
		var box := _box_of(a)   # a label inside a button / panel grows with its text: check it against that box
		# not scrolled away, not turned (a rotated tab's rect is not where it draws), centred in the box (a caption
		# placed under a menu word is not inside it)
		var turned := not is_zero_approx(a.get_global_transform().get_rotation())
		if box != null and not turned and ra.size.x > SLACK and ra.size.y > SLACK and ra.size.y < box.size.y * 2.0 \
				and _clipped(box, box.get_global_rect()).has_point(ra.get_center()):
			var br := _clipped(box, box.get_global_rect())
			if ra.position.x < br.position.x - SLACK or ra.end.x > br.end.x + SLACK:
				out.append("outside %s: %d px wider than %s" % [_name(a), roundi(ra.size.x - br.size.x), _name(box)])
		for j in range(i + 1, texts.size()):
			var b: Control = texts[j][0]
			var rb: Rect2 = texts[j][1]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a) or not _same_clip(a, b):
				continue
			var x := ra.intersection(rb)
			# a line box carries air above the accents and below the descenders: stacked lines touch boxes
			# without touching ink, so only an overlap over a third of the shorter line counts
			if x.size.x > SLACK and x.size.y > maxf(SLACK, minf(ra.size.y, rb.size.y) * 0.34):
				out.append("text-text %s × %s" % [_name(a), _name(b)])
		for blk: Control in blocks:
			if blk == a or blk.is_ancestor_of(a) or a.is_ancestor_of(blk) or not blk.is_greater_than(a):
				continue
			if not _same_layer(a, blk):
				continue
			var y := ra.intersection(_clipped(blk, blk.get_global_rect()))   # a scrolled-away row covers nothing
			if y.size.x > SLACK and y.size.y > SLACK:
				out.append("covered %s under %s" % [_name(a), _name(blk)])
		if _text_of(a).to_upper() != _text_of(a).to_lower() or _has_any(_text_of(a), "0123456789"):
			out.append_array(_tight(a, ra))   # a lone symbol (✓) comes from a fallback font with other metrics
	return out


static func _walk(n: Node, texts: Array, blocks: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Control:
		var c := n as Control
		var t := _text_of(c)
		if t != "" and c.size.x > 0.0 and not _leader(t):
			var ink := _ink(c, t)
			if ink.size.x > 0.0:
				texts.append([c, _clipped(c, ink)])
		if (c is BaseButton or c is PanelContainer or c is Panel or c is TextureRect) and c.modulate.a > 0.5 \
				and c.self_modulate.a > 0.5:
			blocks.append(c)
	for k in n.get_children():
		_walk(k, texts, blocks)


## The nearest button or bordered panel holding [param c] (not [param c] itself), within a few parents.
static func _box_of(c: Control) -> Control:
	var p := c.get_parent()
	for _i in 4:
		if p == null or not (p is Control) or p is ScrollContainer:
			return null
		if p is BaseButton or (p is PanelContainer and (p as Control).get_theme_stylebox("panel") is StyleBoxFlat):
			return p as Control
		p = p.get_parent()
	return null


## A dot leader ("·····" between a name and its value) is a rule drawn with text, not text.
static func _leader(t: String) -> bool:
	for ch in t:
		if not ch in "·.-_ ":
			return false
	return true


static func _text_of(c: Control) -> String:
	if c is Label:
		return (c as Label).text.strip_edges()
	if c is Button:
		return (c as Button).text.strip_edges()
	if c is LinkButton:
		return (c as LinkButton).text.strip_edges()
	return ""


## The rect the text's lines take, placed by the control's alignment.
static func _ink(c: Control, t: String) -> Rect2:
	var font := c.get_theme_font("font")
	var sz := c.get_theme_font_size("font_size")
	if font == null:
		return Rect2()
	var r := c.get_global_rect()
	var s: Vector2
	if c is Label:
		var l := c as Label
		var w := r.size.x if l.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
		s = font.get_multiline_string_size(t, l.horizontal_alignment, w, sz, -1, TextServer.BREAK_MANDATORY | (TextServer.BREAK_WORD_BOUND if w > 0 else 0))
		var x := r.position.x
		match l.horizontal_alignment:
			HORIZONTAL_ALIGNMENT_CENTER: x += (r.size.x - s.x) * 0.5
			HORIZONTAL_ALIGNMENT_RIGHT: x += r.size.x - s.x
		var y := r.position.y
		match l.vertical_alignment:
			VERTICAL_ALIGNMENT_CENTER: y += (r.size.y - s.y) * 0.5
			VERTICAL_ALIGNMENT_BOTTOM: y += r.size.y - s.y
		return Rect2(x, y, s.x, s.y)
	s = font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	var al := HORIZONTAL_ALIGNMENT_CENTER
	if c is Button:
		al = (c as Button).alignment
	var x2 := r.position.x + (r.size.x - s.x) * 0.5
	if al == HORIZONTAL_ALIGNMENT_LEFT or c is LinkButton:
		x2 = r.position.x
	elif al == HORIZONTAL_ALIGNMENT_RIGHT:
		x2 = r.end.x - s.x
	return Rect2(x2, r.position.y + (r.size.y - s.y) * 0.5, s.x, s.y)


## Text inside a ScrollContainer (or any clip_contents parent) counts only where it shows.
static func _clipped(c: Control, ink: Rect2) -> Rect2:
	var p := c.get_parent()
	while p != null:
		if p is Control and (p as Control).clip_contents:
			return ink.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return ink


static func _same_clip(a: Control, b: Control) -> bool:
	return _layer_of(a) == _layer_of(b)


static func _same_layer(a: Control, b: Control) -> bool:
	return _layer_of(a) == _layer_of(b)


static func _layer_of(n: Node) -> Node:
	var p := n.get_parent()
	while p != null and not (p is CanvasLayer) and not (p is Viewport):
		p = p.get_parent()
	return p


## The part of a single-line box the glyphs take: from the top of a Vietnamese accent (or a capital / digit when
## there is none) down to the descenders when the text has any, else to the baseline.
static func _glyphs(c: Control, r: Rect2) -> Rect2:
	var font := c.get_theme_font("font")
	var sz := c.get_theme_font_size("font_size")
	var t := _text_of(c)
	if font == null or t.contains("\n") or r.size.y > font.get_height(sz) * 1.5:
		return r
	var base := r.position.y + font.get_ascent(sz)
	var accents := t.to_upper() != t.to_lower() and _has_any(t, "ẢẠẤẦẨẪẬẮẰẲẴẶÁÀÃÂĂÉÈẺẼẸÊẾỀỂỄỆÍÌỈĨỊÓÒỎÕỌÔỐỒỔỖỘƠỚỜỞỠỢÚÙỦŨỤƯỨỪỬỮỰÝỲỶỸỴáàảãâăấầẩẫắằẳẵéèẻẽêếềểễíìỉĩóòỏõôốồổỗơớờởỡúùủũưứừửữýỳỷỹ")
	var top := base - sz * (0.95 if accents else 0.74)
	var low := _has_any(t, "gjpqyạặậẹệịọộợụựỵ,;()[]{}|")
	var bottom := base + (sz * 0.22 if low else 0.0)
	return Rect2(r.position.x, top, r.size.x, bottom - top)


static func _has_any(t: String, chars: String) -> bool:
	for ch in t:
		if chars.contains(ch):
			return true
	return false


## A bordered StyleBoxFlat box around [param c] whose border comes within MIN_PAD px of the text.
static func _tight(c: Control, box_ink: Rect2) -> PackedStringArray:
	var out := PackedStringArray()
	var ink := _glyphs(c, box_ink)
	var p := c as Node
	for _i in 4:   # the nearest few boxes: a row's panel is close above its label
		if p == null or not (p is Control):
			break
		var box := p as Control
		var sb: StyleBox = null
		if box is PanelContainer or box is Panel:
			sb = box.get_theme_stylebox("panel")
		elif box is Button and box != c:
			sb = null
		if sb is StyleBoxFlat:
			var f := sb as StyleBoxFlat
			var r := box.get_global_rect()
			var top := ink.position.y - (r.position.y + f.border_width_top)
			var bottom := (r.end.y - f.border_width_bottom) - ink.end.y
			if f.border_width_top > 0 and top < MIN_PAD - 0.5 and ink.intersects(r):
				out.append("tight %s: %d px under %s's top border" % [_name(c), roundi(top), _name(box)])
			if f.border_width_bottom > 0 and bottom < MIN_PAD - 0.5 and ink.intersects(r):
				out.append("tight %s: %d px over %s's bottom border" % [_name(c), roundi(bottom), _name(box)])
			break
		p = p.get_parent()
	return out


static func _name(c: Control) -> String:
	var t := _text_of(c)
	if t.length() > 28:
		t = t.substr(0, 26) + "…"
	return "%s\"%s\"" % [c.get_class(), t.replace("\n", " ")] if t != "" else "%s(%s)" % [c.get_class(), c.name]
