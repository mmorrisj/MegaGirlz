class_name GadgetPickup
extends Area2D
## A gadget in a glowing frame. The sister on stage takes it by touching it,
## unless she already carries a full one of the same kind. It comes back when
## the whole team is knocked out (see Party.respawn_team), so losing never
## leaves the player worse off. Drawn in code.

signal collected(sister: Sister)

const GROUP: StringName = &"gadget_pickups"
const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const FRAME_SIZE: float = 20.0

@export var kind: GadgetKind
## Above 1.0 so the frame glows with HDR glow.
@export var color: Color = Color(0.3, 1.6, 0.85)
@export var bob_height: float = 1.5
## Bobs per second.
@export var bob_speed: float = 0.6

var _time: float = 0.0
var _bob: int = 0
var _taken: bool = false


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(_delta: float) -> void:
	if _taken:
		return
	for body in get_overlapping_bodies():
		var sister := body as Sister
		if sister and sister.get_gadget_slot().take(kind):
			_collect(sister)
			return


func _process(delta: float) -> void:
	_time += delta
	# Whole pixels only, so the pixel art doesn't shimmer.
	var bob: int = roundi(sin(_time * TAU * bob_speed) * bob_height)
	if bob != _bob:
		_bob = bob
		queue_redraw()


func is_taken() -> bool:
	return _taken


## Puts it back where it was.
func restore() -> void:
	_taken = false
	show()


func _collect(sister: Sister) -> void:
	_taken = true
	hide()
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.color = color
	spark.amount = 16
	get_parent().add_child(spark)
	spark.global_position = global_position
	collected.emit(sister)


func _draw() -> void:
	var corner := Vector2(-FRAME_SIZE / 2.0, -FRAME_SIZE / 2.0 + _bob)
	draw_rect(Rect2(corner + Vector2.ONE, Vector2(FRAME_SIZE - 2, FRAME_SIZE - 2)), Color(0.07, 0.08, 0.13, 0.85))
	# A frame with open corners.
	for side in 2:
		var far: float = side * (FRAME_SIZE - 1.0)
		draw_rect(Rect2(corner + Vector2(2, far), Vector2(FRAME_SIZE - 4, 1)), color)
		draw_rect(Rect2(corner + Vector2(far, 2), Vector2(1, FRAME_SIZE - 4)), color)
	if kind:
		var icon_size := Vector2(kind.icon[0].length(), kind.icon.size())
		var at: Vector2 = corner + ((Vector2(FRAME_SIZE, FRAME_SIZE) - icon_size) / 2.0).floor()
		GadgetKind.draw_icon(self, kind.icon, at, Color(0.75, 0.8, 0.88), color)
