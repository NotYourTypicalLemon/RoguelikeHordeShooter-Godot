extends Control
class_name GameOver

@export_file("*.tscn") var game_scene_path: String = "res://game.tscn"
@export_file("*.tscn") var main_menu_scene_path: String = "res://main_menu.tscn"

const TEXT_COLOR := Color("#E8E6EA")
const ACCENT_COLOR := Color("#E34B50")

@onready var atmosphere: Control = $Atmosphere
@onready var restart_button: Button = $CenterContainer/Content/RestartButton
@onready var main_menu_button: Button = $CenterContainer/Content/MainMenuButton
@onready var quit_button: Button = $CenterContainer/Content/QuitButton

@onready var time_value: Label = $CenterContainer/Content/RunStats/TimeStat/TimeValue
@onready var kills_value: Label = $CenterContainer/Content/RunStats/KillsStat/KillsValue
@onready var level_value: Label = $CenterContainer/Content/RunStats/LevelStat/LevelValue


func _ready() -> void:
	atmosphere.draw.connect(_draw_atmosphere)

	_style_button(restart_button, true)
	_style_button(main_menu_button)
	_style_button(quit_button)

	restart_button.pressed.connect(_restart_run)
	main_menu_button.pressed.connect(_go_to_main_menu)
	quit_button.pressed.connect(_quit_game)

	restart_button.grab_focus()


func _style_button(button: Button, highlighted: bool = false) -> void:
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", ACCENT_COLOR)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.89, 0.29, 0.31, 0.10) if highlighted else Color.TRANSPARENT
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	normal.border_width_left = 3 if highlighted else 0
	normal.border_color = ACCENT_COLOR

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.89, 0.29, 0.31, 0.20)
	hover.content_margin_left = 16
	hover.content_margin_right = 16
	hover.content_margin_top = 12
	hover.content_margin_bottom = 12
	hover.border_width_left = 3
	hover.border_color = ACCENT_COLOR

	var pressed := hover.duplicate()
	pressed.bg_color = Color(0.89, 0.29, 0.31, 0.30)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)


func _draw_atmosphere() -> void:
	var center := Vector2(atmosphere.size.x * 0.5, atmosphere.size.y * 0.43)

	for i in range(10):
		atmosphere.draw_arc(
			center,
			65.0 + i * 34.0,
			0.0,
			TAU,
			96,
			Color(0.58, 0.24, 0.31, 0.035),
			2.0
		)

	# A subtle broken-ring accent above the title.
	atmosphere.draw_arc(
		center,
		175.0,
		deg_to_rad(205.0),
		deg_to_rad(335.0),
		48,
		Color(0.89, 0.29, 0.31, 0.18),
		2.0
	)


# Call this before or after switching to the GameOver scene to display run stats.
# Example: game_over.show_run_summary(125, 8, 12)
func show_run_summary(survival_seconds: float, enemies_killed: int, player_level: int) -> void:
	time_value.text = _format_time(survival_seconds)
	kills_value.text = str(enemies_killed)
	level_value.text = str(player_level)


func _format_time(total_seconds: float) -> String:
	var seconds := maxi(0, int(total_seconds))
	var minutes := seconds / 60
	var remaining_seconds := seconds % 60
	return "%02d:%02d" % [minutes, remaining_seconds]


func _restart_run() -> void:
	if game_scene_path.is_empty():
		push_warning("Assign your gameplay scene to Game Scene Path.")
		return

	var error := get_tree().change_scene_to_file(game_scene_path)
	if error != OK:
		push_error("Could not load gameplay scene: " + game_scene_path)


func _go_to_main_menu() -> void:
	if main_menu_scene_path.is_empty():
		push_warning("Assign your main menu scene to Main Menu Scene Path.")
		return

	var error := get_tree().change_scene_to_file(main_menu_scene_path)
	if error != OK:
		push_error("Could not load main menu scene: " + main_menu_scene_path)


func _quit_game() -> void:
	get_tree().quit()
