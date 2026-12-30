class_name FallingBoulder
extends Node2D
## A loose stone in the ceiling. When a sister comes near, dust trickles from
## it for `warn_time`; then it falls, hurts whoever is under it, and shatters
## on the floor. Another one follows after `pause_time`. Origin at the ceiling.

signal warned
signal landed

enum State { READY, WARNING, FALLING, PAUSED }

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const RADIUS: float = 9.0

@export var warn_time: float = 0.7
@export var pause_time: float = 1.6
@export var fall_gravity: float = 900.0
@export_range(0.0, 1.0) var land_shake: float = 0.3

var _state: State = State.READY
var _time_left: float = 0.0
var _speed: float = 0.0
var _floor_y: float = 0.0

@onready var _sight: Area2D = $Sight
@onready var _hitbox: Hitbox = $Hitbox
@onready var _dust: CPUParticles2D = $Dust


## Dust is falling or the stone is: not the place to stand.
func is_dangerous() -> bool:
	return _state == State.WARNING or _state == State.FALLING


func _physics_process(delta: float) -> void:
	_time_left -= delta
	match _state:
		State.READY:
			if _sight.has_overlapping_bodies():
				_state = State.WARNING
				_time_left = warn_time
				_dust.emitting = true
				warned.emit()
		State.WARNING:
			if _time_left <= 0.0:
				_let_go()
			queue_redraw()
		State.FALLING:
			_speed += fall_gravity * delta
			_hitbox.position.y += _speed * delta
			if _hitbox.position.y >= _floor_y - RADIUS:
				_shatter()
			queue_redraw()
		State.PAUSED:
			if _time_left <= 0.0:
				_state = State.READY


func _let_go() -> void:
	_state = State.FALLING
	_speed = 0.0
	_dust.emitting = false
	_hitbox.position = Vector2.ZERO
	_hitbox.set_deferred(&"monitoring", true)
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 4), global_position + Vector2(0, 400), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	_floor_y = to_local(hit.position).y if hit else 400.0


func _shatter() -> void:
	_state = State.PAUSED
	_time_left = pause_time
	_hitbox.set_deferred(&"monitoring", false)
	var debris: CPUParticles2D = SPARK_SCENE.instantiate()
	debris.color = Color(0.45, 0.62, 0.6)
	debris.amount = 14
	get_parent().add_child(debris)
	debris.global_position = _hitbox.global_position
	ShakeCamera.shake(get_tree(), land_shake)
	landed.emit()


func _draw() -> void:
	match _state:
		State.WARNING:
			# It peeks out and trembles.
			Boulders.draw(self, Vector2(int(_time_left * 30.0) % 2, 0), 2)
		State.FALLING:
			Boulders.draw(self, _hitbox.position, 2)
