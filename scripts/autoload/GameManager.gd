extends Node

signal gold_changed(new_gold: int)
signal base_hp_changed(new_hp: int)
signal tower_count_changed
signal game_over

var current_level_name: String = "1.1_virus.exe"
var is_admin_mode: bool = false
const ADMIN_PASSWORD: String = "67"

var gold: int = 100:
	set(value):
		gold = value
		gold_changed.emit(gold)

var base_hp: int = 20:
	set(value):
		base_hp = value
		base_hp_changed.emit(base_hp)

func reset_game() -> void:
	gold = 100
	base_hp = 20
	if WordBank and WordBank.has_method("reset"):
		WordBank.reset()

func add_gold(amount: int) -> void:
	gold += amount

func spend_gold(amount: int) -> bool:
	if gold >= amount:
		gold -= amount
		return true
	return false

func take_damage(amount: int) -> void:
	if base_hp <= 0:
		return
	base_hp -= amount
	if base_hp <= 0:
		base_hp = 0
		game_over.emit()

func apply_poison_damage(ticks: int, damage_per_tick: int, interval: float) -> void:
	var tw = create_tween()
	for i in range(ticks):
		tw.tween_callback(func():
			take_damage(damage_per_tick)
			AudioManager.play_sfx("virus_hit", 0.08)
		)
		tw.tween_interval(interval)

func notify_tower_built() -> void:
	tower_count_changed.emit()
