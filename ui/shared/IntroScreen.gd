extends CanvasLayer

signal intro_finished

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")
const BuildInfoClass = preload("res://core/BuildInfo.gd")

var _backdrop: ColorRect = null
var _center_card: PanelContainer = null
var _emblem_tex: TextureRect = null
var _content_box: VBoxContainer = null
var _hint_label: Label = null
var _active: bool = false
var _finished: bool = false
var _anim_tween: Tween = null
var _token: int = 0

func _ready() -> void:
	layer = 30
	visible = false
	_build_ui()

func _is_mobile_active() -> bool:
	var pc: Node = get_node_or_null("/root/PlatformConfig")
	if pc != null and pc.has_method("is_mobile_ui_active"):
		return bool(pc.call("is_mobile_ui_active"))
	return OS.get_name() == "Android" or OS.get_environment("MAGNATA_FORCE_MOBILE") == "1"

func _build_ui() -> void:
	var is_mobile: bool = _is_mobile_active()
	var bold_font: SystemFont = UIStyleTokens.create_bold_font()

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color("#09140E")
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var border_margin: MarginContainer = MarginContainer.new()
	border_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad: int = 16 if is_mobile else 36
	border_margin.add_theme_constant_override("margin_left", pad)
	border_margin.add_theme_constant_override("margin_right", pad)
	border_margin.add_theme_constant_override("margin_top", pad)
	border_margin.add_theme_constant_override("margin_bottom", pad)
	add_child(border_margin)

	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame_sb: StyleBoxFlat = UIStyleTokens.make_panel_style("#0B1710", "#D4AF37", 18, 2)
	frame_sb.bg_color = Color(0.043, 0.090, 0.063, 0.94)
	frame.add_theme_stylebox_override("panel", frame_sb)
	border_margin.add_child(frame)

	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(center)

	_center_card = PanelContainer.new()
	_center_card.custom_minimum_size = Vector2(420.0 if is_mobile else 540.0, 0.0)
	var card_sb: StyleBoxFlat = StyleBoxFlat.new()
	card_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_center_card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_center_card)

	_content_box = VBoxContainer.new()
	_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_theme_constant_override("separation", 14 if is_mobile else 16)
	_center_card.add_child(_content_box)

	var emblem_dim: float = 176.0 if is_mobile else 220.0
	_emblem_tex = TextureRect.new()
	_emblem_tex.custom_minimum_size = Vector2(emblem_dim, emblem_dim)
	_emblem_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem_tex.pivot_offset = Vector2(emblem_dim * 0.5, emblem_dim * 0.5)
	if ResourceLoader.exists("res://assets/brand/magnata_emblem.png"):
		_emblem_tex.texture = load("res://assets/brand/magnata_emblem.png") as Texture2D
	_content_box.add_child(_emblem_tex)

	var title_lbl: Label = Label.new()
	title_lbl.text = "MAGNATA DO PAMPA"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if bold_font != null:
		title_lbl.add_theme_font_override("font", bold_font)
	title_lbl.add_theme_font_size_override("font_size", 30 if is_mobile else 42)
	title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	_content_box.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Estância & Negócios • Rio Grande do Sul"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 15 if is_mobile else 18)
	sub_lbl.add_theme_color_override("font_color", Color("#B9DBC8"))
	_content_box.add_child(sub_lbl)

	var ver_info: Dictionary = BuildInfoClass.load_version_info()
	var ver_lbl: Label = Label.new()
	ver_lbl.text = "Build %s" % BuildInfoClass.get_display_version(ver_info)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_font_size_override("font_size", 12 if is_mobile else 13)
	ver_lbl.add_theme_color_override("font_color", Color("#7FA38E"))
	_content_box.add_child(ver_lbl)

	_hint_label = Label.new()
	_hint_label.text = "Toque ou pressione qualquer tecla para continuar"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 12 if is_mobile else 13)
	_hint_label.add_theme_color_override("font_color", Color("#8AB09B"))
	_content_box.add_child(_hint_label)

func play_intro() -> void:
	if DisplayServer.get_name() == "headless":
		visible = false
		_active = false
		_finished = true
		intro_finished.emit()
		return
	_token += 1
	var my_tok: int = _token
	_finished = false
	_active = true
	visible = true
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	if _backdrop != null:
		_backdrop.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _content_box != null:
		_content_box.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if _emblem_tex != null:
		_emblem_tex.scale = Vector2(0.84, 0.84)

	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	if _content_box != null:
		_anim_tween.tween_property(_content_box, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _emblem_tex != null:
		_anim_tween.tween_property(_emblem_tex, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(2.15).timeout
	if not is_inside_tree() or my_tok != _token or _finished:
		return
	_dismiss_intro(0.45)

func _input(event: InputEvent) -> void:
	if not _active or _finished:
		return
	var triggered: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed:
			triggered = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			triggered = true
	elif event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			triggered = true
	if triggered:
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		skip_intro()

func skip_intro() -> void:
	_dismiss_intro(0.18)

func _dismiss_intro(fade_sec: float) -> void:
	if _finished:
		return
	_finished = true
	_token += 1
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	if not is_inside_tree():
		_active = false
		visible = false
		intro_finished.emit()
		return
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	if _backdrop != null:
		_anim_tween.tween_property(_backdrop, "modulate:a", 0.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if _content_box != null:
		_anim_tween.tween_property(_content_box, "modulate:a", 0.0, fade_sec * 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _anim_tween.finished
	if not is_inside_tree():
		return
	_active = false
	visible = false
	intro_finished.emit()
