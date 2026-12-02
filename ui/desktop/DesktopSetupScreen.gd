extends "res://ui/SetupScreen.gd"

const DesktopProfileScript = preload("res://ui/shared/PlatformProfileAdapter.gd")

func _resolve_platform_profile() -> RefCounted:
	return DesktopProfileScript.create_desktop_profile()

func get_ui_profile_id() -> String:
	return "desktop"

func _ready() -> void:
	super._ready()
	_apply_desktop_shortcut_labels()

## Rótulos de atalho exclusivos do Desktop (o perfil Android nunca os exibe).
func _apply_desktop_shortcut_labels() -> void:
	if _btn_step1_next != null:
		_btn_step1_next.text = "Avançar: Configurar Partida  [Espaço]"
	if _btn_step2_next != null:
		_btn_step2_next.text = "Avançar: Mesa  [Espaço]"
	if _btn_step3_back != null:
		_btn_step3_back.text = "← Voltar  [ESC]"
	if _btn_step2_back != null:
		_btn_step2_back.text = "← Voltar  [ESC]"
	if _btn_start != null:
		_btn_start.text = "Iniciar Peleia!  [Enter]"
	if _btn_resume_autosave != null:
		_btn_resume_autosave.text = "Retomar Partida Salva"

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_SPACE and _wizard_step < 2 and _net_mode != 2:
		var can_advance: bool = true
		if _wizard_step == 1:
			can_advance = _btn_step2_next != null and _btn_step2_next.visible
		if can_advance:
			_set_wizard_step(_wizard_step + 1)
			get_viewport().set_input_as_handled()
	elif (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER) and _wizard_step == 2 and _net_mode != 2:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
