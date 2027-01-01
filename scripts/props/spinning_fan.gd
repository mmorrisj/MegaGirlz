class_name SpinningFan
extends StaticBody2D
## A fan in an opening. Turning, it catches every star. Stopped by Hush's
## silence, its blades come to rest crosswise and a star flies between them.
## Nobody fits through either way. Its origin is its middle.

@export var radius: float = 22.0
## Turns per second.
@export var turn_rate: float = 3.0
@export var blade_color: Color = Color(0.3, 0.38, 0.38)
@export var edge_color: Color = Color(0.48, 0.63, 0.6)
@export var hub_color: Color = Color(0.1, 0.13, 0.13)
## The lamp on its hub, above 1.0 so it glows.
@export var lamp_color: Color = Color(2.2, 0.6, 0.25)

const BLADES: int = 4

var _angle: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	# Stars stop at this body; the sisters also at Grille, which stays.
	for shape: CollisionShape2D in [_shape, $Grille/CollisionShape2D]:
		var box := RectangleShape2D.new()
		box.size = Vector2(radius, radius * 2.0)
		shape.shape = box
	var stoppable: Stoppable = $Stoppable
	stoppable.stopped.connect(_on_stopped)
	stoppable.resumed.connect(_shape.set_deferred.bind(&"disabled", false))


## Does it let a star through right now?
func is_open() -> bool:
	return _shape.disabled


func _on_stopped() -> void:
	_shape.set_deferred(&"disabled", true)
	_angle = PI / BLADES
	queue_redraw()


func _physics_process(delta: float) -> void:
	_angle = fmod(_angle + delta * turn_rate * TAU, TAU)
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 32, edge_color, 2.0)
	for i in BLADES:
		var along := Vector2.from_angle(_angle + i * TAU / BLADES)
		var side: Vector2 = along.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			along * 3.0 + side * 2.0, along * radius + side * 5.0,
			along * radius - side * 3.0, along * 3.0 - side * 2.0]), blade_color)
		draw_line(along * 3.0 + side * 2.0, along * radius + side * 5.0, edge_color)
	draw_circle(Vector2.ZERO, 5.0, hub_color)
	draw_circle(Vector2.ZERO, 2.0, lamp_color)
