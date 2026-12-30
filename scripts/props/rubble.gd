class_name Rubble
extends StaticBody2D
## A loose heap in the way. One hit of any kind clears it, so a dash goes right
## through. Origin in the middle of its bottom edge.

signal broken

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const SIZE: Vector2 = Vector2(28, 48)

@export_range(0.0, 1.0) var break_shake: float = 0.3

var _is_solid: bool = true

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	_hurtbox.hit.connect(_on_hit)


func is_solid() -> bool:
	return _is_solid


func _on_hit(_damage: int, _from: Vector2, _attack: StringName) -> void:
	if not _is_solid:
		return
	_is_solid = false
	_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	hide()
	for i in 2:
		var debris: CPUParticles2D = SPARK_SCENE.instantiate()
		debris.color = Color(0.45, 0.62, 0.6)
		debris.amount = 14
		get_parent().add_child(debris)
		debris.global_position = global_position + Vector2(0, -14 - 20 * i)
	ShakeCamera.shake(get_tree(), break_shake)
	broken.emit()


func _draw() -> void:
	for spot: Vector3 in [Vector3(6, -38, 2), Vector3(-5, -34, 2), Vector3(7, -23, 2), Vector3(-6, -20, 1), Vector3(5, -10, 1), Vector3(-8, -8, 2)]:
		Boulders.draw(self, Vector2(spot.x, spot.y), int(spot.z))
