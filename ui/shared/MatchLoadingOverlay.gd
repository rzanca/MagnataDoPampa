extends CanvasLayer

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const PAMPA_TIPS: Array[String] = [
	"Dica do Pampa: completar um monopólio dobra o aluguel base e libera construções no grupo.",
	"Dica do Pampa: no Outono, casas e estâncias ficam 20% mais baratas para construir.",
	"Dica do Pampa: mantenha caixa vivo antes de passar por bairros nobres já construídos.",
	"Dica do Pampa: em modo Times (2x2, 3x3 ou 2x2x2), saldo e monopólios pertencem à equipe.",
	"Dica do Pampa: use Q / W (ou Tab no PC) para orbitar e alternar a câmera 3D para conferência 2D.",
	"Dica do Pampa: hipotecar um lote sem obras ajuda a evitar a falência em momentos de aperto.",
	"Dica do Pampa: nos leilões, equipes líderes dispensam lances desnecessários de aliados.",
	"Dica do Pampa: no modo Tropeiro Express, lotes recusados vão a leilão imediato!"
]

var _root_control: Control = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _progress_bar: ProgressBar = null
var _status_label: Label = null
var _tip_label: Label = null
var _fade_tween: Tween = null
var _hide_token: int = 0

func _ready() -> void:
	layer = 25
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

	_root_control = Control.new()
	_root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_control)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.031, 0.071, 0.051, 0.97)
	_root_control.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_control.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0 if is_mobile else 560.0, 0.0)
	var card_sb: StyleBoxFlat = UIStyleTokens.make_panel_style("#101D16", "#D4AF37", 18, 2)
	card_sb.shadow_size = 24
	card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	card_sb.content_margin_left = 24.0 if is_mobile else 32.0
	card_sb.content_margin_right = 24.0 if is_mobile else 32.0
	card_sb.content_margin_top = 24.0 if is_mobile else 28.0
	card_sb.content_margin_bottom = 24.0 if is_mobile else 28.0
	card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var emb: TextureRect = TextureRect.new()
	emb.custom_minimum_size = Vector2(96.0, 96.0)
	emb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/brand/magnata_emblem.png"):
		emb.texture = load("res://assets/brand/magnata_emblem.png") as Texture2D
	vb.add_child(emb)

	_title_label = Label.new()
	_title_label.text = "ESTÂNCIA DINÂMICA"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if bold_font != null:
		_title_label.add_theme_font_override("font", bold_font)
	_title_label.add_theme_font_size_override("font_size", 22 if is_mobile else 26)
	_title_label.add_theme_color_override("font_color", Color("#F5D06F"))
	vb.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Preparando a estância..."
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 14 if is_mobile else 15)
	_subtitle_label.add_theme_color_override("font_color", Color("#DCECE3"))
	vb.add_child(_subtitle_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 5.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0.0, 14.0)
	var bg_sb: StyleBoxFlat = UIStyleTokens.make_panel_style("#09110D", "#2E4A3C", 7, 1)
	var fill_sb: StyleBoxFlat = UIStyleTokens.make_panel_style("#E5BE52", "#FFF2C6", 7, 1)
	_progress_bar.add_theme_stylebox_override("background", bg_sb)
	_progress_bar.add_theme_stylebox_override("fill", fill_sb)
	vb.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.text = "Preparando tabuleiro 3D..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color("#8CE0BA"))
	vb.add_child(_status_label)

	var tip_panel: PanelContainer = PanelContainer.new()
	var tip_sb: StyleBoxFlat = UIStyleTokens.make_panel_style("#0B1610", "#294235", 10, 1)
	tip_sb.content_margin_left = 12.0
	tip_sb.content_margin_right = 12.0
	tip_sb.content_margin_top = 8.0
	tip_sb.content_margin_bottom = 8.0
	tip_panel.add_theme_stylebox_override("panel", tip_sb)
	vb.add_child(tip_panel)

	_tip_label = Label.new()
	_tip_label.text = PAMPA_TIPS[0]
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_font_size_override("font_size", 12 if is_mobile else 13)
	_tip_label.add_theme_color_override("font_color", Color("#9FB8AA"))
	tip_panel.add_child(_tip_label)

func show_loading(title: String, subtitle: String = "") -> void:
	_hide_token += 1
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _title_label != null:
		_title_label.text = title
	if _subtitle_label != null:
		_subtitle_label.text = subtitle if subtitle != "" else "Organizando escrituras e peões..."
	if _progress_bar != null:
		_progress_bar.value = 5.0
	if _status_label != null:
		_status_label.text = "Preparando tabuleiro 3D..."
	if _tip_label != null and not PAMPA_TIPS.is_empty():
		_tip_label.text = PAMPA_TIPS[randi() % PAMPA_TIPS.size()]
	visible = true
	if _root_control != null:
		_root_control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_fade_tween = create_tween()
		_fade_tween.tween_property(_root_control, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func set_progress(ratio_01: float, step_text: String) -> void:
	if _progress_bar != null:
		_progress_bar.value = clampf(ratio_01, 0.0, 1.0) * 100.0
	if _status_label != null and step_text != "":
		_status_label.text = step_text

func hide_loading() -> void:
	if not visible:
		return
	_hide_token += 1
	var my_tok: int = _hide_token
	if _progress_bar != null:
		_progress_bar.value = 100.0
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if not is_inside_tree() or _root_control == null:
		visible = false
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root_control, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _fade_tween.finished
	if not is_inside_tree() or my_tok != _hide_token:
		return
	visible = false
