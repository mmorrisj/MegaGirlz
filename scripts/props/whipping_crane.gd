class_name WhippingCrane
extends Area2D
## A crane whose hook whips to and fro, too fast for Lucy's rope. Hush's
## silence reaches its motor, and the hook comes to rest in the middle, where
## the rope can catch it. Lucy's weight then keeps it still until she lets go.
## Its origin is the foot of its mast.

## From the mast to where the hook hangs.
@export var arm_length: float = 128.0
@export var height: float = 184.0
@export var cable_length: float = 30.0
## How far it swings out to each side.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var swing_angle: float = deg_to_rad(55.0)
## Seconds there and back.
@export var period: float = 0.8
## Seconds until it hangs still.
@export var settle_time: float = 0.2
@export var steel_color: Color = Color(0.22, 0.28, 0.28)
@export var edge_color: Color = Color(0.48, 0.63, 0.6)
@export var cable_color: Color = Color(0.4, 0.5, 0.5)
## The motor's lamp, above 1.0 so it glows: mad, and held still.
@export var mad_color: Color = Color(2.2, 0.6, 0.25)
@export var calm_color: Color = Color(0.6, 1.8, 1.2)

const MOTOR: Vector2 = Vector2(24, 28)

var _time: float = 0.0
var _calm: bool = false
var _angle: float = 0.0:
	set(value):
		_angle = value
		_hook.position = (_get_pivot() + Vector2.DOWN.rotated(_angle) * cable_length).round()
		queue_redraw()

@onready var _hook: GrapplePoint = $Hook


func _ready() -> void:
	# Only so that silence can tell how near the motor is.
	var box := RectangleShape2D.new()
	box.size = MOTOR
	var shape: CollisionShape2D = $CollisionShape2D
	shape.shape = box
	shape.position = Vector2(0, -MOTOR.y / 2.0)
	_set_calm(false)
	_angle = swing_angle
	($Stoppable as Stoppable).stopped.connect(_settle)


func is_calm() -> bool:
	return _calm


func _get_pivot() -> Vector2:
	return Vector2(arm_length, -height + 6.0)


func _set_calm(calm: bool) -> void:
	_calm = calm
	_hook.catchable = calm
	_hook.modulate = Color.WHITE if calm else Color(0.45, 0.45, 0.45)
	queue_redraw()


## The tree's own tween: this node stands still while it is stopped.
func _settle() -> void:
	if _calm:
		return
	var tween: Tween = get_tree().create_tween().bind_node($Stoppable)
	tween.tween_property(self, "_angle", 0.0, settle_time)
	tween.tween_callback(_set_calm.bind(true))


## Only runs while it isn't stopped.
func _physics_process(delta: float) -> void:
	if _calm:
		if _hook.is_held():
			return
		_set_calm(false)
		# From the middle, where it hung.
		_time = period / 4.0
	_time += delta
	_angle = swing_angle * cos(_time * TAU / period)


func _draw() -> void:
	var pivot: Vector2 = _get_pivot()
	draw_rect(Rect2(-4, -height, 8, height), steel_color)
	draw_rect(Rect2(-4, -height, 1, height), edge_color)
	draw_rect(Rect2(-14, -height, arm_length + 24.0, 6), steel_color)
	draw_rect(Rect2(-14, -height + 5.0, arm_length + 24.0, 1), edge_color)
	draw_rect(Rect2(pivot.x - 6.0, -height + 4.0, 12, 5), edge_color)
	draw_line(pivot, _hook.position, cable_color, 2.0)
	draw_rect(Rect2(-MOTOR.x / 2.0, -MOTOR.y, MOTOR.x, MOTOR.y), steel_color)
	draw_rect(Rect2(-MOTOR.x / 2.0, -MOTOR.y, MOTOR.x, 1), edge_color)
	draw_rect(Rect2(-6, -MOTOR.y + 6.0, 12, 4), calm_color if _calm else mad_color)
	for y: float in [-12.0, -8.0, -4.0]:
		draw_rect(Rect2(-8, y, 16, 1), edge_color * 0.6)
