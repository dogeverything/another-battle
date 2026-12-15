extends Node

var _selected_id: String = ""
var _cards: Dictionary = {}
var _random_card: PanelContainer = null
var _cards_scroll: ScrollContainer
var _cards_row: HBoxContainer
var _header_lbl: Label
var _hint_lbl: Label
var _selecting_player: int = 0
var _animating: bool = false

# Detail Overlay & Card Fly Animation Nodes
var _overlay_root: Control
var _backdrop: ColorRect
var _flying_holder: Control
var _flying_card: PanelContainer
var _detail_panel: PanelContainer
var _detail_name: Label
var _detail_title_faction: Label
var _detail_quote: Label
var _detail_skill_name: Label
var _detail_skill_phase: Label
var _detail_skill_desc: Label
var _detail_diff_lbl: Label
var _stat_bars: Dictionary = {}
var _stat_val_lbls: Dictionary = {}
var _confirm_btn: Button
var _return_btn: Button

var _origin_card: PanelContainer = null
var _origin_rect: Rect2 = Rect2()

func _ready() -> void:
	_selecting_player = 0
	_build_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _overlay_root != null and _overlay_root.visible and not _animating:
			_close_detail_view()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = ThemeHelper.COL_BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var war_room_tex := ThemeHelper.load_texture_safe(ThemeHelper.WAR_ROOM_BG_PATH)
	if war_room_tex != null:
		var bg_tex := TextureRect.new()
		bg_tex.texture = war_room_tex
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 16)
	margin.add_child(root_v)

	# Header bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_v.add_child(top_bar)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	top_bar.add_child(title_v)

	_header_lbl = ThemeHelper.make_title_label(_get_header_text(), 28, ThemeHelper.COL_TEXT)
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_v.add_child(_header_lbl)

	_hint_lbl = ThemeHelper.make_label("Nhấn vào thẻ Chỉ huy để xem hồ sơ chi tiết & kỹ năng", 13, ThemeHelper.COL_TEXT_DIM)
	title_v.add_child(_hint_lbl)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	back_btn.custom_minimum_size = Vector2(110, 42)
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_BRASS, false)
	back_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	top_bar.add_child(back_btn)

	# Full-Height Horizontal ScrollContainer (max 5 cards visible per page)
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.resized.connect(_update_card_widths)
	_cards_scroll.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_cards_scroll.scroll_horizontal += 140
			elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				_cards_scroll.scroll_horizontal = maxi(0, _cards_scroll.scroll_horizontal - 140)
	)
	root_v.add_child(_cards_scroll)

	_cards_row = HBoxContainer.new()
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_row.add_theme_constant_override("separation", 14)
	_cards_scroll.add_child(_cards_row)

	_random_card = _create_random_card(true)
	_cards_row.add_child(_random_card)
	_cards["__RANDOM__"] = _random_card

	for cmd_id in GameConstants.COMMANDER_ORDER:
		var card := _create_commander_card(cmd_id, true)
		_cards_row.add_child(card)
		_cards[cmd_id] = card

	# Build Spotlight Detail Overlay (hidden until a card is clicked)
	_build_detail_overlay()
	call_deferred("_update_card_widths")

func _create_commander_card(cmd_id: String, interactive: bool) -> PanelContainer:
	var cmd := GameConstants.get_commander(cmd_id)
	var accent: Color = cmd["accentColor"]

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(228, 420)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _make_card_style(accent, false))

	var outer_v := VBoxContainer.new()
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_theme_constant_override("separation", 0)
	card.add_child(outer_v)

	var inner_margin := MarginContainer.new()
	inner_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_margin.add_theme_constant_override("margin_left", 14)
	inner_margin.add_theme_constant_override("margin_right", 14)
	inner_margin.add_theme_constant_override("margin_top", 14)
	inner_margin.add_theme_constant_override("margin_bottom", 14)
	outer_v.add_child(inner_margin)

	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_theme_constant_override("separation", 10)
	inner_margin.add_child(cv)

	# Framed Avatar Portrait
	var portrait_frame := PanelContainer.new()
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color("#0E151D")
	p_sb.border_color = Color(0.45, 0.54, 0.62, 0.55)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(3)
	p_sb.content_margin_left = 2
	p_sb.content_margin_right = 2
	p_sb.content_margin_top = 2
	p_sb.content_margin_bottom = 2
	portrait_frame.add_theme_stylebox_override("panel", p_sb)
	cv.add_child(portrait_frame)

	var tex_rect := TextureRect.new()
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tex_rect.texture = ThemeHelper.load_portrait_card_texture(cmd_id)
	portrait_frame.add_child(tex_rect)

	# Sleek Nameplate: ONLY Tên + Chức danh/Danh hiệu
	var plate := VBoxContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_theme_constant_override("separation", 4)
	cv.add_child(plate)

	var divider := ColorRect.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color(ThemeHelper.COL_BRASS.r, ThemeHelper.COL_BRASS.g, ThemeHelper.COL_BRASS.b, 0.55)
	divider.custom_minimum_size = Vector2(96, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_child(divider)

	var cname := ThemeHelper.make_label(String(cmd["name"]), 18, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	cname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(cname)

	var ctitle := ThemeHelper.make_label(String(cmd["title"]), 13, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	ctitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctitle.autowrap_mode = TextServer.AUTOWRAP_WORD
	plate.add_child(ctitle)

	if interactive:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.mouse_entered.connect(func() -> void:
			if _animating or (_overlay_root != null and _overlay_root.visible):
				return
			card.pivot_offset = card.size * 0.5
			card.add_theme_stylebox_override("panel", _make_card_style(accent, true))
			var tw := create_tween()
			tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		card.mouse_exited.connect(func() -> void:
			card.pivot_offset = card.size * 0.5
			card.add_theme_stylebox_override("panel", _make_card_style(accent, false))
			var tw := create_tween()
			tw.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if not _animating and not _overlay_root.visible:
					_open_detail_view(cmd_id, card)
		)

	return card

func _create_random_card(interactive: bool = true) -> PanelContainer:
	var accent := ThemeHelper.COL_BRASS
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(228, 420)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _make_card_style(accent, false))

	var inner_margin := MarginContainer.new()
	inner_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_margin.add_theme_constant_override("margin_left", 14)
	inner_margin.add_theme_constant_override("margin_right", 14)
	inner_margin.add_theme_constant_override("margin_top", 14)
	inner_margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(inner_margin)

	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_theme_constant_override("separation", 10)
	inner_margin.add_child(cv)

	var emblem_frame := PanelContainer.new()
	emblem_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	emblem_frame.clip_contents = true
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color("#0B1118")
	p_sb.border_color = Color(0.78, 0.61, 0.33, 0.55)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(3)
	p_sb.content_margin_left = 2
	p_sb.content_margin_right = 2
	p_sb.content_margin_top = 2
	p_sb.content_margin_bottom = 2
	emblem_frame.add_theme_stylebox_override("panel", p_sb)
	cv.add_child(emblem_frame)

	var art_wrap := Control.new()
	art_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	emblem_frame.add_child(art_wrap)

	var tex_rect := TextureRect.new()
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.texture = ThemeHelper.load_texture_safe("res://assets/commanders/random_commander.jpg")
	art_wrap.add_child(tex_rect)

	var qmark := ThemeHelper.make_title_label("?", 76, ThemeHelper.COL_BRASS)
	qmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qmark.set_anchors_preset(Control.PRESET_FULL_RECT)
	qmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qmark.offset_top = -14
	art_wrap.add_child(qmark)

	var plate := VBoxContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_theme_constant_override("separation", 4)
	cv.add_child(plate)

	var divider := ColorRect.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color(accent.r, accent.g, accent.b, 0.65)
	divider.custom_minimum_size = Vector2(96, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_child(divider)

	var cname := ThemeHelper.make_label("NGẪU NHIÊN", 18, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	cname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(cname)

	var ctitle := ThemeHelper.make_label("Chỉ Huy Bí Ẩn", 13, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	ctitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(ctitle)

	if interactive:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.mouse_entered.connect(func() -> void:
			if _animating or (_overlay_root != null and _overlay_root.visible):
				return
			card.pivot_offset = card.size * 0.5
			card.add_theme_stylebox_override("panel", _make_card_style(accent, true))
			var tw := create_tween()
			tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		card.mouse_exited.connect(func() -> void:
			card.pivot_offset = card.size * 0.5
			card.add_theme_stylebox_override("panel", _make_card_style(accent, false))
			var tw := create_tween()
			tw.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		card.gui_input.connect(func(ev_in: InputEvent) -> void:
			if ev_in is InputEventMouseButton and ev_in.pressed and ev_in.button_index == MOUSE_BUTTON_LEFT:
				if not _animating and not _overlay_root.visible:
					_open_detail_view("__RANDOM__", card)
		)
	return card

func _make_card_style(accent: Color, highlighted: bool) -> StyleBox:
	var panel_tex := ThemeHelper.load_texture_safe(ThemeHelper.PANEL_STEEL_TEX_PATH)
	if panel_tex != null:
		var st := StyleBoxTexture.new()
		st.texture = panel_tex
		st.texture_margin_left = 20.0
		st.texture_margin_right = 20.0
		st.texture_margin_top = 20.0
		st.texture_margin_bottom = 20.0
		st.content_margin_left = 0.0
		st.content_margin_right = 0.0
		st.content_margin_top = 0.0
		st.content_margin_bottom = 0.0
		var tint := Color.WHITE.lerp(accent.lerp(ThemeHelper.COL_BRASS, 0.35), 0.24 if highlighted else 0.10)
		st.modulate_color = tint.lightened(0.14) if highlighted else tint
		st.modulate_color.a = 0.98
		return st

	var steel_trim := accent.lerp(ThemeHelper.COL_BRASS, 0.40)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1C2733") if highlighted else Color("#141D26")
	sb.border_color = steel_trim if highlighted else Color("#4A5C6E")
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 4 if highlighted else 3
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	sb.shadow_color = Color(0, 0, 0, 0.72)
	sb.shadow_size = 12 if highlighted else 8
	sb.shadow_offset = Vector2(0, 6)
	return sb

func _build_detail_overlay() -> void:
	_overlay_root = Control.new()
	_overlay_root.visible = false
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay_root)

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.02, 0.05, 0.10, 0.78)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if not _animating:
				_close_detail_view()
	)
	_overlay_root.add_child(_backdrop)

	# Right Tactical Dossier Panel (positioned dynamically relative to _overlay_root.size)
	_detail_panel = PanelContainer.new()
	_detail_panel.clip_contents = true
	_detail_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.10, 0.18, 0.97), ThemeHelper.COL_BRASS, 16, 2))
	_overlay_root.add_child(_detail_panel)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 8)
	_detail_panel.add_child(dv)

	# Top Identity Block
	_detail_name = ThemeHelper.make_title_label("", 26, ThemeHelper.COL_TEXT)
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dv.add_child(_detail_name)

	_detail_title_faction = ThemeHelper.make_label("", 14, ThemeHelper.COL_TEXT_DIM)
	dv.add_child(_detail_title_faction)

	_detail_quote = ThemeHelper.make_label("", 12, ThemeHelper.COL_TEXT_DIM)
	_detail_quote.autowrap_mode = TextServer.AUTOWRAP_WORD
	_detail_quote.custom_minimum_size = Vector2(360, 0)
	_detail_quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_child(_detail_quote)

	dv.add_child(HSeparator.new())

	# Skill Block
	var skill_box := PanelContainer.new()
	skill_box.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.15, 0.25, 0.92), Color(0.83, 0.64, 0.35, 0.55), 10, 1))
	dv.add_child(skill_box)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	skill_box.add_child(sv)

	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 10)
	sv.add_child(sh)

	_detail_skill_name = ThemeHelper.make_label("", 17, ThemeHelper.COL_TEXT)
	_detail_skill_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(_detail_skill_name)

	_detail_skill_phase = ThemeHelper.make_label("", 12, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	sh.add_child(_detail_skill_phase)

	_detail_skill_desc = ThemeHelper.make_label("", 13, ThemeHelper.COL_TEXT)
	_detail_skill_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_detail_skill_desc.custom_minimum_size = Vector2(360, 0)
	_detail_skill_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_child(_detail_skill_desc)

	# General Tactical Stats Block
	var stats_hdr := HBoxContainer.new()
	dv.add_child(stats_hdr)
	var st_title := ThemeHelper.make_label("THÔNG SỐ CHIẾN THUẬT", 13, ThemeHelper.COL_TEXT)
	st_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_hdr.add_child(st_title)
	_detail_diff_lbl = ThemeHelper.make_label("Độ khó: ★★★☆☆", 13, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	stats_hdr.add_child(_detail_diff_lbl)

	var stat_defs := [
		["attack", "⚔ Tấn Công", ThemeHelper.COL_CRIMSON],
		["defense", "★ Phòng Thủ", ThemeHelper.COL_CYAN],
		["tactics", "⚡ Chiến Thuật", ThemeHelper.COL_AMBER]
	]
	for sd in stat_defs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		dv.add_child(row)

		var slbl := ThemeHelper.make_label(String(sd[1]), 14, ThemeHelper.COL_TEXT)
		slbl.custom_minimum_size = Vector2(130, 0)
		row.add_child(slbl)

		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = 0.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 14)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.04, 0.08, 0.14, 0.95)
		bg_sb.set_corner_radius_all(5)
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = sd[2]
		fill_sb.set_corner_radius_all(5)
		pb.add_theme_stylebox_override("background", bg_sb)
		pb.add_theme_stylebox_override("fill", fill_sb)
		row.add_child(pb)

		var vlbl := ThemeHelper.make_label("0", 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		vlbl.custom_minimum_size = Vector2(40, 0)
		row.add_child(vlbl)

		_stat_bars[String(sd[0])] = pb
		_stat_val_lbls[String(sd[0])] = vlbl

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(spacer)

	# Bottom Action Buttons: Return Card & Confirm Commander
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	dv.add_child(btn_row)

	_return_btn = Button.new()
	_return_btn.text = "← TRẢ THẺ"
	_return_btn.custom_minimum_size = Vector2(170, 52)
	_return_btn.add_theme_font_size_override("font_size", 15)
	ThemeHelper.style_button(_return_btn, ThemeHelper.COL_BRASS, false)
	_return_btn.pressed.connect(func() -> void:
		if not _animating:
			_close_detail_view()
	)
	btn_row.add_child(_return_btn)

	_confirm_btn = Button.new()
	_confirm_btn.text = "XÁC NHẬN CHỈ HUY →"
	_confirm_btn.custom_minimum_size = Vector2(0, 52)
	_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_btn.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(_confirm_btn, ThemeHelper.COL_CYAN, true)
	_confirm_btn.pressed.connect(_on_confirm)
	btn_row.add_child(_confirm_btn)

func _open_detail_view(cmd_id: String, card: PanelContainer) -> void:
	_animating = true
	_selected_id = cmd_id
	_origin_card = card
	card.scale = Vector2.ONE
	_origin_rect = card.get_global_rect()

	var is_random := (cmd_id == "__RANDOM__")
	var accent: Color = ThemeHelper.COL_BRASS
	var stats: Dictionary = {"difficulty": "Ngẫu nhiên", "difficultyStars": 3, "attack": 50, "defense": 50, "tactics": 50}

	if is_random:
		_detail_name.text = "CHỈ HUY NGẪU NHIÊN"
		_detail_name.add_theme_color_override("font_color", ThemeHelper.COL_TEXT)
		_detail_title_faction.text = "Hồ Sơ Tuyệt Mật  •  6 Hạm Đội"
		_detail_quote.text = "\"Thử thách bản lĩnh chỉ huy — thích ứng với mọi chiến thuật bất ngờ!\""
		_detail_skill_name.text = "★ Kỹ năng: ??? (Bí mật)"
		_detail_skill_phase.text = "[ Lộ diện khi Dàn trận ]"
		_detail_skill_desc.text = "Hệ thống sẽ bốc ngẫu nhiên 1 trong 6 Chỉ huy hạm đội. Danh tính, kỹ năng đặc trưng và hạm đội 3D sẽ chỉ lộ diện khi bước vào màn Xếp Đội Hình!"
		_detail_diff_lbl.text = "Độ khó: ????? (Ngẫu nhiên)"
	else:
		var cmd := GameConstants.get_commander(cmd_id)
		accent = cmd["accentColor"]
		stats = cmd.get("stats", {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 75, "defense": 75, "tactics": 75})
		_detail_name.text = String(cmd["name"]).to_upper()
		_detail_name.add_theme_color_override("font_color", ThemeHelper.COL_TEXT)
		_detail_title_faction.text = "%s  •  %s" % [cmd["title"], cmd["faction"]]
		_detail_quote.text = String(cmd["quote"])
		_detail_skill_name.text = "★ Kỹ năng: " + String(cmd["skillName"])
		_detail_skill_phase.text = "[ %s ]" % cmd["phaseLabel"]
		_detail_skill_desc.text = String(cmd["description"])
		var stars_n := clampi(int(stats.get("difficultyStars", 3)), 1, 5)
		var stars_str := "★".repeat(stars_n) + "○".repeat(5 - stars_n)
		_detail_diff_lbl.text = "Độ khó: %s (%s)" % [stars_str, String(stats.get("difficulty", "Trung bình"))]

	_detail_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.10, 0.18, 0.97), accent, 16, 2))
	ThemeHelper.style_button(_confirm_btn, accent, true)

	# Reset stat bars to 0 before animated fill
	for key in _stat_bars.keys():
		(_stat_bars[key] as ProgressBar).value = 0.0
		(_stat_val_lbls[key] as Label).text = "?" if is_random else "0"

	# Hide original card while spotlight copy flies out of its slot inside a plain Control wrapper
	card.modulate.a = 0.0

	if _flying_holder != null and is_instance_valid(_flying_holder):
		_flying_holder.queue_free()
	_flying_holder = Control.new()
	_flying_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flying_holder.position = _origin_rect.position
	_flying_holder.size = _origin_rect.size
	_overlay_root.add_child(_flying_holder)

	_flying_card = _create_random_card(false) if is_random else _create_commander_card(cmd_id, false)
	_flying_card.add_theme_stylebox_override("panel", _make_card_style(accent, true))
	_flying_card.custom_minimum_size = Vector2.ZERO
	_flying_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flying_holder.add_child(_flying_card)

	var vp := _overlay_root.size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = get_viewport().get_visible_rect().size
	var total_w := minf(vp.x - 64.0, 1060.0)
	var panel_h := minf(vp.y - 64.0, 560.0)
	var start_x := (vp.x - total_w) * 0.5
	var start_y := (vp.y - panel_h) * 0.5

	var spotlight_w := minf(310.0, total_w * 0.31)
	var spotlight_pos := Vector2(start_x, start_y)
	var spotlight_size := Vector2(spotlight_w, panel_h)

	var detail_w := total_w - spotlight_w - 20.0
	var detail_target_pos := Vector2(start_x + spotlight_w + 20.0, start_y)
	_detail_panel.custom_minimum_size = Vector2(detail_w, panel_h)
	_detail_panel.size = Vector2(detail_w, panel_h)
	_detail_panel.position = detail_target_pos + Vector2(64.0, 0.0)
	_detail_panel.modulate = Color(1, 1, 1, 0)

	_backdrop.modulate = Color(1, 1, 1, 0)
	_overlay_root.visible = true

	if is_random:
		AudioManager.play_sfx("splash", 1.8, -12.0)
	else:
		AudioManager.play_commander_voice(cmd_id, "select")

	# Animate backdrop fade + card glide to spotlight + dossier slide-in + stat bars filling!
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 1.0, 0.26)
	tw.tween_property(_flying_holder, "position", spotlight_pos, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_flying_holder, "size", spotlight_size, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_detail_panel, "position", detail_target_pos, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_detail_panel, "modulate:a", 1.0, 0.28)

	for key in _stat_bars.keys():
		var target_val := float(stats.get(key, 75))
		var pb: ProgressBar = _stat_bars[key]
		var vl: Label = _stat_val_lbls[key]
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(pb):
				pb.value = v
			if is_instance_valid(vl):
				vl.text = "?" if is_random else str(int(round(v)))
		, 0.0, target_val, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	await tw.finished
	_animating = false

func _close_detail_view() -> void:
	if _animating or not _overlay_root.visible:
		return
	_animating = true

	var target_rect := _origin_rect
	if _origin_card != null and is_instance_valid(_origin_card):
		target_rect = _origin_card.get_global_rect()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_detail_panel, "position:x", _detail_panel.position.x + 64.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_detail_panel, "modulate:a", 0.0, 0.20)
	tw.tween_property(_backdrop, "modulate:a", 0.0, 0.28)
	if _flying_holder != null and is_instance_valid(_flying_holder):
		tw.tween_property(_flying_holder, "position", target_rect.position, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_flying_holder, "size", target_rect.size, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	await tw.finished

	_overlay_root.visible = false
	if _flying_holder != null and is_instance_valid(_flying_holder):
		_flying_holder.queue_free()
		_flying_holder = null
	_flying_card = null

	if _origin_card != null and is_instance_valid(_origin_card):
		_origin_card.modulate.a = 1.0
		_origin_card.pivot_offset = _origin_card.size * 0.5
		_origin_card.scale = Vector2(0.96, 0.96)
		var settle := create_tween()
		settle.tween_property(_origin_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_origin_card = null
	_selected_id = ""
	_animating = false

func _update_card_widths() -> void:
	if _cards_scroll == null or _cards.is_empty():
		return
	var sep := 14.0
	var avail_w := maxf(640.0, _cards_scroll.size.x - 4.0)
	var card_w := floorf((avail_w - sep * 4.0) / 5.0)
	for card in _cards.values():
		var pc := card as PanelContainer
		if pc != null:
			pc.custom_minimum_size.x = card_w

func _get_header_text() -> String:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return "CHỌN CHỈ HUY — NGƯỜI CHƠI %d" % (_selecting_player + 1)
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		return "CHỌN CHỈ HUY — PHÒNG [%s]" % GameState.online_room_code
	return "CHỌN CHỈ HUY HẠM ĐỘI"

func _on_confirm() -> void:
	if _selected_id == "" or _animating:
		return
	var is_random := (_selected_id == "__RANDOM__")
	var final_id := _selected_id
	if is_random:
		var pool: Array = GameConstants.COMMANDER_ORDER
		final_id = String(pool[randi_range(0, pool.size() - 1)])

	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		GameState.commanders[0] = final_id
		GameState.commander_was_random[0] = is_random
		GameState.commanders[1] = TacticalAI.pick_ai_commander()
		GameState.active_setup_player = 0
		GameState.go_to_scene("res://scenes/deploy_scene.tscn")

	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		GameState.commanders[_selecting_player] = final_id
		GameState.commander_was_random[_selecting_player] = is_random
		if _selecting_player == 0:
			_selecting_player = 1
			_header_lbl.text = _get_header_text()
			await _close_detail_view()
		else:
			GameState.active_setup_player = 0
			GameState.go_to_scene("res://scenes/deploy_scene.tscn")

	elif GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		var my_idx := GameState.get_my_index()
		GameState.commanders[my_idx] = final_id
		GameState.commander_was_random[my_idx] = is_random
		NetworkManager.send_message("SELECT_COMMANDER", {"commanderId": final_id})
		GameState.active_setup_player = my_idx
		GameState.go_to_scene("res://scenes/deploy_scene.tscn")
