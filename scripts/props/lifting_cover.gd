class_name LiftingCover
extends Node2D
## A crate on a hook to hide behind. It doesn't last: some seconds after a
## sister first gets behind it, it is lifted away, blinking for the last one.
## Its origin is the middle of its foot, on the ground. See SearchlightYard.

## It starts to go up.
signal lifted
## The blinking starts.
signal warned

@export var size: Vector2 = Vector2(56, 54)
## Seconds it stays once she is behind it. 0: until something lifts it.
@export var hold_time: float = 4.0
@export var warn_time: float = 1.0
## Pixels per second, up and back down again.
@export var lift_speed: float = 220.0
## High enough to be out of sight.
@export var lift_height: float = 280.0
## How much of her shows through it, so the player doesn't lose her.
@export_range(0.0, 1.0) var see_through: float = 0.45
@export var plate_color: Color = Color(0.2, 0.27, 0.28)
@export var edge_color: Color = Color(0.45, 0.6, 0.58)
@export var groove_color: Color = Color(0.13, 0.18, 0.19)
## Its lamp, above 1.0 so it glows: it stays, it is going.
@export var calm_color: Color = Color(0.6, 1.8, 1.2)
@export var warn_color: Color = Color(2.2, 0.6, 0.25)

var _left: float = 0.0
var _used: bool = false
var _up: float = 0.0
var _hiding: bool = false


func _ready() -> void:
	restore()


## Does it hide a sister standing at `at` (her middle)?
func hides(at: Vector2) -> bool:
	var from_foot: Vector2 = at - global_position
	return is_down() and absf(from_foot.x) <= size.x / 2.0 - 4.0 and from_foot.y > -size.y + 12.0 and from_foot.y <= 0.0


func is_down() -> bool:
	return _up <= 0.0 and _left > 0.0


## Away with it, now.
func lift() -> void:
	if _left > 0.0:
		_left = 0.0
		lifted.emit()


## Where it stands, in the level.
func get_box() -> Rect2:
	return Rect2(global_position - Vector2(size.x / 2.0, size.y), size)


## Seconds before it goes, all of them if nobody has been behind it.
func get_time_left() -> float:
	return _left


## Called every step by the yard.
func set_hiding(hiding: bool) -> void:
	_hiding = hiding
	_used = _used or hiding


## Back down, as at first.
func restore() -> void:
	_used = false
	_left = hold_time if hold_time > 0.0 else INF


func _physics_process(delta: float) -> void:
	if _used and _left > 0.0:
		if _left > warn_time and _left - delta <= warn_time:
			warned.emit()
		_left -= delta
		if _left <= 0.0:
			lifted.emit()
	_up = move_toward(_up, 0.0 if _left > 0.0 else lift_height, lift_speed * delta)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(-size.x / 2.0, roundf(-size.y - _up), size.x, size.y)
	var middle: float = box.get_center().x
	# The cable and the hook.
	draw_rect(Rect2(middle - 1.0, box.position.y - 260.0, 2, 252), groove_color)
	draw_line(Vector2(middle, box.position.y - 10.0), box.position + Vector2(6, 0), groove_color, 2.0)
	draw_line(Vector2(middle, box.position.y - 10.0), Vector2(box.end.x - 6.0, box.position.y), groove_color, 2.0)
	var alpha: float = 1.0 - see_through if _hiding else 1.0
	draw_rect(box, Color(plate_color, alpha))
	for x in range(8, int(size.x) - 4, 8):
		draw_rect(Rect2(box.position + Vector2(x, 5), Vector2(3, size.y - 10.0)), Color(groove_color, alpha))
	draw_rect(Rect2(box.position, Vector2(size.x, 2)), edge_color)
	draw_rect(Rect2(box.position + Vector2(0, size.y - 2.0), Vector2(size.x, 2)), edge_color.darkened(0.4))
	for x: float in [0.0, size.x - 2.0]:
		draw_rect(Rect2(box.position + Vector2(x, 0), Vector2(2, size.y)), edge_color.darkened(0.2))
	var going: bool = _used and _left <= warn_time
	if not going or int(_left * 8.0) % 2 == 0:
		draw_rect(Rect2(middle - 6.0, box.position.y + 3.0, 12, 4), warn_color if going else calm_color)
