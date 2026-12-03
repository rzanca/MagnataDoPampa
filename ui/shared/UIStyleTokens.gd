extends RefCounted

const BG_PANEL_DARK: String = "#0F1813"
const BG_CARD_DARK: String = "#111A15"
const BG_STATUS_DEFAULT: String = "#15251D"
const BORDER_GOLD: String = "#D4AF37"
const BORDER_GOLD_SOFT: String = "#C9A227"
const BORDER_SUBTLE: String = "#2B4034"
const ACCENT_POSITIVE: String = "#52B788"
const ACCENT_INFO: String = "#4EA8DE"
const ACCENT_WARNING: String = "#F3C969"
const ACCENT_DANGER: String = "#FF758F"
const TEXT_PRIMARY: String = "#FFFDF5"
const TEXT_MUTED: String = "#BDD3C6"

# --- Design System Setup/Lobby (docs/ui_specs/setup_lobby) ---
const DS_PRIMARY: String = "#D4A017"
const DS_PRIMARY_HOVER: String = "#E5B32B"
const DS_ON_PRIMARY: String = "#1A1412"
const DS_SECONDARY: String = "#8A1C14"
const DS_SURFACE: String = "#132519"
const DS_SURFACE_DIM: String = "#1A1412"
const DS_SURFACE_LOW: String = "#1E2D22"
const DS_SURFACE_CONTAINER: String = "#24201E"
const DS_SURFACE_HIGH: String = "#223428"
const DS_ON_SURFACE: String = "#EAEAEA"
const DS_ON_SURFACE_VARIANT: String = "#B6CCBA"
const DS_OUTLINE: String = "#3A4D3E"
const DS_OUTLINE_VARIANT: String = "#4F6354"
const BALANCE_FAIR: String = "#2E7D32"
const BALANCE_WARN: String = "#F57F17"
const BALANCE_BLOCKED: String = "#B71C1C"
const DS_RADIUS_MIN: int = 6
const DS_RADIUS_MAX: int = 10
const TOUCH_MIN_HEIGHT: float = 44.0
const TOUCH_CTA_HEIGHT: float = 62.0
const TOUCH_SCROLL_DEADZONE: int = 18
const DEED_SHEET_HEIGHT_MOBILE: float = 520.0
const DEED_PANEL_WIDTH_DESKTOP: float = 480.0
const DEED_MOBILE_ACTION_MIN_H: float = 72.0
const DEED_TIER_BTN_SIZE_MOBILE: Vector2 = Vector2(72.0, 64.0)

## Gera textura procedural listrada diagonal (-45°) para faixa de hipoteca na Carta do Lote.
static func create_mortgage_hatch_texture(stripe_px: int = 8) -> ImageTexture:
	var safe_stripe: int = maxi(1, stripe_px)
	var dim: int = safe_stripe * 2
	var img: Image = Image.create(dim, dim, false, Image.FORMAT_RGBA8)
	var dark_col: Color = Color("#1A1412", 0.86)
	var red_col: Color = Color("#8A1C14", 0.90)
	for y: int in range(dim):
		for x: int in range(dim):
			var is_dark: bool = ((x + y) % dim) < safe_stripe
			img.set_pixel(x, y, dark_col if is_dark else red_col)
	return ImageTexture.create_from_image(img)

## Limita o raio de borda à escala do design system (6px a 10px).
static func ds_radius(radius: int) -> int:
	return clampi(radius, DS_RADIUS_MIN, DS_RADIUS_MAX)

## Garante alvo tátil mínimo (>= 44px) quando o perfil é mobile.
static func touch_min_size(min_size: Vector2, is_touch: bool) -> Vector2:
	if not is_touch:
		return min_size
	return Vector2(min_size.x, maxf(min_size.y, TOUCH_MIN_HEIGHT))

static func apply_touch_scroll_filters(node: Node) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		if child is ScrollBar or child is Slider:
			continue
		if child is Control:
			var ctrl: Control = child as Control
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		apply_touch_scroll_filters(child)

static func configure_touch_scroll(scroll: ScrollContainer, deadzone: int = TOUCH_SCROLL_DEADZONE) -> void:
	if scroll == null:
		return
	scroll.scroll_deadzone = deadzone
	scroll.follow_focus = false
	apply_touch_scroll_filters(scroll)

static func configure_all_touch_scrolls(root: Node, deadzone: int = TOUCH_SCROLL_DEADZONE) -> void:
	if root == null:
		return
	if root is ScrollContainer:
		configure_touch_scroll(root as ScrollContainer, deadzone)
	for child: Node in root.get_children():
		configure_all_touch_scrolls(child, deadzone)

static func bind_tap_callback(ctrl: Control, callback: Callable, drag_threshold: float = 18.0) -> void:
	if ctrl == null:
		return
	ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				ctrl.set_meta("_tap_down_pos", mb.global_position)
				ctrl.set_meta("_tap_active", true)
			elif bool(ctrl.get_meta("_tap_active", false)):
				ctrl.set_meta("_tap_active", false)
				var down_pos: Vector2 = ctrl.get_meta("_tap_down_pos", mb.global_position) as Vector2
				if mb.global_position.distance_to(down_pos) <= drag_threshold and ctrl.get_global_rect().has_point(mb.global_position):
					callback.call()
	)

static func create_bold_font() -> SystemFont:
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Roboto", "Arial", "Liberation Sans", "sans-serif"])
	font.font_weight = 700
	return font

static func make_panel_style(
	bg_hex: String = BG_CARD_DARK,
	border_hex: String = BORDER_GOLD_SOFT,
	radius: int = 12,
	border_w: int = 2
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(bg_hex)
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

static func make_button_style(
	bg_hex: String,
	border_hex: String,
	border_w: int = 1,
	radius: int = 9,
	pressed_shift: bool = false,
	pad_h: float = 10.0
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(bg_hex)
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = 6.0 if pressed_shift else 5.0
	sb.content_margin_bottom = 4.0 if pressed_shift else 5.0
	return sb

static func format_pila(amount: int) -> String:
	var sign_str: String = "-" if amount < 0 else ""
	var digits: String = str(absi(amount))
	var out: String = ""
	var count: int = 0
	for idx: int in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = digits.substr(idx, 1) + out
		count += 1
	return "%sP$ %s" % [sign_str, out]

static func format_pilas_extenso(amount: int) -> String:
	var sign_str: String = "-" if amount < 0 else ""
	var abs_val: int = absi(amount)
	var digits: String = str(abs_val)
	var out: String = ""
	var count: int = 0
	for idx: int in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = digits.substr(idx, 1) + out
		count += 1
	var unit: String = "Pila" if abs_val == 1 else "Pilas"
	return "%s%s %s" % [sign_str, out, unit]

static func format_brl(amount: int) -> String:
	return format_pila(amount)
