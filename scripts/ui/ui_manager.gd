class_name UIManager
extends CanvasLayer
## UIManager builds and owns every 2D layer in RUDRA: HUD, subtitles &
## dialogue, choices, phone calls, clue cards, notebook, pause menu,
## title screen, death screen, ending screen, chapter cards and fades.
## It knows ContentDB/GameState (read-only) and asks Game to do the rest.

signal _line_advanced
signal _menu_action(action)

const C_BG := Color(0.035, 0.045, 0.065, 0.95)
const C_PANEL := Color(0.05, 0.06, 0.085, 0.92)
const C_GOLD := Color(0.92, 0.79, 0.52)
const C_TEXT := Color(0.9, 0.89, 0.85)
const C_MUTED := Color(0.62, 0.65, 0.7)
const C_DIM := Color(0.42, 0.45, 0.5)
const C_RED := Color(0.88, 0.34, 0.28)
const C_GREEN := Color(0.58, 0.83, 0.64)

const CAT_COLORS := {
	"Testimony": Color(0.92, 0.79, 0.52),
	"Document": Color(0.62, 0.82, 0.86),
	"Object": Color(0.82, 0.84, 0.88),
	"Recording": Color(0.9, 0.62, 0.46),
	"Photograph": Color(0.76, 0.68, 0.9),
	"Memory": Color(0.96, 0.86, 0.62),
}

const CONTROLS_TEXT := "WASD — walk      Shift — run      Ctrl — crouch / quiet steps      F — flashlight\nE — interact / advance text      Tab — notebook      Esc — pause"

var _root: Control
var _serif: Font
var _time: float = 0.0

# ---- HUD
var _hud: Control
var _crosshair: ColorRect
var _prompt: Label
var _obj_time: Label
var _obj_title: Label
var _obj_text: Label
var _hint: Label
var _hint_time: float = -1.0
var _clue_panel: PanelContainer
var _clue_header: Label
var _clue_title: Label
var _clue_summary: Label
var _clue_until_ms: int = 0
var _toast_label: Label
var _toast_until_ms: int = 0
var _vignette_mat: ShaderMaterial
var _call_panel: PanelContainer
var _call_label: Label

# ---- Dialogue
var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: RichTextLabel
var _dlg_hint: Label
var _dialogue_active: bool = false
var _line_active: bool = false
var _opened_ms: int = 0
var _reveal_chars: float = 0.0
var _line_chars: int = 0

# ---- Choices
var _choices_panel: PanelContainer
var _choices_box: VBoxContainer
var _choices_active: bool = false

# ---- Chapter card
var _card_layer: Control
var _card_bg: ColorRect
var _card_box: VBoxContainer
var _card_kicker: Label
var _card_time: Label
var _card_title: Label
var _card_active: bool = false

# ---- Fade
var _fade_rect: ColorRect

# ---- Notebook
var _nb_open: bool = false
var _notebook: Control
var _nb_tab: String = "Clues"
var _nb_selected_clue: String = ""
var _nb_list_scroll: ScrollContainer
var _nb_list_box: VBoxContainer
var _nb_sep: VSeparator
var _nb_detail: ScrollContainer
var _nb_detail_box: VBoxContainer
var _nb_tab_buttons: Dictionary = {}
var _nb_count: Label
var _nb_ded_choice: Dictionary = {}
var _nb_ded_wrong: Dictionary = {}

# ---- Pause / death / ending / title
var _pause_open: bool = false
var _pause_layer: Control
var _pause_resume: Button
var _death_open: bool = false
var _death_layer: Control
var _death_kicker: Label
var _death_title: Label
var _death_cause: Label
var _death_hint: Label
var _death_clue: Label
var _death_retry: Button
var _ending_open: bool = false
var _ending_layer: Control
var _ending_type: Label
var _ending_title: Label
var _ending_subtitle: Label
var _ending_paras: VBoxContainer
var _ending_stats: Label
var _ending_seen: Label
var _ending_retry: Button
var _ending_title_button: Button
var _ending_again: Button
var _ending_help: Button
var _title_open: bool = false
var _title_layer: Control
var _title_continue: Button
var _title_new: Button
var _title_help: Button
var _title_seen: Label

var _flow_block: int = 0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Georgia", "Times New Roman", "DejaVu Serif", "serif"])
	sf.font_weight = 500
	_serif = sf

	_build_hud()
	_build_dialogue()
	_build_choices()
	_build_notebook()
	_build_pause()
	_build_death()
	_build_ending()
	_build_title()
	_build_card()
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.modulate.a = 0.0

	EventBus.prompt_changed.connect(set_prompt)
	EventBus.toast.connect(toast)


# =====================================================================
#  Construction helpers
# =====================================================================
func _flat(bg: Color, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad: int = 16, margin: int = 0, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(border_w)
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + margin
	s.content_margin_right = pad + margin
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


func _panel(bg: Color = C_PANEL, border: Color = Color(0.5, 0.42, 0.28, 0.35), pad: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(bg, border, 1, pad))
	return p


func _label(text: String, size: int, color: Color = C_TEXT, serif: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if serif:
		l.add_theme_font_override("font", _serif)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _wrapped_label(text: String, size: int, color: Color, width: float, serif: bool = false) -> Label:
	var l := _label(text, size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


func _style_button(btn: Button, accent: bool = false, font_size: int = 19) -> Button:
	var normal_bg := Color(0.16, 0.12, 0.08, 0.95) if accent else Color(0.09, 0.1, 0.13, 0.95)
	var hover_bg := Color(0.28, 0.21, 0.12, 0.98) if accent else Color(0.15, 0.17, 0.21, 0.98)
	var press_bg := Color(0.36, 0.27, 0.14, 1.0) if accent else Color(0.2, 0.22, 0.27, 1.0)
	var border := Color(0.75, 0.6, 0.36, 0.6) if accent else Color(0.42, 0.45, 0.5, 0.35)
	var font_col := C_GOLD if accent else Color(0.86, 0.85, 0.82)
	btn.add_theme_stylebox_override("normal", _flat(normal_bg, border, 1, 12, 6))
	btn.add_theme_stylebox_override("hover", _flat(hover_bg, border, 1, 12, 6))
	btn.add_theme_stylebox_override("pressed", _flat(press_bg, C_GOLD, 1, 12, 6))
	btn.add_theme_stylebox_override("focus", _flat(Color(0, 0, 0, 0), Color(0.85, 0.72, 0.48, 0.7), 1, 12, 6))
	btn.add_theme_stylebox_override("disabled", _flat(Color(0.07, 0.08, 0.1, 0.7), Color(0.3, 0.32, 0.36, 0.4), 1, 12, 6))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.78))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.93, 0.78))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.78))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.5, 0.54))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return btn


func _button(text: String, min_width: float = 0.0, accent: bool = false, font_size: int = 19) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 0)
	_style_button(b, accent, font_size)
	return b


func _overlay(bg: Color) -> Control:
	var c := Control.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg_rect := ColorRect.new()
	bg_rect.color = bg
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg_rect)
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	return c


func _centered_column(parent: Control, width: float) -> VBoxContainer:
	var cc := CenterContainer.new()
	parent.add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size.x = width
	vb.add_theme_constant_override("separation", 12)
	cc.add_child(vb)
	vb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return vb


func _spacer(parent: Node, height: float) -> void:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, height)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)


# =====================================================================
#  HUD
# =====================================================================
func _build_hud() -> void:
	_hud = Control.new()
	add_child(_hud)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Dread vignette (driven by threat in _process)
	var vig := ColorRect.new()
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.color = Color(1, 1, 1, 1)
	_hud.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = load("res://assets/shaders/vignette.gdshader")
	vig.material = _vignette_mat

	# Crosshair
	_crosshair = ColorRect.new()
	_crosshair.color = Color(1, 1, 1, 0.65)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_crosshair)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -3
	_crosshair.offset_right = 3
	_crosshair.offset_top = -3
	_crosshair.offset_bottom = 3

	# Objective panel (top-left)
	var obj_panel := _panel(C_BG, Color(0.5, 0.42, 0.28, 0.25), 16)
	_hud.add_child(obj_panel)
	obj_panel.anchor_left = 0.0
	obj_panel.anchor_right = 0.0
	obj_panel.anchor_top = 0.0
	obj_panel.anchor_bottom = 0.0
	obj_panel.offset_left = 22
	obj_panel.offset_top = 20
	obj_panel.offset_right = 22
	obj_panel.offset_bottom = 20
	obj_panel.grow_horizontal = Control.GROW_DIRECTION_END
	obj_panel.grow_vertical = Control.GROW_DIRECTION_END
	var obj_vb := VBoxContainer.new()
	obj_vb.add_theme_constant_override("separation", 4)
	obj_panel.add_child(obj_vb)
	_obj_time = _label("11:42 PM  ·  CASE 07 — NILAYA SANDS", 13, C_GOLD)
	obj_vb.add_child(_obj_time)
	_obj_title = _label("THE ARRIVAL", 23, C_TEXT, true)
	obj_vb.add_child(_obj_title)
	_obj_text = _wrapped_label("...", 17, Color(0.84, 0.85, 0.87), 360.0)
	obj_vb.add_child(_obj_text)

	# Clue card (top-right)
	_clue_panel = _panel(C_BG, Color(0.75, 0.6, 0.36, 0.55), 16)
	_hud.add_child(_clue_panel)
	_clue_panel.anchor_left = 1.0
	_clue_panel.anchor_right = 1.0
	_clue_panel.anchor_top = 0.0
	_clue_panel.anchor_bottom = 0.0
	_clue_panel.offset_left = -396
	_clue_panel.offset_right = -22
	_clue_panel.offset_top = 22
	_clue_panel.offset_bottom = 22
	_clue_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clue_panel.grow_vertical = Control.GROW_DIRECTION_END
	var clue_vb := VBoxContainer.new()
	clue_vb.add_theme_constant_override("separation", 4)
	_clue_panel.add_child(clue_vb)
	_clue_header = _label("NEW CLUE", 12, C_GOLD)
	clue_vb.add_child(_clue_header)
	_clue_title = _label("", 22, C_TEXT, true)
	clue_vb.add_child(_clue_title)
	_clue_summary = _wrapped_label("", 15, Color(0.8, 0.81, 0.84), 336.0)
	clue_vb.add_child(_clue_summary)
	_clue_panel.visible = false

	# Call banner (top-center)
	_call_panel = _panel(Color(0.09, 0.06, 0.05, 0.96), Color(0.75, 0.6, 0.36, 0.7), 12)
	_hud.add_child(_call_panel)
	_call_panel.anchor_left = 0.5
	_call_panel.anchor_right = 0.5
	_call_panel.anchor_top = 0.0
	_call_panel.anchor_bottom = 0.0
	_call_panel.offset_left = -190
	_call_panel.offset_right = 190
	_call_panel.offset_top = 22
	_call_panel.offset_bottom = 22
	_call_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_call_panel.grow_vertical = Control.GROW_DIRECTION_END
	_call_label = _label("INCOMING CALL", 17, C_GOLD)
	_call_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call_panel.add_child(_call_label)
	_call_panel.visible = false

	# Toast (center, under call banner)
	_toast_label = _label("", 18, C_GOLD)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_toast_label)
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_top = 0.0
	_toast_label.anchor_bottom = 0.0
	_toast_label.offset_left = -360
	_toast_label.offset_right = 360
	_toast_label.offset_top = 104
	_toast_label.offset_bottom = 136
	_toast_label.modulate.a = 0.0

	# Interaction prompt (bottom-center)
	_prompt = _label("", 22, C_GOLD)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_prompt.add_theme_constant_override("shadow_offset_x", 1)
	_prompt.add_theme_constant_override("shadow_offset_y", 2)
	_hud.add_child(_prompt)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -420
	_prompt.offset_right = 420
	_prompt.offset_top = -66
	_prompt.offset_bottom = -26

	# Controls hint (bottom-left, fades after a while)
	_hint = _label(CONTROLS_TEXT.replace("\n", "     "), 13, Color(0.7, 0.72, 0.76, 0.85))
	_hint.modulate.a = 0.0
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_hud.add_child(_hint)
	_hint.anchor_left = 0.0
	_hint.anchor_right = 0.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 22
	_hint.offset_right = 700
	_hint.offset_top = -34
	_hint.offset_bottom = -12


func set_prompt(text: String) -> void:
	_prompt.text = text
	_crosshair.color = C_GOLD if text != "" else Color(1, 1, 1, 0.65)
	_crosshair.offset_left = -4 if text != "" else -3
	_crosshair.offset_right = 4 if text != "" else 3
	_crosshair.offset_top = -4 if text != "" else -3
	_crosshair.offset_bottom = 4 if text != "" else 3


func set_objective(info: Dictionary, text: String) -> void:
	if info.is_empty():
		return
	_obj_time.text = "%s  ·  CASE 07 — NILAYA SANDS" % str(info.get("time", ""))
	_obj_title.text = str(info.get("title", ""))
	_obj_text.text = text


func show_hud(on: bool) -> void:
	_hud.visible = on
	if on and _hint_time < 0.0:
		_hint_time = _time


func toast(text: String, duration: float = 3.0) -> void:
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	_toast_until_ms = Time.get_ticks_msec() + int(duration * 1000.0)


func show_clue_card(clue_id: String) -> void:
	var c := ContentDB.clue(clue_id)
	if c.is_empty():
		return
	_clue_header.text = "NEW CLUE  ·  %s" % str(c.get("category", "")).to_upper()
	_clue_header.add_theme_color_override("font_color", CAT_COLORS.get(str(c.get("category", "")), C_GOLD))
	_clue_title.text = str(c.get("title", ""))
	_clue_summary.text = str(c.get("summary", ""))
	_clue_panel.visible = true
	_clue_panel.modulate.a = 1.0
	_clue_until_ms = Time.get_ticks_msec() + 5200


func show_call_banner(caller: String) -> void:
	_call_label.text = "INCOMING CALL  —  %s" % caller.to_upper()
	_call_panel.visible = true


func hide_call_banner() -> void:
	_call_panel.visible = false


# =====================================================================
#  Dialogue & choices
# =====================================================================
func _build_dialogue() -> void:
	_dlg_panel = _panel(C_BG, Color(0.5, 0.42, 0.28, 0.35), 22)
	add_child(_dlg_panel)
	_dlg_panel.anchor_left = 0.5
	_dlg_panel.anchor_right = 0.5
	_dlg_panel.anchor_top = 1.0
	_dlg_panel.anchor_bottom = 1.0
	_dlg_panel.offset_left = -480
	_dlg_panel.offset_right = 480
	_dlg_panel.offset_top = -236
	_dlg_panel.offset_bottom = -40
	_dlg_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_panel.add_child(vb)
	_dlg_speaker = _label("", 17, C_GOLD)
	vb.add_child(_dlg_speaker)
	_dlg_text = RichTextLabel.new()
	_dlg_text.bbcode_enabled = true
	_dlg_text.fit_content = true
	_dlg_text.scroll_active = false
	_dlg_text.custom_minimum_size = Vector2(900, 92)
	_dlg_text.add_theme_font_size_override("normal_font_size", 24)
	_dlg_text.add_theme_color_override("default_color", C_TEXT)
	_dlg_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_dlg_text)
	_dlg_hint = _label("E / Space / click  ▸", 13, C_DIM)
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_dlg_hint)
	_dlg_panel.visible = false


func _build_choices() -> void:
	_choices_panel = _panel(C_BG, Color(0.75, 0.6, 0.36, 0.6), 22)
	add_child(_choices_panel)
	_choices_panel.anchor_left = 0.5
	_choices_panel.anchor_right = 0.5
	_choices_panel.anchor_top = 1.0
	_choices_panel.anchor_bottom = 1.0
	_choices_panel.offset_left = -470
	_choices_panel.offset_right = 470
	_choices_panel.offset_top = -420
	_choices_panel.offset_bottom = -40
	_choices_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 10)
	_choices_panel.add_child(_choices_box)
	_choices_panel.visible = false


func play_dialogue(lines: Array) -> void:
	if lines.is_empty():
		return
	_dialogue_active = true
	_refresh_modal()
	_dlg_panel.visible = true
	for line in lines:
		await _show_line(str(line[0]), str(line[1]))
	_dlg_panel.visible = false
	_dialogue_active = false
	_line_active = false
	_refresh_modal()
	Game.lock_input(0.2)


func _show_line(speaker: String, text: String) -> void:
	_dlg_speaker.visible = speaker != ""
	_dlg_speaker.text = speaker.to_upper()
	if speaker == "":
		_dlg_text.text = "[i][color=#b9b4a8]%s[/color][/i]" % text
	else:
		_dlg_text.text = text
	_dlg_text.visible_characters = 0
	_reveal_chars = 0.0
	_line_chars = 0
	_dlg_hint.modulate.a = 0.0
	_line_active = true
	_opened_ms = Time.get_ticks_msec()
	await get_tree().process_frame
	_line_chars = _dlg_text.get_total_character_count()
	await _line_advanced
	_line_active = false


func present_choices(title: String, options: Array) -> String:
	for c in _choices_box.get_children():
		c.queue_free()
	if title != "":
		var tl := _wrapped_label(title, 22, C_TEXT, 880.0, true)
		_choices_box.add_child(tl)
		_spacer(_choices_box, 4)
	var first_enabled: Button = null
	for opt in options:
		var enabled := bool(opt.get("enabled", true))
		var txt := str(opt.get("text", ""))
		if not enabled and str(opt.get("note", "")) != "":
			txt += "   (%s)" % str(opt["note"])
		var btn := _button(txt, 880.0, false, 19)
		btn.disabled = not enabled
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var opt_id := str(opt.get("id", ""))
		btn.pressed.connect(_on_choice_pressed.bind(opt_id))
		_choices_box.add_child(btn)
		if enabled and first_enabled == null:
			first_enabled = btn
	_choices_active = true
	_choices_panel.visible = true
	_refresh_modal()
	_opened_ms = Time.get_ticks_msec()
	if first_enabled != null:
		first_enabled.grab_focus()
	var picked: String = await _menu_action
	_choices_panel.visible = false
	_choices_active = false
	_refresh_modal()
	Game.lock_input(0.2)
	return picked


func _on_choice_pressed(opt_id: String) -> void:
	_menu_action.emit(opt_id)


func _advance_dialogue() -> void:
	if _reveal_chars < float(_line_chars):
		_reveal_chars = float(_line_chars)
		_dlg_text.visible_characters = _line_chars
	else:
		_line_advanced.emit()


# =====================================================================
#  Notebook
# =====================================================================
func _build_notebook() -> void:
	_notebook = _overlay(Color(0, 0, 0, 0.72))
	var col := _centered_column(_notebook, 1140.0)
	var panel := _panel(Color(0.045, 0.05, 0.07, 0.98), Color(0.6, 0.5, 0.32, 0.55), 22)
	col.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var title := _label("RUDRA'S NOTEBOOK", 28, C_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_nb_count = _label("", 15, C_MUTED)
	_nb_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nb_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_nb_count)
	var close_btn := _button("[Tab] Close", 130.0, true, 15)
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.pressed.connect(close_notebook)
	head.add_child(close_btn)

	vb.add_child(HSeparator.new())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)

	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size.x = 190
	tabs.add_theme_constant_override("separation", 8)
	body.add_child(tabs)
	for tab_name in ["Clues", "Timeline", "Deductions", "People", "Memories", "Find Help"]:
		var tb := _button(tab_name.to_upper(), 190.0, false, 17)
		tb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.pressed.connect(_on_nb_tab.bind(tab_name))
		tabs.add_child(tb)
		_nb_tab_buttons[tab_name] = tb
	var tip := _wrapped_label("Solve a deduction to prove what the evidence means. FIND HELP holds real-world steps for when a picture or video is shared without consent.", 13, C_DIM, 180.0)
	tip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tip.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tabs.add_child(tip)

	_nb_list_scroll = ScrollContainer.new()
	_nb_list_scroll.custom_minimum_size.x = 330
	_nb_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nb_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_nb_list_scroll)
	_nb_list_box = VBoxContainer.new()
	_nb_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_list_box.add_theme_constant_override("separation", 6)
	_nb_list_scroll.add_child(_nb_list_box)

	_nb_sep = VSeparator.new()
	body.add_child(_nb_sep)

	_nb_detail = ScrollContainer.new()
	_nb_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nb_detail.custom_minimum_size.x = 520
	_nb_detail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_nb_detail)
	_nb_detail_box = VBoxContainer.new()
	_nb_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_detail_box.add_theme_constant_override("separation", 10)
	_nb_detail.add_child(_nb_detail_box)

	# Keep the notebook tall enough regardless of content.
	panel.custom_minimum_size = Vector2(1130, 600)
	# FIND HELP can be opened from the title, pause and ending screens too, so the
	# notebook always draws above those layers.
	_notebook.z_index = 20


func open_notebook(tab: String = "") -> void:
	if _nb_open:
		return
	_nb_open = true
	_nb_ded_wrong.clear()
	if tab != "":
		_nb_tab = tab
	_notebook.visible = true
	_refresh_modal()
	AudioDirector.sfx("paper", -6.0)
	_rebuild_notebook()


func close_notebook() -> void:
	if not _nb_open:
		return
	_nb_open = false
	_notebook.visible = false
	_refresh_modal()
	AudioDirector.sfx("click", -10.0)
	Game.lock_input(0.2)
	# The notebook can sit on top of the title, pause or ending screens; hand
	# keyboard focus back to the screen underneath when it closes.
	if _ending_open:
		if _ending_again.visible:
			_ending_again.grab_focus()
		elif _ending_retry.visible:
			_ending_retry.grab_focus()
	elif _pause_open:
		_pause_resume.grab_focus()
	elif _title_open:
		if _title_continue.visible:
			_title_continue.grab_focus()
		else:
			_title_new.grab_focus()


func _on_nb_tab(tab_name: String) -> void:
	_nb_tab = tab_name
	AudioDirector.sfx("click", -12.0)
	_rebuild_notebook()


func _nb_rtl(text: String, size: int = 19, width: float = 540.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = width
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", C_TEXT)
	r.text = text
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _rebuild_notebook() -> void:
	if not _nb_open:
		return
	for key in _nb_tab_buttons.keys():
		_style_button(_nb_tab_buttons[key], key == _nb_tab, 17)
	_nb_count.text = "Clues %d / %d   ·   Deductions %d / %d" % [GameState.clues.size(), GameState.total_clues(), GameState.deductions.size(), ContentDB.all_deductions().size()]
	for c in _nb_list_box.get_children():
		_nb_list_box.remove_child(c)
		c.queue_free()
	for c in _nb_detail_box.get_children():
		_nb_detail_box.remove_child(c)
		c.queue_free()
	_nb_list_scroll.visible = _nb_tab == "Clues"
	_nb_sep.visible = _nb_tab == "Clues"

	match _nb_tab:
		"Clues": _fill_clues()
		"Timeline": _fill_timeline()
		"Deductions": _fill_deductions()
		"People": _fill_people()
		"Memories": _fill_memories()
		"Find Help": _fill_help()


func _fill_clues() -> void:
	if GameState.clues.is_empty():
		_nb_detail_box.add_child(_wrapped_label("Your notebook is empty. Look around. Read what people leave behind.", 19, C_MUTED, 540.0))
		return
	if _nb_selected_clue == "" or not GameState.clues.has(_nb_selected_clue):
		_nb_selected_clue = GameState.clues[0]
	for clue_id in GameState.clues:
		var c := ContentDB.clue(clue_id)
		var cat_col: Color = CAT_COLORS.get(str(c.get("category", "")), C_GOLD)
		var btn := _button("◆  " + str(c.get("title", clue_id)), 300.0, clue_id == _nb_selected_clue, 17)
		btn.pressed.connect(_on_clue_selected.bind(clue_id))
		_nb_list_box.add_child(btn)
		# Category caption under the title
		var cat := _label(str(c.get("category", "")).to_upper() + ("   · OPTIONAL" if bool(c.get("optional", false)) else ""), 11, cat_col)
		cat.modulate.a = 0.85
		_nb_list_box.add_child(cat)
	var sel := ContentDB.clue(_nb_selected_clue)
	if sel.is_empty():
		return
	var cat_col2: Color = CAT_COLORS.get(str(sel.get("category", "")), C_GOLD)
	var body := "[font_size=26][color=#%s]%s[/color][/font_size]\n" % [cat_col2.to_html(false), str(sel.get("title", ""))]
	body += "[font_size=14][color=#9aa0aa]%s%s[/color][/font_size]\n\n" % [str(sel.get("category", "")), ("   ·   " + str(sel.get("timeline", ""))) if str(sel.get("timeline", "")) != "" else ""]
	body += "[font_size=19][color=#e6e3db]%s[/color][/font_size]" % str(sel.get("summary", ""))
	_nb_detail_box.add_child(_nb_rtl(body, 19))
	_nb_detail_box.add_child(HSeparator.new())
	var details := str(sel.get("details", ""))
	_nb_detail_box.add_child(_nb_rtl(details, 19))


func _on_clue_selected(clue_id: String) -> void:
	_nb_selected_clue = clue_id
	AudioDirector.sfx("click", -12.0)
	_rebuild_notebook()


func _fill_timeline() -> void:
	var rows := ContentDB.timeline_for(GameState.clues)
	if rows.is_empty():
		_nb_detail_box.add_child(_wrapped_label("No dates yet. Every clue you find is a place on the map of that night.", 19, C_MUTED, 840.0))
		return
	_nb_detail_box.add_child(_wrapped_label("What the evidence proves, in order.", 16, C_MUTED, 840.0))
	for row in rows:
		var c := ContentDB.clue(str(row["clue_id"]))
		var tb := "[font_size=15][color=#e8c67a]%s[/color][/font_size]\n[font_size=20][color=#e6e3db]%s[/color][/font_size]" % [str(row["text"]), str(c.get("title", ""))]
		_nb_detail_box.add_child(_nb_rtl(tb, 19, 840.0))
		_nb_detail_box.add_child(HSeparator.new())


func _fill_deductions() -> void:
	var ids: Array = ContentDB.all_deductions().keys()
	ids.sort_custom(func(a, b): return int(ContentDB.deduction(a).get("order", 0)) < int(ContentDB.deduction(b).get("order", 0)))
	_nb_detail_box.add_child(_wrapped_label("DEDUCTION BOARD", 14, C_GOLD, 840.0))
	for did in ids:
		_fill_one_deduction(str(did))


func _fill_one_deduction(did: String) -> void:
	var ded := ContentDB.deduction(did)
	if ded.is_empty():
		return
	var solved := GameState.has_deduction(did)
	var head := "[font_size=24][color=#%s]%s  ·  %s[/color][/font_size]\n[font_size=19][color=#e6e3db]%s[/color][/font_size]" % [
		"7ad6a3" if solved else "e8c67a",
		"PROVEN" if solved else "UNSOLVED",
		str(ded.get("title", "")),
		str(ded.get("title", "")),
	]
	if solved:
		var txt := head + "\n\n[font_size=19][color=#a9e2c0]%s[/color][/font_size]" % str(ded.get("success_text", ""))
		_nb_detail_box.add_child(_nb_rtl(txt, 19, 840.0))
		_nb_detail_box.add_child(HSeparator.new())
		return

	var requires: Array = ded.get("requires_clues", [])
	var missing: Array = []
	for cid in requires:
		if not GameState.has_clue(str(cid)):
			missing.append(str(cid))
	var txt2 := head
	if not missing.is_empty():
		txt2 += "\n\n[font_size=18][color=#f0a37a]Not enough evidence yet. Find:[/color][/font_size]"
		for cid in missing:
			var c := ContentDB.clue(str(cid))
			txt2 += "\n[font_size=18][color=#d9b98a]•  %s — %s[/color][/font_size]" % [str(c.get("title", cid)), str(c.get("summary", ""))]
		_nb_detail_box.add_child(_nb_rtl(txt2, 19, 840.0))
		_nb_detail_box.add_child(HSeparator.new())
		return

	txt2 += "\n\n[font_size=17][color=#9aa0aa]Evidence:[/color][/font_size]"
	for cid in requires:
		var c2 := ContentDB.clue(str(cid))
		txt2 += "\n[font_size=18][color=#bfe3c9]✓  %s[/color][/font_size]" % str(c2.get("title", cid))
	txt2 += "\n\n[font_size=17][color=#9aa0aa]Which conclusion do the pieces prove?[/color][/font_size]"
	_nb_detail_box.add_child(_nb_rtl(txt2, 19, 840.0))

	var group := ButtonGroup.new()
	var options: Dictionary = ded.get("options", {})
	var chosen: String = str(_nb_ded_choice.get(did, ""))
	var opt_keys: Array = options.keys()
	opt_keys.sort()
	for opt_key in opt_keys:
		var btn := _button(str(options[opt_key]), 830.0, chosen == str(opt_key), 18)
		btn.toggle_mode = true
		btn.button_group = group
		btn.button_pressed = chosen == str(opt_key)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(_on_ded_option.bind(did, str(opt_key)))
		_nb_detail_box.add_child(btn)

	var confirm := _button("Confirm Deduction", 830.0, true, 20)
	confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm.pressed.connect(_on_confirm_deduction.bind(did))
	_nb_detail_box.add_child(confirm)
	if _nb_ded_wrong.has(did):
		_nb_detail_box.add_child(_wrapped_label(str(_nb_ded_wrong[did]), 18, Color(0.95, 0.6, 0.5), 830.0))
	_nb_detail_box.add_child(HSeparator.new())


func _on_ded_option(did: String, opt_key: String) -> void:
	_nb_ded_choice[did] = opt_key
	AudioDirector.sfx("click", -10.0)


func _on_confirm_deduction(did: String) -> void:
	var ded := ContentDB.deduction(did)
	var chosen := str(_nb_ded_choice.get(did, ""))
	if chosen == "":
		_nb_ded_wrong[did] = "Choose a conclusion first."
		AudioDirector.sfx("click", -8.0)
		_rebuild_notebook()
		return
	if chosen == str(ded.get("correct", "")):
		_nb_ded_wrong.erase(did)
		GameState.solve_deduction(did)
		AudioDirector.sfx("clue", -2.0)
		Game.lock_input(0.15)
		toast("Deduction proven: %s" % str(ded.get("title", "")), 3.0)
	else:
		_nb_ded_wrong[did] = str(ded.get("wrong_text", "The evidence does not support that."))
		AudioDirector.sfx("click", -6.0)
	_rebuild_notebook()


func _fill_people() -> void:
	_nb_detail_box.add_child(_wrapped_label("PEOPLE OF THE CASE", 14, C_GOLD, 840.0))
	for cid in ContentDB.all_characters().keys():
		var ch := ContentDB.character(cid)
		var reveal := str(ch.get("reveal", ""))
		if reveal != "" and not GameState.has_flag(reveal):
			continue
		var txt := "[font_size=24][color=#e8c67a]%s[/color][/font_size]\n[font_size=15][color=#9aa0aa]%s[/color][/font_size]\n[font_size=19]%s[/font_size]" % [str(ch.get("name", cid)), str(ch.get("role", "")), str(ch.get("bio", ""))]
		_nb_detail_box.add_child(_nb_rtl(txt, 19, 840.0))
		_nb_detail_box.add_child(HSeparator.new())


func _fill_memories() -> void:
	_nb_detail_box.add_child(_wrapped_label(ContentDB.MEMORY_NOTE, 16, C_MUTED, 840.0))
	_spacer(_nb_detail_box, 4)
	for mid in ContentDB.all_memories().keys():
		var m := ContentDB.memory(mid)
		var done := GameState.has_flag(str(mid))
		var status := "REMEMBERED" if done else "NOT YET REMEMBERED"
		var status_col := "7ad6a3" if done else "9aa0aa"
		var optional_txt := "   ·   OPTIONAL" if bool(m.get("optional", false)) else ""
		var txt := "[font_size=14][color=#9aa0aa]%s%s[/color][/font_size]\n[font_size=23][color=#e8c67a]%s[/color][/font_size]\n[font_size=14][color=#9aa0aa]%s[/color][/font_size]\n[font_size=19][color=#%s]%s[/color][/font_size]\n[font_size=18][color=#d9d6ce]%s[/color][/font_size]" % [
			str(m.get("kicker", "")), optional_txt, str(m.get("title", mid)), str(m.get("time", "")), status_col, status, str(m.get("objective", "")),
		]
		_nb_detail_box.add_child(_nb_rtl(txt, 19, 840.0))
		_nb_detail_box.add_child(HSeparator.new())


## FIND HELP — real-world steps for someone whose picture or video has been
## recorded or shared without consent. Always available, clue or no clue.
func _fill_help() -> void:
	var cards_found := 0
	for cid in ContentDB.RED_CARD_IDS:
		if GameState.has_clue(str(cid)):
			cards_found += 1
	var head := "[font_size=14][color=#9aa0aa]REAL-WORLD SUPPORT   ·   GENERAL INFORMATION, NOT LEGAL ADVICE[/color][/font_size]\n"
	head += "[font_size=28][color=#e8c67a]FIND HELP[/color][/font_size]\n"
	head += "[font_size=20][color=#e6e3db]%s[/color][/font_size]" % ContentDB.HELP_INTRO
	_nb_detail_box.add_child(_nb_rtl(head, 19, 960.0))
	if cards_found > 0:
		_nb_detail_box.add_child(_wrapped_label("Red File cards you have read in Nilaya Sands: %d / %d. These five steps are always here, whether or not you find every card." % [cards_found, ContentDB.RED_CARD_IDS.size()], 15, C_GOLD, 960.0))
	else:
		_nb_detail_box.add_child(_wrapped_label("Amrutha's five Red File cards are hidden around Nilaya Sands, but these five steps are always here — whether or not you find them.", 15, C_GOLD, 960.0))
	_nb_detail_box.add_child(HSeparator.new())
	for step in ContentDB.HELP_STEPS:
		var txt := "[font_size=21][color=#f0b35c]%s[/color][/font_size]\n[font_size=18][color=#e6e3db]%s[/color][/font_size]" % [str(step.get("title", "")), str(step.get("text", "")).replace("\n\n", "\n")]
		_nb_detail_box.add_child(_nb_rtl(txt, 18, 960.0))
		_nb_detail_box.add_child(HSeparator.new())
	_nb_detail_box.add_child(_wrapped_label("IF YOU ARE IN DANGER RIGHT NOW, CALL 112.", 19, C_RED, 960.0))
	_spacer(_nb_detail_box, 2)
	_nb_detail_box.add_child(_wrapped_label("HELPLINES (INDIA)", 14, C_GOLD, 960.0))
	for row in ContentDB.HELP_NUMBERS:
		var line := "[font_size=20][color=#f0b35c]%s[/color][/font_size]   [font_size=17][color=#e6e3db]%s[/color][/font_size]" % [str(row.get("value", "")), str(row.get("label", ""))]
		_nb_detail_box.add_child(_nb_rtl(line, 18, 960.0))
	_nb_detail_box.add_child(HSeparator.new())
	_nb_detail_box.add_child(_wrapped_label("IF SOMEONE YOU KNOW IS TARGETED", 14, C_GOLD, 960.0))
	_nb_detail_box.add_child(_wrapped_label(ContentDB.HELP_BYSTANDERS, 18, C_TEXT, 960.0))
	_spacer(_nb_detail_box, 4)
	_nb_detail_box.add_child(_wrapped_label(ContentDB.HELP_NOTE, 14, C_DIM, 960.0))


# =====================================================================
#  Pause menu
# =====================================================================
func _build_pause() -> void:
	_pause_layer = _overlay(Color(0, 0, 0, 0.76))
	var col := _centered_column(_pause_layer, 560.0)
	var panel := _panel(C_PANEL, Color(0.6, 0.5, 0.32, 0.5), 26)
	col.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var t := _label("PAUSED", 34, C_GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sub := _label("CASE 07 — NILAYA SANDS", 14, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_spacer(vb, 6)
	_pause_resume = _button("Resume", 500.0, true, 20)
	_pause_resume.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_resume.pressed.connect(close_pause)
	vb.add_child(_pause_resume)
	var b_save := _button("Save Game (checkpoint)", 500.0, false, 19)
	b_save.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_save.pressed.connect(_on_pause_save)
	vb.add_child(b_save)
	var b_help := _button("Find Help (real-world support)", 500.0, false, 19)
	b_help.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_help.pressed.connect(_on_pause_help)
	vb.add_child(b_help)
	var b_title := _button("Return to Title", 500.0, false, 19)
	b_title.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_title.pressed.connect(_on_pause_title)
	vb.add_child(b_title)
	var b_quit := _button("Quit to Desktop", 500.0, false, 19)
	b_quit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_quit.pressed.connect(func() -> void: get_tree().quit())
	vb.add_child(b_quit)
	vb.add_child(HSeparator.new())
	var controls := _label(CONTROLS_TEXT, 15, C_MUTED)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(controls)
	_spacer(vb, 6)
	var note := _wrapped_label("RUDRA autosaves a checkpoint as you play. A death returns you to the start of the current checkpoint with everything you had then.", 13, C_DIM, 500.0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)


func open_pause() -> void:
	if _pause_open:
		return
	_pause_open = true
	_pause_layer.visible = true
	_refresh_modal()
	AudioDirector.sfx("click", -10.0)


func close_pause() -> void:
	if not _pause_open:
		return
	_pause_open = false
	_pause_layer.visible = false
	_refresh_modal()
	AudioDirector.sfx("click", -10.0)
	Game.lock_input(0.2)


func _on_pause_save() -> void:
	if not Game.in_play():
		return
	SaveSystem.save_checkpoint()
	AudioDirector.sfx("clue", -8.0)
	toast("Checkpoint saved.", 2.5)


func _on_pause_help() -> void:
	# The pause layer stays underneath; closing FIND HELP returns to it.
	open_notebook("Find Help")


func _on_pause_title() -> void:
	_pause_open = false
	_pause_layer.visible = false
	_refresh_modal()
	Game.request_title()


# =====================================================================
#  Chapter card & fades
# =====================================================================
func _build_card() -> void:
	_card_layer = Control.new()
	_card_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card_layer)
	_card_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_layer.visible = false
	_card_bg = ColorRect.new()
	_card_bg.color = Color(0.012, 0.016, 0.026, 0.94)
	_card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_layer.add_child(_card_bg)
	_card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_layer.add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 12)
	_card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(_card_box)
	_card_kicker = _label("", 16, C_GOLD)
	_card_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(_card_kicker)
	_card_time = _label("", 52, Color(0.93, 0.92, 0.88), true)
	_card_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(_card_time)
	var line := ColorRect.new()
	line.color = Color(0.7, 0.58, 0.36, 0.6)
	line.custom_minimum_size = Vector2(220, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_box.add_child(line)
	_card_title = _label("", 30, C_GOLD)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(_card_title)


func show_chapter_card(info: Dictionary, hold: float = 2.3) -> void:
	if info.is_empty():
		return
	_card_active = true
	_card_layer.visible = true
	_card_bg.modulate.a = 0.0
	_card_box.modulate.a = 0.0
	_card_kicker.text = str(info.get("kicker", ""))
	_card_time.text = str(info.get("time", ""))
	_card_title.text = str(info.get("title", ""))
	_refresh_modal()
	AudioDirector.sfx("sub_boom", -4.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card_bg, "modulate:a", 1.0, 0.5)
	tw.tween_property(_card_box, "modulate:a", 1.0, 0.7).set_delay(0.25)
	await tw.finished
	await wait(hold)
	var tw2 := create_tween()
	tw2.tween_property(_card_box, "modulate:a", 0.0, 0.45)
	await tw2.finished
	var tw3 := create_tween()
	tw3.tween_property(_card_bg, "modulate:a", 0.0, 0.55)
	await tw3.finished
	_card_layer.visible = false
	_card_active = false
	_refresh_modal()
	Game.lock_input(0.25)


func fade_out(sec: float = 0.5) -> void:
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, sec)
	await tw.finished


func fade_in(sec: float = 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, sec)
	await tw.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


# =====================================================================
#  Death screen
# =====================================================================
func _build_death() -> void:
	_death_layer = _overlay(Color(0.035, 0.008, 0.01, 0.97))
	var col := _centered_column(_death_layer, 760.0)
	var vb := col
	_death_kicker = _label("YOU DIED", 18, C_RED)
	_death_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_death_kicker)
	_death_title = _label("", 46, Color(0.94, 0.9, 0.86), true)
	_death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_death_title)
	_spacer(vb, 4)
	_death_cause = _wrapped_label("", 21, Color(0.9, 0.86, 0.83), 720.0)
	_death_cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_death_cause)
	_spacer(vb, 8)
	var hint_panel := _panel(Color(0.09, 0.06, 0.05, 0.92), Color(0.75, 0.6, 0.36, 0.5), 20)
	vb.add_child(hint_panel)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hint_panel.add_child(hv)
	var hk := _label("WHAT YOU MISSED", 14, C_GOLD)
	hk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(hk)
	_death_hint = _wrapped_label("", 20, C_TEXT, 680.0)
	_death_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(_death_hint)
	_death_clue = _label("", 15, C_MUTED)
	_death_clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(_death_clue)
	var note := _wrapped_label("This death was not random. Try again from the start of this checkpoint — your notebook, clues and deductions from then are kept.", 14, C_DIM, 700.0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)
	_spacer(vb, 8)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	_death_retry = _button("Try Again from Checkpoint", 320.0, true, 20)
	_death_retry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_retry.pressed.connect(_on_death_retry)
	hb.add_child(_death_retry)
	var b_title := _button("Return to Title", 220.0, false, 19)
	b_title.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_title.pressed.connect(_on_death_title)
	hb.add_child(b_title)


func show_death(death: Dictionary) -> String:
	_death_open = true
	_death_layer.visible = true
	_death_kicker.text = "YOU DIED"
	_death_title.text = str(death.get("title", "The dark took you"))
	_death_cause.text = str(death.get("cause", ""))
	_death_hint.text = str(death.get("hint", ""))
	var clue_id := str(death.get("hint_clue", ""))
	var c := ContentDB.clue(clue_id)
	_death_clue.text = ("Related clue: %s — %s" % [str(c.get("title", "")), str(c.get("summary", ""))]) if not c.is_empty() else ""
	_refresh_modal()
	AudioDirector.sfx("stinger", -2.0)
	_death_retry.grab_focus()
	var action: String = await _menu_action
	_death_open = false
	_death_layer.visible = false
	_refresh_modal()
	Game.lock_input(0.2)
	return action


func _on_death_retry() -> void:
	_menu_action.emit("retry_death")


func _on_death_title() -> void:
	_menu_action.emit("title")


# =====================================================================
#  Ending screen
# =====================================================================
func _build_ending() -> void:
	_ending_layer = _overlay(Color(0.018, 0.022, 0.032, 0.985))
	var col := _centered_column(_ending_layer, 880.0)
	var vb := col
	_ending_type = _label("", 16, C_GOLD)
	_ending_type.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_ending_type)
	_ending_title = _label("", 56, Color(0.95, 0.93, 0.88), true)
	_ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_ending_title)
	_ending_subtitle = _label("", 21, C_MUTED)
	_ending_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_ending_subtitle)
	var line := ColorRect.new()
	line.color = Color(0.7, 0.58, 0.36, 0.5)
	line.custom_minimum_size = Vector2(260, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(line)
	_spacer(vb, 6)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_ending_paras = VBoxContainer.new()
	_ending_paras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ending_paras.add_theme_constant_override("separation", 12)
	scroll.add_child(_ending_paras)
	_spacer(vb, 4)
	_ending_stats = _label("", 15, C_MUTED)
	_ending_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_ending_stats)
	_ending_seen = _label("", 14, C_DIM)
	_ending_seen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_ending_seen)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	_ending_retry = _button("", 360.0, true, 20)
	_ending_retry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_retry.pressed.connect(_on_ending_retry)
	hb.add_child(_ending_retry)
	_ending_again = _button("Play Again", 220.0, true, 19)
	_ending_again.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_again.pressed.connect(_on_ending_again)
	hb.add_child(_ending_again)
	_ending_title_button = _button("Return to Title", 200.0, false, 19)
	_ending_title_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title_button.pressed.connect(_on_ending_title)
	hb.add_child(_ending_title_button)
	_ending_help = _button("Find Help", 160.0, false, 18)
	_ending_help.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_help.pressed.connect(_on_ending_help)
	hb.add_child(_ending_help)


func show_ending(ending: Dictionary, stats_text: String, is_bad: bool, seen_count: int, total_endings: int) -> String:
	_ending_open = true
	_ending_layer.visible = true
	_ending_type.text = str(ending.get("type", ""))
	_ending_type.add_theme_color_override("font_color", C_RED if is_bad else C_GOLD)
	_ending_title.text = str(ending.get("title", ""))
	_ending_subtitle.text = str(ending.get("subtitle", ""))
	for c in _ending_paras.get_children():
		_ending_paras.remove_child(c)
		c.queue_free()
	for para in ending.get("body", []):
		_ending_paras.add_child(_wrapped_label(str(para), 20, Color(0.88, 0.87, 0.83), 830.0))
	_ending_stats.text = stats_text
	_ending_seen.text = "Endings discovered: %d / %d" % [seen_count, total_endings]
	_ending_retry.visible = is_bad
	_ending_retry.text = "Return to the Dining Room (try again)"
	_ending_again.visible = not is_bad
	_ending_title_button.visible = true
	_ending_help.visible = true
	_refresh_modal()
	if is_bad:
		_ending_retry.grab_focus()
	else:
		_ending_again.grab_focus()
	var action: String = await _menu_action
	_ending_open = false
	_ending_layer.visible = false
	_refresh_modal()
	Game.lock_input(0.25)
	return action


func _on_ending_retry() -> void:
	_menu_action.emit("retry_confrontation")


func _on_ending_again() -> void:
	_menu_action.emit("again")


func _on_ending_title() -> void:
	_menu_action.emit("title")


func _on_ending_help() -> void:
	open_notebook("Find Help")


# =====================================================================
#  Title screen
# =====================================================================
func _build_title() -> void:
	_title_layer = _overlay(Color(0.014, 0.02, 0.032, 1.0))
	var col := _centered_column(_title_layer, 760.0)
	var vb := col
	# Compact spacing so the whole title (with CONTINUE, FIND HELP and the
	# content warning) fits a 720-pixel-high window without being cut off.
	vb.add_theme_constant_override("separation", 8)
	var kicker := _label("A PSYCHOLOGICAL HORROR INVESTIGATION IN ONE NIGHT", 13, C_GOLD)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(kicker)
	var logo := _label("RUDRA", 92, Color(0.94, 0.92, 0.87), true)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_shadow_color", Color(0.6, 0.1, 0.08, 0.45))
	logo.add_theme_constant_override("shadow_offset_x", 0)
	logo.add_theme_constant_override("shadow_offset_y", 4)
	logo.add_theme_constant_override("shadow_outline_size", 8)
	vb.add_child(logo)
	var line := ColorRect.new()
	line.color = Color(0.7, 0.58, 0.36, 0.6)
	line.custom_minimum_size = Vector2(280, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(line)
	var case_l := _label("CASE 07  —  NILAYA SANDS", 22, C_TEXT)
	case_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(case_l)
	var ep := _label("THE LAST LAMP", 27, C_GOLD, true)
	ep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ep)
	_spacer(vb, 6)
	var blurb := _wrapped_label("Four years ago a law student died at this seaside resort and the file was closed as a tragedy. Tonight three old classmates are holding a memorial — and the lights have started turning themselves on.", 17, Color(0.8, 0.8, 0.8), 720.0)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(blurb)
	_spacer(vb, 6)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 8)
	bcol.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(bcol)
	_title_continue = _button("CONTINUE — from checkpoint", 380.0, true, 21)
	_title_continue.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_continue.pressed.connect(_on_title_pressed.bind("continue"))
	bcol.add_child(_title_continue)
	_title_new = _button("NEW CASE", 380.0, true, 21)
	_title_new.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_new.pressed.connect(_on_title_pressed.bind("new"))
	bcol.add_child(_title_new)
	_title_help = _button("FIND HELP — real-world support", 380.0, false, 18)
	_title_help.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_help.pressed.connect(_on_title_help)
	bcol.add_child(_title_help)
	var b_quit := _button("QUIT", 380.0, false, 19)
	b_quit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_quit.pressed.connect(_on_title_pressed.bind("quit"))
	bcol.add_child(b_quit)
	_spacer(vb, 2)
	_title_seen = _label("", 14, C_DIM)
	_title_seen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_seen)
	var ctrl := _label(CONTROLS_TEXT.replace("      ", "   ·   ").replace("\n", "   ·   "), 13, C_DIM)
	ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl.custom_minimum_size.x = 720
	vb.add_child(ctrl)
	var warn := _label("This story contains grief, bullying, online harassment and psychological horror. The recording is never shown or described. Deaths are scripted and never random.", 13, C_DIM)
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.custom_minimum_size.x = 700
	vb.add_child(warn)


func show_title(has_save: bool, seen_count: int, total_endings: int) -> String:
	_title_open = true
	_title_layer.visible = true
	_title_continue.visible = has_save
	_title_seen.text = "Endings discovered: %d / %d" % [seen_count, total_endings]
	_refresh_modal()
	await get_tree().process_frame
	if has_save:
		_title_continue.grab_focus()
	else:
		_title_new.grab_focus()
	var action: String = await _menu_action
	_title_open = false
	_title_layer.visible = false
	_refresh_modal()
	Game.lock_input(0.25)
	return action


func _on_title_pressed(action: String) -> void:
	AudioDirector.sfx("click", -8.0)
	_menu_action.emit(action)


func _on_title_help() -> void:
	AudioDirector.sfx("click", -8.0)
	open_notebook("Find Help")


# =====================================================================
#  Modal / flow helpers
# =====================================================================
func set_flow_block(on: bool) -> void:
	if on:
		_flow_block += 1
	else:
		_flow_block = maxi(0, _flow_block - 1)
	_refresh_modal()


func is_modal() -> bool:
	return _flow_block > 0 or _title_open or _ending_open or _death_open or _pause_open or _nb_open or _dialogue_active or _choices_active or _card_active


func _refresh_modal() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal() else Input.MOUSE_MODE_CAPTURED


# =====================================================================
#  Input
# =====================================================================
func _input(event: InputEvent) -> void:
	if _dialogue_active and not _choices_active:
		var advance := false
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				advance = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance = true
		if advance:
			get_viewport().set_input_as_handled()
			if Time.get_ticks_msec() - _opened_ms < 140:
				return
			_advance_dialogue()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			if _nb_open:
				get_viewport().set_input_as_handled()
				close_notebook()
			elif Game.in_play() and not _choices_active and not _pause_open and not _death_open and not _ending_open and not _title_open and not _card_active and not _dialogue_active and _flow_block == 0:
				get_viewport().set_input_as_handled()
				open_notebook()
		elif event.keycode == KEY_ESCAPE:
			if _nb_open:
				get_viewport().set_input_as_handled()
				close_notebook()
			elif _pause_open:
				get_viewport().set_input_as_handled()
				close_pause()
			elif Game.in_play() and not _choices_active and not _death_open and not _ending_open and not _title_open and not _card_active and not _dialogue_active and _flow_block == 0:
				get_viewport().set_input_as_handled()
				open_pause()


# =====================================================================
#  Per-frame HUD upkeep
# =====================================================================
func _process(delta: float) -> void:
	_time += delta

	# Typewriter reveal
	if _line_active and _dlg_panel.visible:
		if _reveal_chars < float(_line_chars):
			_reveal_chars = minf(float(_line_chars), _reveal_chars + delta * 68.0)
			_dlg_text.visible_characters = int(_reveal_chars)
		if _reveal_chars >= float(_line_chars):
			_dlg_hint.modulate.a = 0.55 + 0.25 * sin(_time * 4.0)

	# Dread vignette
	var threat := float(GameState.threat) / 100.0
	var pulse := 0.8 + 0.2 * sin(_time * 3.4)
	var intensity := clampf(threat * pulse, 0.0, 1.0) * 0.9
	if _vignette_mat:
		_vignette_mat.set_shader_parameter("intensity", intensity)
		_vignette_mat.set_shader_parameter("tint", Color(0.35, 0.02, 0.02) if threat > 0.72 else Color(0.04, 0.02, 0.1))

	# Clue card auto-dismiss
	if _clue_panel.visible and Time.get_ticks_msec() > _clue_until_ms:
		_clue_panel.visible = false

	# Toast
	if _toast_label.modulate.a > 0.0:
		if Time.get_ticks_msec() > _toast_until_ms:
			_toast_label.modulate.a = maxf(0.0, _toast_label.modulate.a - delta * 2.0)

	# Call banner pulse
	if _call_panel.visible:
		_call_label.modulate.a = 0.65 + 0.35 * sin(_time * 9.0)

	# Controls hint appears at start of play then fades
	if _hint_time >= 0.0 and _hud.visible:
		var since := _time - _hint_time
		if since < 1.0:
			_hint.modulate.a = since
		elif since > 18.0:
			_hint.modulate.a = maxf(0.0, _hint.modulate.a - delta * 0.5)
		else:
			_hint.modulate.a = 0.85


func reset_hint_timer() -> void:
	_hint_time = -1.0
	_hint.modulate.a = 0.0
