class_name ThemeHelper
extends RefCounted

const COL_BG_DARK := Color("#0C1218")
const COL_PANEL := Color(0.09, 0.13, 0.17, 0.94)
const COL_PANEL_SOLID := Color("#16202A")
const COL_STEEL_LIGHT := Color("#5A6E80")
const COL_BRASS := Color("#C89B54")
const COL_CYAN := Color("#6BA8B8")
const COL_AMBER := Color("#D69132")
const COL_CRIMSON := Color("#C4454A")
const COL_PURPLE := Color("#7E95B0")
const COL_TEXT := Color("#E4EBF0")
const COL_TEXT_DIM := Color("#8B9BA8")

static var _display_font: Font = null
static var _button_font: Font = null
static var _body_font: Font = null
static var _fallback_fonts: Array[Font] = []
static var _fallbacks_loaded: bool = false
static var _texture_cache: Dictionary = {}
static var _card_portrait_cache: Dictionary = {}
static var _arsenal_icon_cache: Dictionary = {}
static var _button_style_cache: Dictionary = {}
static var _panel_style_cache: Dictionary = {}

const PANEL_STEEL_TEX_PATH := "res://assets/ui/ui_panel_steel.png"
const BTN_STEEL_TEX_PATH := "res://assets/ui/ui_btn_steel.png"
const WAR_ROOM_BG_PATH := "res://assets/ui/bg_war_room.jpg"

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
	border_color: Color = Color(0.78, 0.61, 0.33, 0.72),
	radius: int = 4,
	border_width: int = 2
) -> StyleBox:
	var cache_key := "%s_%s_%d_%d" % [bg_color.to_html(true), border_color.to_html(true), radius, border_width]
	if _panel_style_cache.has(cache_key):
		return _panel_style_cache[cache_key]

	var tex := load_texture_safe(PANEL_STEEL_TEX_PATH)
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.texture_margin_left = 22.0
		st.texture_margin_right = 22.0
		st.texture_margin_top = 22.0
		st.texture_margin_bottom = 22.0
		st.content_margin_left = 16.0
		st.content_margin_right = 16.0
		st.content_margin_top = 12.0
		st.content_margin_bottom = 12.0
		var tint := Color.WHITE.lerp(Color(border_color.r, border_color.g, border_color.b, 1.0), 0.14)
		tint.a = clampf(maxf(bg_color.a, 0.94), 0.90, 1.0)
		st.modulate_color = tint
		_panel_style_cache[cache_key] = st
		return st

	var sb := StyleBoxFlat.new()
	# Fallback armored gunmetal steel surface
	sb.bg_color = bg_color.lerp(COL_PANEL_SOLID, 0.35)
	sb.bg_color.a = maxf(bg_color.a, 0.92)
	sb.border_color = border_color.lerp(COL_STEEL_LIGHT, 0.28)
	sb.border_width_left = border_width
	sb.border_width_right = border_width
	sb.border_width_top = border_width
	sb.border_width_bottom = border_width + 1
	sb.set_corner_radius_all(mini(radius, 4))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.62)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	_panel_style_cache[cache_key] = sb
	return sb

static func style_button(btn: Button, accent: Color = COL_CYAN, filled: bool = false) -> void:
	var steel_accent := accent.lerp(COL_STEEL_LIGHT, 0.18)
	var cache_key := "%s_%s" % [steel_accent.to_html(true), "1" if filled else "0"]
	var styles: Array
	if _button_style_cache.has(cache_key):
		styles = _button_style_cache[cache_key]
	else:
		var btn_tex := load_texture_safe(BTN_STEEL_TEX_PATH)
		if btn_tex != null:
			var base_tint := steel_accent.darkened(0.28).lerp(Color("#4A5E70"), 0.18) if filled else Color("#384756").lerp(steel_accent, 0.20)
			base_tint.a = 0.98

			var normal := StyleBoxTexture.new()
			normal.texture = btn_tex
			normal.texture_margin_left = 16.0
			normal.texture_margin_right = 16.0
			normal.texture_margin_top = 16.0
			normal.texture_margin_bottom = 16.0
			normal.content_margin_left = 14.0
			normal.content_margin_right = 14.0
			normal.content_margin_top = 8.0
			normal.content_margin_bottom = 8.0
			normal.modulate_color = base_tint

			var hover := normal.duplicate() as StyleBoxTexture
			hover.modulate_color = base_tint.lightened(0.18)
			hover.modulate_color.a = 1.0

			var pressed := normal.duplicate() as StyleBoxTexture
			pressed.modulate_color = base_tint.darkened(0.26)
			pressed.modulate_color.a = 1.0
			pressed.content_margin_top = 9.0
			pressed.content_margin_bottom = 7.0

			var disabled := normal.duplicate() as StyleBoxTexture
			disabled.modulate_color = Color(0.28, 0.32, 0.36, 0.72)

			styles = [normal, hover, pressed, disabled]
		else:
			var normal := StyleBoxFlat.new()
			normal.bg_color = steel_accent.darkened(0.56).lerp(Color("#1A242E"), 0.25) if filled else Color("#18222C")
			normal.bg_color.a = 0.96
			normal.border_color = steel_accent if filled else Color(steel_accent.r, steel_accent.g, steel_accent.b, 0.62)
			normal.border_width_left = 2
			normal.border_width_right = 2
			normal.border_width_top = 2
			normal.border_width_bottom = 3
			normal.set_corner_radius_all(4)
			normal.content_margin_left = 14
			normal.content_margin_right = 14
			normal.content_margin_top = 8
			normal.content_margin_bottom = 8
			normal.shadow_color = Color(0, 0, 0, 0.45)
			normal.shadow_size = 4
			normal.shadow_offset = Vector2(0, 2)

			var hover := normal.duplicate()
			hover.bg_color = steel_accent.darkened(0.40).lerp(Color("#243240"), 0.22) if filled else Color("#22303D")
			hover.bg_color.a = 0.98
			hover.border_color = steel_accent.lightened(0.22)

			var pressed := normal.duplicate()
			pressed.bg_color = Color("#111920")
			pressed.border_color = steel_accent.darkened(0.15)
			pressed.border_width_top = 3
			pressed.border_width_bottom = 1
			pressed.shadow_size = 1
			pressed.shadow_offset = Vector2(0, 1)

			var disabled := normal.duplicate()
			disabled.bg_color = Color(0.10, 0.13, 0.16, 0.72)
			disabled.border_color = Color(0.28, 0.34, 0.40, 0.45)
			disabled.shadow_size = 0

			styles = [normal, hover, pressed, disabled]
		_button_style_cache[cache_key] = styles

	btn.add_theme_stylebox_override("normal", styles[0])
	btn.add_theme_stylebox_override("hover", styles[1])
	btn.add_theme_stylebox_override("pressed", styles[2])
	btn.add_theme_stylebox_override("disabled", styles[3])
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color("#F5F8FA"))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.54, 0.60, 0.78))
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

static func make_title_label(text: String, font_size: int = 36, color: Color = COL_TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color.lerp(COL_TEXT, 0.35))
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.08, 0.96))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.add_theme_constant_override("shadow_outline_size", 2)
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
	sb.bg_color = Color("#111922")
	sb.border_color = accent.lerp(COL_BRASS, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel", sb)

	var portrait_rect := TextureRect.new()
	portrait_rect.name = "PortraitTex"
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_rect.texture = load_texture_safe(portrait_path)
	frame.add_child(portrait_rect)
	return frame

static func get_arsenal_icon(slot_index: int) -> Texture2D:
	if _arsenal_icon_cache.has(slot_index):
		return _arsenal_icon_cache[slot_index]
	if slot_index == 2:
		var torp := load_texture_safe("res://assets/icons/icon_torpedo.png")
		if torp != null:
			_arsenal_icon_cache[slot_index] = torp
			return torp
	elif slot_index == 4:
		var flare := load_texture_safe("res://assets/icons/icon_flare.png")
		if flare != null:
			_arsenal_icon_cache[slot_index] = flare
			return flare
		return null
	if slot_index < 0 or slot_index > 3:
		return null
	var sheet := load_texture_safe("res://assets/icons/icons_arsenal_2x2.jpg")
	if sheet == null:
		return null
	var sz := sheet.get_size()
	var hw := sz.x * 0.5
	var hh := sz.y * 0.5
	var col := slot_index % 2
	var row := slot_index >> 1
	var pad_x := hw * 0.10
	var pad_y := hh * 0.10
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(col * hw + pad_x, row * hh + pad_y, hw - pad_x * 2.0, hh - pad_y * 2.0)
	_arsenal_icon_cache[slot_index] = atlas
	return atlas

