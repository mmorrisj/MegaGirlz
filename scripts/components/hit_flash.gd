class_name HitFlash
extends Node
## Flashes a CanvasItem white-hot for a moment whenever its HealthComponent
## takes damage. Brightness above 1.0 also blooms with HDR glow.

@export var health: HealthComponent
@export var target: CanvasItem
@export var brightness: float = 3.0
@export var duration: float = 0.08


func _ready() -> void:
	health.damaged.connect(_on_damaged)


func _on_damaged(_amount: int, _remaining: int) -> void:
	target.self_modulate = Color(brightness, brightness, brightness)
	# Real time, so the flash ends on time even during hit-stop.
	await get_tree().create_timer(duration, true, false, true).timeout
	if is_instance_valid(target):
		target.self_modulate = Color.WHITE
