extends Node2D

@export_group("Enemy pool")
@export var enemy_pool: Array[EnemyData]

@export_group("Wave Setting")
@export var bave_wave_budget: float = 10
@export var budget_per_wave: float = 5
@export var max_alive_power: float = 8
@export var spawn_interval: float = 1
@export var spawn_distance: float = 450

@onready var spawn_timer: Timer = $Spawn_timer
@onready var intermission_timer: Timer = $Intermission_Timer

var player: Node2D

var wave_number: int = 0
var remaining_budget: float = 0
var alive_power: float = 0

var wave_finished: bool = false

func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player")
	spawn_timer.wait_time = spawn_interval
	
	start_next_wave()

func start_next_wave() -> void:
	wave_number += 1
	
	remaining_budget = bave_wave_budget + (wave_number - 1) * budget_per_wave
	
	wave_finished = false
	
	print("================================================")
	print("Wave: ", wave_number)
	print("Wave budget: ", remaining_budget)
	
	spawn_timer.start()
	

func _on_spawn_timer_timeout() -> void:
	if remaining_budget <= 0:
		spawn_timer.stop()
		if alive_power <= 0:
			finish_wave()
		return
	
	var available_enemy: Array[EnemyData] = []
	
	for data in enemy_pool:
		if data == null:
			continue
		
		if data.enemy_scene == null or data.spawn_cost <= 0:
			continue
			
		if data.spawn_cost <= remaining_budget and alive_power + data.spawn_cost <= max_alive_power:
			available_enemy.append(data)
			
	if available_enemy.is_empty():
		if alive_power == 0:
			push_warning("No valid enemy can be spawned! Check budget and power cap.")
			spawn_timer.stop()
		return
		
	var selected_enemy: EnemyData = available_enemy.pick_random()
	
	spawn_enemy(selected_enemy)
	
func spawn_enemy(data: EnemyData) -> void:
	
	var new_enemy = data.enemy_scene.instantiate()
	
	new_enemy.enemy_data = data
	new_enemy.died.connect(_on_enemy_died)
	
	get_tree().current_scene.add_child(new_enemy)
	
	var random_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	new_enemy.global_position = player.global_position + random_direction * spawn_distance
	
	new_enemy.died.connect(_on_enemy_died)
	
	remaining_budget -= data.spawn_cost
	alive_power += data.spawn_cost
	
	print("Spawned: ", data.enemy_name)
	print("Remaining budget: ", remaining_budget)
	print("Alive power: ", alive_power)
	
	if remaining_budget <= 0:
		spawn_timer.stop()
		
		if alive_power <= 0:
			finish_wave()


func finish_wave() -> void:
	if wave_finished: return
	
	wave_finished = true
	
	spawn_timer.stop()
	
	print("================ WAVE CLEARED ================")
	
	intermission_timer.start()
	

func _on_enemy_died(power_cost: int) -> void:
	alive_power -= power_cost
	alive_power = max(0, alive_power)
	
	print("Enemy died! Released power: ", power_cost)
	print("Current alive power: ", alive_power)
	
	if remaining_budget <= 0 and alive_power <= 0:
		finish_wave()

func _on_intermission_timer_timeout() -> void:
	start_next_wave()
