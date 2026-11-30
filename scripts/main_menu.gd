extends Control
class_name MainMenu

signal upgrades_requested

@export_file("*.tscn") var game_scene_path: String
@export var save_file_path: String = "user://savegame.save"

const BG := Color("#0E0E13")
const TEXT := Color("#E8E6EA")
const MUTED := Color("#85838D")
const ACCENT := Color("#E34B50")

@onready var atmosphere: Control = $Atmosphere
@onready var continue_button: Button = $MainLayout/MenuContainer/ContinueButton
@onready var new_run_button: Button = $MainLayout/MenuContainer/NewRunButton
@onready var upgrade_button: Button = $MainLayout/MenuContainer/UpgradeButton
@onready var settings_button: Button = $MainLayout/MenuContainer/SettingsButton
@onready var quit_button: Button = $MainLayout/MenuContainer/QuitButton
@onready var settings_popup: AcceptDialog = $SettingsPopup


func _ready() -> void:
	atmosphere.draw.connect(_draw_atmosphere)
	_style_button(continue_button)
	_style_button(new_run_button)
	_style_button(upgrade_button)
	_style_button(settings_button)
	_style_button(quit_button)

	continue_button.disabled = not FileAccess.file_exists(save_file_path)

	continue_button.pressed.connect(_continue_game)
	new_run_button.pressed.connect(_new_run)
	upgrade_button.pressed.connect(_open_upgrades)
	settings_button.pressed.connect(_open_settings)
	quit_button.pressed.connect(_quit_game)

	_build_settings()
	new_run_button.grab_focus()


func _style_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", ACCENT)
	button.add_theme_color_override("font_disabled_color", Color("#55535B"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color.TRANSPARENT
	normal.content_margin_left = 15
	normal.content_margin_right = 12
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	normal.border_width_left = 3
	normal.border_color = Color.TRANSPARENT

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.89, 0.29, 0.31, 0.10)
	hover.content_margin_left = 15
	hover.content_margin_right = 12
	hover.content_margin_top = 10
	hover.content_margin_bottom = 10
	hover.border_width_left = 3
	hover.border_color = ACCENT

	var pressed := hover.duplicate()
	pressed.bg_color = Color(0.89, 0.29, 0.31, 0.20)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)


func _draw_atmosphere() -> void:
	var center := Vector2(atmosphere.size.x * 0.76, atmosphere.size.y * 0.49)

	# Soft radial-looking rings, deliberately understated.
	for i in range(9):
		var radius := 70.0 + i * 31.0
		atmosphere.draw_arc(
			center, radius, 0.0, TAU, 96,
			Color(0.58, 0.24, 0.31, 0.035), 2.0
		)

	# Sparse environmental specks.
	var points := [
		Vector2(0.59, 0.22), Vector2(0.68, 0.76),
		Vector2(0.91, 0.19), Vector2(0.88, 0.67),
		Vector2(0.72, 0.33), Vector2(0.96, 0.48),
		Vector2(0.61, 0.82), Vector2(0.83, 0.88)
	]
	for p in points:
		atmosphere.draw_circle(
			Vector2(p.x * atmosphere.size.x, p.y * atmosphere.size.y),
			2.0, Color("#45404D")
		)

	# Abstract player marker in the arena area.
	atmosphere.draw_circle(center, 25.0, Color(0.89, 0.29, 0.31, 0.10))
	atmosphere.draw_arc(center, 36.0, 0.0, TAU, 64, Color(0.89, 0.29, 0.31, 0.42), 1.5)
	atmosphere.draw_circle(center, 7.0, TEXT)
	atmosphere.draw_circle(center + Vector2(5.0, -3.0), 2.0, ACCENT)


func _new_run() -> void:
	_load_game()


func _continue_game() -> void:
	if FileAccess.file_exists(save_file_path):
		_load_game()


func _load_game() -> void:
	if game_scene_path.is_empty():
		push_warning("Assign your gameplay scene to Game Scene Path in the Inspector.")
		return

	var error := get_tree().change_scene_to_file(game_scene_path)
	if error != OK:
		push_error("Could not load gameplay scene: " + game_scene_path)


func _open_upgrades() -> void:
	upgrades_requested.emit()
	print("Connect this signal to your upgrade/unlock screen.")


func _build_settings() -> void:
	settings_popup.title = "SETTINGS"
	settings_popup.ok_button_text = "CLOSE"

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(330, 100)
	content.add_theme_constant_override("separation", 12)

	var volume_label := Label.new()
	volume_label.text = "MASTER VOLUME"
	content.add_child(volume_label)

	var volume_slider := HSlider.new()
	volume_slider.min_value = -40.0
	volume_slider.max_value = 0.0
	volume_slider.step = 1.0
	volume_slider.value = AudioServer.get_bus_volume_db(0)
	volume_slider.value_changed.connect(_change_volume)
	content.add_child(volume_slider)

	var fullscreen_toggle := CheckButton.new()
	fullscreen_toggle.text = "Fullscreen"
	fullscreen_toggle.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_toggle.toggled.connect(_toggle_fullscreen)
	content.add_child(fullscreen_toggle)

	settings_popup.add_child(content)


func _open_settings() -> void:
	settings_popup.popup_centered()


func _change_volume(value: float) -> void:
	AudioServer.set_bus_volume_db(0, value)


func _toggle_fullscreen(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _quit_game() -> void:
	get_tree().quit()
