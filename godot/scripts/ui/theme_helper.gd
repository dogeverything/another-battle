class_name ThemeHelper
extends RefCounted

const COL_BG_DARK := Color("#0A121E")
const COL_PANEL := Color(0.06, 0.11, 0.18, 0.88)
const COL_PANEL_SOLID := Color("#101D30")
const COL_BRASS := Color("#D4A359")
const COL_CYAN := Color("#00F5D4")
const COL_AMBER := Color("#FF9F1C")
const COL_CRIMSON := Color("#EF476F")
const COL_PURPLE := Color("#C77DFF")
const COL_TEXT := Color("#EAF4F8")
const COL_TEXT_DIM := Color("#8BA4B8")

static var _display_font: Font = null
static var _button_font: Font = null
static var _body_font: Font = null
static var _fallback_fonts: Array[Font] = []
static var _fallbacks_loaded: bool = false
static var _texture_cache: Dictionary = {}
static var _card_portrait_cache: Dictionary = {}
static var _arsenal_icon_cache: Dictionary = {}
static var _button_style_cache: Dictionary = {}

static func get_fallback_fonts() -> Array[Font]:
	if not _fallbacks_loaded:
		_fallbacks_loaded = true
		for path in [
			"res://assets/fonts/NotoEmoji-UI.ttf",
			"res://assets/fonts/NotoSymbols2-UI.ttf",
			"res://assets/fonts/NotoMath-UI.ttf",
		]:
			if ResourceLoader.exists(path):
				var f = load(path)
				if f is Font:
					_fallback_fonts.append(f)
	return _fallback_fonts

static func get_display_font() -> Font:
	if _display_font == null and ResourceLoader.exists("res://assets/fonts/ChakraPetch-Bold.ttf"):
		var base: FontFile = load("res://assets/fonts/ChakraPetch-Bold.ttf")
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_glyph = 3
		fv.fallbacks = get_fallback_fonts()
		_display_font = fv
	return _display_font

static func get_button_font() -> Font:
	if _button_font == null and ResourceLoader.exists("res://assets/fonts/ChakraPetch-SemiBold.ttf"):
		var base: FontFile = load("res://assets/fonts/ChakraPetch-SemiBold.ttf")
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_glyph = 1
		fv.fallbacks = get_fallback_fonts()
		_button_font = fv
	return _button_font

static func get_body_font() -> Font:
	if _body_font == null and ResourceLoader.exists("res://assets/fonts/BeVietnamPro-SemiBold.ttf"):
		var base: FontFile = load("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
		var fv := FontVariation.new()
		fv.base_font = base
		fv.fallbacks = get_fallback_fonts()
		_body_font = fv
	return _body_font

static func make_panel_style(
	bg_color: Color = COL_PANEL,
	border_color: Color = Color(0.83, 0.64, 0.35, 0.55),
	radius: int = 10,
	border_width: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func style_button(btn: Button, accent: Color = COL_CYAN, filled: bool = false) -> void:
	var cache_key := "%s_%s" % [accent.to_html(true), "1" if filled else "0"]
	var styles: Array
	if _button_style_cache.has(cache_key):
		styles = _button_style_cache[cache_key]
	else:
		var normal := StyleBoxFlat.new()
		normal.bg_color = accent.darkened(0.45) if filled else Color(0.08, 0.14, 0.22, 0.92)
		normal.border_color = accent if filled else Color(accent.r, accent.g, accent.b, 0.65)
		normal.set_border_width_all(2)
		normal.set_corner_radius_all(8)
		normal.content_margin_left = 14
		normal.content_margin_right = 14
		normal.content_margin_top = 8
		normal.content_margin_bottom = 8

		var hover := normal.duplicate()
		hover.bg_color = accent.darkened(0.25) if filled else Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.96)
		hover.border_color = accent.lightened(0.25)

		var pressed := normal.duplicate()
		pressed.bg_color = accent.darkened(0.55)
		pressed.border_color = accent

		var disabled := normal.duplicate()
		disabled.bg_color = Color(0.08, 0.10, 0.14, 0.6)
		disabled.border_color = Color(0.3, 0.35, 0.4, 0.35)

		styles = [normal, hover, pressed, disabled]
		_button_style_cache[cache_key] = styles

	btn.add_theme_stylebox_override("normal", styles[0])
	btn.add_theme_stylebox_override("hover", styles[1])
	btn.add_theme_stylebox_override("pressed", styles[2])
	btn.add_theme_stylebox_override("disabled", styles[3])
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.5, 0.55, 0.8))
	var bf := get_button_font()
	if bf != null:
		btn.add_theme_font_override("font", bf)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func make_label(text: String, font_size: int = 16, color: Color = COL_TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	var f := get_display_font() if font_size >= 24 else get_body_font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	return lbl

static func make_title_label(text: String, font_size: int = 36, color: Color = COL_CYAN) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.12, 0.95))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.75, 0.72, 0.35))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.add_theme_constant_override("shadow_outline_size", 6)
	var df := get_display_font()
	if df != null:
		lbl.add_theme_font_override("font", df)
	return lbl

static func load_texture_safe(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path]
	var base_tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D:
			base_tex = res
	if base_tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				base_tex = ImageTexture.create_from_image(img)
	if base_tex == null:
		return null

	# Auto-apply face-centered AtlasTexture crop for commander portraits
	for cid in GameConstants.COMMANDER_ORDER:
		var cmd := GameConstants.get_commander(cid)
		if String(cmd.get("portraitPath", "")) == res_path and cmd.has("faceRect"):
			var fr: Rect2 = cmd["faceRect"]
			var sz := base_tex.get_size()
			var atlas := AtlasTexture.new()
			atlas.atlas = base_tex
			atlas.region = Rect2(fr.position.x * sz.x, fr.position.y * sz.y, fr.size.x * sz.x, fr.size.y * sz.y)
			_texture_cache[res_path] = atlas
			return atlas
	_texture_cache[res_path] = base_tex
	return base_tex

static func load_portrait_card_texture(cmd_id: String) -> Texture2D:
	if _card_portrait_cache.has(cmd_id):
		return _card_portrait_cache[cmd_id]
	var cmd := GameConstants.get_commander(cmd_id)
	var res_path := String(cmd.get("portraitPath", ""))
	if res_path == "":
		return null
	var base_tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D:
			base_tex = res
	if base_tex == null:
		return null

	var sz := base_tex.get_size()
	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	if cmd.has("cardRect"):
		var cr: Rect2 = cmd["cardRect"]
		atlas.region = Rect2(cr.position.x * sz.x, cr.position.y * sz.y, cr.size.x * sz.x, cr.size.y * sz.y)
	else:
		var fr: Rect2 = cmd.get("faceRect", Rect2(0.15, 0.02, 0.70, 0.70))
		# Vertical portrait crop centered on face X, preserving full face + hair + shoulders without side-clipping
		var face_cx := fr.position.x + fr.size.x * 0.5
		var crop_w := clampf(maxf(fr.size.x, 0.72), 0.66, 0.92)
		var crop_x := clampf(face_cx - crop_w * 0.5, 0.0, 1.0 - crop_w)
		var crop_y := 0.0
		var crop_h := 0.96
		atlas.region = Rect2(crop_x * sz.x, crop_y * sz.y, crop_w * sz.x, crop_h * sz.y)
	_card_portrait_cache[cmd_id] = atlas
	return atlas

static func make_avatar_frame(portrait_path: String, accent: Color, frame_size: Vector2 = Vector2(68, 68)) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = frame_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.16, 1.0)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.name = "PortraitTex"
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.texture = load_texture_safe(portrait_path)
	frame.add_child(tr)
	return frame

static func get_arsenal_icon(slot_index: int) -> Texture2D:
	if _arsenal_icon_cache.has(slot_index):
		return _arsenal_icon_cache[slot_index]
	var sheet := load_texture_safe("res://assets/icons/icons_arsenal_2x2.jpg")
	if sheet == null:
		return null
	var sz := sheet.get_size()
	var hw := sz.x * 0.5
	var hh := sz.y * 0.5
	var col := slot_index % 2
	var row := int(slot_index / 2)
	var pad_x := hw * 0.10
	var pad_y := hh * 0.10
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(col * hw + pad_x, row * hh + pad_y, hw - pad_x * 2.0, hh - pad_y * 2.0)
	_arsenal_icon_cache[slot_index] = atlas
	return atlas

