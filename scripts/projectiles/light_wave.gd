class_name LightWave
extends Node2D
## A low wave of light that runs along the roof, sent by the neon billboard.
## It hurts on touch and ends at the edge of the arena. Low enough to jump,
## or to pass under a sister on a sign. Its origin is on the roof.

@export var speed: float = 150.0

## Set these before adding it: 1 runs right, -1 left.
var direction: float = 1.0
## Where it ends, in global coordinates.
var end_x: float = 0.0
## Above 1.0 so it glows with HDR glow.
var color: Color = Color(2.0, 1.1, 0.4)


func _physics_process(delta: float) -> void:
	global_position.x = move_toward(global_position.x, end_x, speed * delta)
	if is_equal_approx(global_position.x, end_x):
		queue_free()


func _draw() -> void:
	# A crest leaning forward, with two fading ones behind it.
	for i in 3:
		var height: float = 18.0 - i * 5.0
		var x: float = direction * (4.0 - i * 6.0)
		var crest := PackedVector2Array([Vector2(x - direction * 6.0, 0), Vector2(x, -height * 0.55), Vector2(x - direction * 2.0, -height)])
		draw_polyline(crest, Color(color, 1.0 - i * 0.35), 3.0 - i * 0.5)
