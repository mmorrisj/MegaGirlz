class_name Searchlight
extends Area2D
## A lamp whose light the sisters must not be seen in. What it sees is exactly
## the light it draws (get_beam). It can sweep to and fro, shine straight up, or
## lie along the ground; `aim` decides. Hush's silence puts it out for a moment,
## if it is low enough for her to reach. A SearchlightYard does the looking.
## Its origin is the lamp.

const HOUSING: Vector2 = Vector2(20, 14)

## Where the middle of the light ends, from the lamp.
@export var aim: Vector2 = Vector2(0, 180)
## The other end of its sweep; the same as `aim` for a lamp that stays put.
@export var aim_end: Vector2 = Vector2(0, 180)
## Seconds there and back.
@export var period: float = 2.6
## Where in its sweep it starts, from 0 to 1.
@export_range(0.0, 1.0) var start_at: float = 0.0
## The light's width at the lamp and at its end.
@export var near_width: float = 10.0
@export var far_width: float = 56.0
## The light ends at this height, in the level: the ground.
@export var floor_y: float = 208.0
## The pole it stands on or hangs from, down (or up) to this far from it. 0: none.
@export var pole: float = 0.0
@export var pole_color: Color = Color(0.13, 0.17, 0.18)
## Off for a lamp that is part of something else, e.g. the Night Watch's face.
@export var housing: bool = true
@export var housing_color: Color = Color(0.24, 0.31, 0.31)
## The light, and the light once it has seen her. Above 1.0 they glow.
@export var light_color: Color = Color(1.9, 1.75, 1.1)
@export var alarm_color: Color = Color(2.4, 0.3, 0.25)

## From 0 to 1: how sure it is that it sees her. Set by the yard.
var suspicion: float = 0.0:
	set(value):
		if value != suspicion:
			suspicion = value
			queue_redraw()

var _time: float = 0.0
var _silenced: bool = false
var _out: bool = false


func _ready() -> void:
	# Only so that silence can tell how near the lamp is.
	var box := RectangleShape2D.new()
	box.size = HOUSING
	($CollisionShape2D as CollisionShape2D).shape = box
	_time = start_at * period
	var stoppable: Stoppable = get_node_or_null(^"Stoppable")
	if stoppable:
		stoppable.stopped.connect(_set_silenced.bind(true))
		stoppable.resumed.connect(_set_silenced.bind(false))


func is_lit() -> bool:
	return not _silenced and not _out


## Out for good, unless someone calls light_up().
func go_out() -> void:
	_out = true
	suspicion = 0.0
	queue_redraw()


func light_up() -> void:
	_out = false
	queue_redraw()


## Sweeps from `from` to `to` and back, starting now. The same place twice: it
## stays there.
func sweep(from: Vector2, to: Vector2) -> void:
	aim = from
	aim_end = to
	_time = 0.0
	queue_redraw()


## The light `later` seconds from now, in the level.
func get_beam(later: float = 0.0) -> PackedVector2Array:
	var at: float = 0.5 - 0.5 * cos((_time + later) * TAU / period)
	var end: Vector2 = aim.lerp(aim_end, at)
	var side: Vector2 = end.normalized().orthogonal()
	var beam := PackedVector2Array([
		side * near_width / 2.0, end + side * far_width / 2.0,
		end - side * far_width / 2.0, -side * near_width / 2.0])
	beam = global_transform * beam
	if aim.y <= 0.0:
		return beam
	var above := PackedVector2Array([
		Vector2(global_position.x - 2000.0, floor_y - 2000.0), Vector2(global_position.x + 2000.0, floor_y - 2000.0),
		Vector2(global_position.x + 2000.0, floor_y), Vector2(global_position.x - 2000.0, floor_y)])
	return Geometry2D.intersect_polygons(beam, above)[0]


## Is any of `box` (in the level) in the light, `later` seconds from now?
func sees(box: Rect2, later: float = 0.0) -> bool:
	if not is_lit():
		return false
	var corners := PackedVector2Array([
		box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	return not Geometry2D.intersect_polygons(get_beam(later), corners).is_empty()


func _set_silenced(silenced: bool) -> void:
	_silenced = silenced
	suspicion = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if aim == aim_end:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if pole != 0.0:
		draw_rect(Rect2(-2, minf(pole, 0.0), 4, absf(pole)), pole_color)
	if is_lit():
		_draw_light()
	elif not _out:
		# Where the light will be again when the silence ends.
		_draw_edge(global_transform.affine_inverse() * get_beam(), Color(light_color, 0.12))
	if not housing:
		return
	draw_rect(Rect2(-HOUSING / 2.0, HOUSING), housing_color)
	draw_rect(Rect2(-HOUSING / 2.0, Vector2(HOUSING.x, 1)), housing_color.lightened(0.35))
	var lens: Color = light_color.lerp(alarm_color, suspicion) if is_lit() else housing_color.darkened(0.6)
	draw_circle((aim.lerp(aim_end, 0.5).normalized() * 5.0).round(), 4.0, lens)


func _draw_light() -> void:
	var beam: PackedVector2Array = global_transform.affine_inverse() * get_beam()
	var color: Color = light_color.lerp(alarm_color, suspicion)
	var length: float = maxf(aim.length(), aim_end.length())
	var colors := PackedColorArray()
	for point in beam:
		colors.append(Color(color, lerpf(0.22, 0.1, clampf(point.length() / length, 0.0, 1.0))))
	draw_polygon(beam, colors)
	# There is no doubt where it ends.
	_draw_edge(beam, Color(color, 0.4))


func _draw_edge(beam: PackedVector2Array, color: Color) -> void:
	var outline: PackedVector2Array = beam.duplicate()
	outline.append(beam[0])
	draw_polyline(outline, color, 1.0)
