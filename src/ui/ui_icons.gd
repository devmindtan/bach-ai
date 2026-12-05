class_name UiIcons
extends RefCounted
## The ui-icons sprite (Sprite Lab): heart, skull, coin, gem, star, clock,
## sword, boot, plus one icon per upgrade id (blade_arc, back_slash, whirlwind,
## sharpen, haste, reach, vitality, swift, magnet, regen, frost_nova, earth_strike).
## Draw one in _draw, or get a texture for a TextureRect.
##
## Example:
##   UiIcons.draw(self, "heart", Vector2(24, 40), 2.0)
##   rect.texture = UiIcons.texture("coin")

const DIR := "res://assets/sprites/custom/ui-icons"
const GEAR_DIR := "res://assets/sprites/custom/gear-icons"   # 24 px equipment icons (one per item id)

static var _sheet: SpriteSheet
static var _gear: SpriteSheet
static var _glyphs: SpriteSheet
static var _cards: SpriteSheet
const CARD_DIR := "res://assets/sprites/custom/card-icons"   # 24 px card icons (user 2026-11-20), first choice
const GLYPH_DIR := "res://assets/sprites/custom/card-glyphs"   # card tree change symbols + Mảnh thẻ
static var _textures := {}


static func sheet() -> SpriteSheet:
	if _sheet == null:
		_sheet = SpriteSheet.load_dir(DIR, "ui-icons")
	return _sheet


## Draws icon [param icon] centred on [param center] at [param scale] (whole pixels).
static func draw(canvas: CanvasItem, icon: String, center: Vector2, scale := 2.0) -> void:
	var s := sheet()
	if s != null and s.has_animation(icon):
		s.draw(canvas, icon, 0.0, center, scale)


## The equipment icon sheet (gear-icons).
static func gear() -> SpriteSheet:
	if _gear == null:
		_gear = SpriteSheet.load_dir(GEAR_DIR, "gear-icons")
	return _gear


## The icon's frame as a texture (cached), for Controls: card-icons first, then gear-icons (item ids),
## then ui-icons, then card-glyphs (card tree symbols, "shard").
static func texture(icon: String) -> Texture2D:
	var sv := _skill_vector(icon)   # skills are vector everywhere (user 2026-11-29)
	if sv != null:
		return sv
	if not _textures.has(icon):
		if _cards == null:
			_cards = SpriteSheet.load_dir(CARD_DIR, "card-icons")
		var s := _cards
		if s == null or not s.has_animation(icon):
			s = gear()   # before ui-icons: six old 16 px frames there share item ids (2026-11-25)
		if s == null or not s.has_animation(icon):
			s = sheet()
		if s == null or not s.has_animation(icon):
			if _glyphs == null:
				_glyphs = SpriteSheet.load_dir(GLYPH_DIR, "card-glyphs")
			s = _glyphs
		if s == null or not s.has_animation(icon):
			return null
		var t := AtlasTexture.new()
		t.atlas = s.texture
		t.region = s.src_rect(int(s.animation(icon).get("start", 0)))
		_textures[icon] = t
	return _textures[icon]


static var _vector_map: Dictionary = {}
static var _skill_tex := {}
const SKILL_PAD := 28  # px of the 192 left empty round a skill icon (about the pixel icons' margin)
const SKILL_PX := 192  # raster size of a skill icon (sharp up to the Album's 144 px, user 2026-12-05); it reports the pixel icons' 24 px so every layout keeps its size


## A skill's vector icon (assets/icons/skill/<svg>.svg, card_icons.json "skills"), or null. Rastered at
## [constant SKILL_PX] but sized like the 24 px pixel icons it replaces, so callers that scale them stay right.
static func _skill_vector(id: String) -> Texture2D:
	if _skill_tex.has(id):
		return _skill_tex[id]
	if _vector_map.is_empty():
		_vector_map = GameData.load_json("res://assets/data/card_icons.json")
	var name := String(_vector_map.get("skills", {}).get(id, ""))
	var path := "res://assets/icons/skill/%s.svg" % name
	var t: ImageTexture = null
	if name != "" and ResourceLoader.exists(path):
		# drawn inside a margin like the pixel icons it replaces: edge to edge it ran over the slot frames and the
		# deck's tick marks (user 2026-11-30)
		var inner := SKILL_PX - 2 * SKILL_PAD
		var img := (load(path) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		# centred on the drawing, not its viewBox: some SVGs lean to a side (Lướt, user 2026-12-05)
		var used := img.get_used_rect()
		if used.size.x > 0:
			img = img.get_region(used)
		var k := float(inner) / maxf(img.get_width(), img.get_height())
		img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		var padded := Image.create(SKILL_PX, SKILL_PX, false, Image.FORMAT_RGBA8)
		padded.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (Vector2i(SKILL_PX, SKILL_PX) - img.get_size()) / 2)
		padded.generate_mipmaps()   # drawn from 20 to 144 px: mipmaps keep the small ones clean
		t = ImageTexture.create_from_image(padded)
		t.set_size_override(Vector2i(24, 24))
	_skill_tex[id] = t
	return t


## A card's icon: its vector icon when card_icons.json has one (stat cards, user 2026-11-21), else
## texture(). Only card views call this: card ids share names with stat icons ("magnet").
static func card_texture(id: String) -> Texture2D:
	var vec := _vector(id)
	return vec if vec != null else texture(id)


## Stat cards draw a vector icon (assets/data/card_icons.json, user 2026-11-21); null when [param id]
## has none, so the pixel sheets answer.
static func _vector(id: String) -> Texture2D:
	var sv := _skill_vector(id)
	if sv != null:
		return sv
	if _vector_map.is_empty():
		_vector_map = GameData.load_json("res://assets/data/card_icons.json")
	var name := String(_vector_map.get("vector", {}).get(id, ""))
	var path := "res://assets/icons/tree/%s.svg" % name
	if name == "" or not ResourceLoader.exists(path):
		return null
	return UiKit.vector_texture(path, int(_vector_map.get("px", 64)))
