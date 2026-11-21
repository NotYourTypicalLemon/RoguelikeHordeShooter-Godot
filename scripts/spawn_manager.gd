extends Node2D

@export_group("Enemy pool")
@export var enemy_pool: Array[EnemyData]

@export_group("Wave Setting")
@export var base_wave_budget: float = 10
@export var budget_per_wave: float = 5
#@export var max_alive_power: float = 8
@export var spawn_interval: float = 1
@export var spawn_distance: float = 450
@export var exponential_value: float = 1.3

@onready var spawn_timer: Timer = $Spawn_timer
@onready var intermission_timer: Timer = $Intermission_Timer
@export var time_between_wave: float

@onready var spawn_point: = $Spawn_point.get_children()


var player: Node2D

var wave_number: int = 0
var remaining_budget: float = 0
var alive_power: float = 0

var wave_finished: bool = false


func _ready() -> void:
	intermission_timer.wait_time = time_between_wave
	player = get_tree().get_first_node_in_group("Player")
	spawn_timer.wait_time = spawn_interval
	
	start_next_wave()

func get_random_spawn_pos() -> Vector2:
	if spawn_point.is_empty():
		push_warning("No spawn points found")
		return player.global_position
	var spawn_point = spawn_point.pick_random()
	return spawn_point.global_position
	

func start_next_wave() -> void:
	wave_number += 1
	
	remaining_budget = base_wave_budget * pow(wave_number, exponential_value)
	remaining_budget = roundf(remaining_budget)
	alive_power = 0
	wave_finished = false
	
	print("================================================")
	print("Wave: ", wave_number)
	print("Wave budget: ", remaining_budget)
	
	spawn_timer.start()


func _on_spawn_timer_timeout() -> void:
	# 1. Đã spawn hết budget -> dừng spawn, chờ enemy chết hết
	if remaining_budget <= 0:
		spawn_timer.stop()
		if alive_power <= 0:
			finish_wave()
		return
	
	# 2. Lọc các enemy có thể spawn
	var available_enemy: Array[EnemyData] = []
	
	for data in enemy_pool:
		if data == null:
			continue
		
		if data.enemy_scene == null or data.spawn_cost <= 0 or data.spawn_weight <= 0:
			continue
		#and alive_power + data.spawn_cost <= max_alive_power
		if data.spawn_cost <= remaining_budget :
			available_enemy.append(data)
	
	# 3. Không có enemy nào spawn được
	if available_enemy.is_empty():
		if alive_power <= 0:
			# Không còn enemy sống mà vẫn không mua nổi con nào
			# -> budget dư không dùng được, kết thúc wave
			remaining_budget = 0
			finish_wave()
		return  # còn enemy sống: chờ chúng chết rồi thử lại
	
	# 4. Spawn
	var chosen := pick_weighted(available_enemy)
	if chosen: spawn_enemy(chosen)


func spawn_enemy(data: EnemyData) -> void:
	if player == null:
		return
	
	var new_enemy = data.enemy_scene.instantiate()
	new_enemy.enemy_data = data
	new_enemy.died.connect(_on_enemy_died)
	
	new_enemy.global_position = get_random_spawn_pos()
	
	get_tree().current_scene.add_child(new_enemy)
	
	remaining_budget -= data.spawn_cost
	alive_power += data.spawn_cost
	
	print("Spawned: ", data.enemy_name)
	print("Remaining budget: ", remaining_budget)
	print("Alive power: ", alive_power)
	
	if remaining_budget <= 0:
		spawn_timer.stop()


func finish_wave() -> void:
	if wave_finished:
		return
	
	wave_finished = true
	spawn_timer.stop()
	
	print("================ WAVE CLEARED ================")
	
	intermission_timer.start()


func _on_enemy_died(power_cost: float) -> void:
	alive_power -= power_cost
	alive_power = max(0.0, alive_power)
	
	print("Enemy died! Released power: ", power_cost)
	print("Current alive power: ", alive_power)
	
	if remaining_budget <= 0 and alive_power <= 0:
		finish_wave()


func _on_intermission_timer_timeout() -> void:
	start_next_wave()


func pick_weighted(list: Array[EnemyData]) -> EnemyData:
	var total := 0.0
	for data in list:
		total += data.spawn_weight

	if total <= 0.0:
		return null

	var roll := randf() * total
	for data in list:
		roll -= data.spawn_weight
		if roll <= 0.0:
			return data

	return list.back()  # safety net for float rounding
