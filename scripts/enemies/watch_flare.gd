class_name WatchFlare
extends Node2D
## The Night Watch's flare: its light fills the hall, except for the shadows
## behind the crates. What is drawn dark is what is safe; both come from
## get_shadows(). Its parent's crates and hall are given by the boss.

## Above 1.0 would be too bright for so much of the screen.
@export var color: Color = Color(1.0, 0.93, 0.68)
## How strong it gets while it swells, and at the moment it burns.
@export_range(0.0, 1.0) var swell_strength: float = 0.24
@export_range(0.0, 1.0) var burn_strength: float = 0.5
@export var fade_time: float = 0.45

## The hall, in the level, and what casts shadows in it.
var hall: Rect2 = Rect2()
var crates: Array[LiftingCover] = []
## Where the light comes from, in the level.
var source: Vector2 = Vector2.ZERO
## 0 to 1 while it swells.
var swelling: float = 0.0:
	set(value):
		swelling = value
		queue_redraw()

var _fading: float = 0.0


func burn() -> void:
	swelling = 0.0
	_fading = 1.0


func stop() -> void:
	swelling = 0.0
	_fading = 0.0
	queue_redraw()


## Is she safe? Judged by her middle and her chest, so a hair in the light
## doesn't count.
func is_safe(box: Rect2) -> bool:
	var middle: Vector2 = box.get_center()
	var chest: Vector2 = middle - Vector2(0, box.size.y * 0.3)
	for shadow in get_shadows():
		if Geometry2D.is_point_in_polygon(middle, shadow) and Geometry2D.is_point_in_polygon(chest, shadow):
			return true
	return false


## The dark behind every crate that is down, in the level.
func get_shadows() -> Array[PackedVector2Array]:
	var shadows: Array[PackedVector2Array] = []
	for crate in crates:
		if not crate.is_down():
			continue
		var box: Rect2 = crate.get_box()
		var away: float = signf(box.get_center().x - source.x)
		var near: float = box.position.x if away > 0.0 else box.end.x
		var far: float = box.end.x if away > 0.0 else box.position.x
		# Along the light that just passes over the crate's far top corner.
		var corner := Vector2(far, box.position.y)
		var end: float = far + away * maxf(0.0, box.size.y * absf(far - source.x) / maxf(corner.y - source.y, 1.0))
		var shadow := PackedVector2Array([Vector2(near, box.position.y), corner, Vector2(end, box.end.y), Vector2(near, box.end.y)])
		for piece in Geometry2D.intersect_polygons(shadow, _corners(hall)):
			shadows.append(piece)
	return shadows


static func _corners(box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])


func _process(delta: float) -> void:
	if _fading > 0.0:
		_fading = maxf(_fading - delta / fade_time, 0.0)
		queue_redraw()


func _draw() -> void:
	var strength: float = swelling * swell_strength + _fading * burn_strength
	if strength <= 0.0:
		return
	var shadows: Array[PackedVector2Array] = get_shadows()
	var lit: Array[PackedVector2Array] = [_corners(hall)]
	for shadow in shadows:
		var left: Array[PackedVector2Array] = []
		for piece in lit:
			left.append_array(Geometry2D.clip_polygons(piece, shadow))
		lit = left
	draw_set_transform_matrix(global_transform.affine_inverse())
	for piece in lit:
		draw_colored_polygon(piece, Color(color, strength))
	for shadow in shadows:
		draw_polyline(shadow, Color(color, minf(strength * 2.0, 0.7)), 1.0)
