class_name CrumblingFloor
extends StaticBody2D
## A stretch of cave floor that shakes, then breaks up and falls. restore()
## puts it back. Origin at the left end of its surface.
##
## With `underfoot` on it shows cracks and gives way under anyone who stands on
## it; Lucy's smash breaks it at once. Otherwise something has to call
## crumble(), or cave_in() from a trigger area's signal.

signal shaking
signal broke

const TILES: Texture2D = preload("res://assets/tiles/magic_cliffs/cave.png")
const TILE: float = 16.0
## The crack's x in a tile, every 2 px down.
const CRACK: Array[int] = [3, 4, 6, 7, 6, 4, 5, 7, 9, 10, 9, 8]
const CRACK_COLOR: Color = Color(1.0, 0.95, 0.75)

## Width in tiles.
@export var tiles: int = 4
@export var fall_gravity: float = 700.0
@export var underfoot: bool = false
## Seconds it shakes when stepped on or caved in.
@export var hold_time: float = 0.4

## Seconds left shaking, or -1.
var _shake_left: float = -1.0
var _broken: bool = false
var _since_broken: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _feet: Area2D = $Feet
@onready var _lock: AbilityLock = $Lock


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tiles * TILE, 2.0 * TILE)
	_shape.shape = rect
	_shape.position = Vector2(tiles * TILE / 2.0, TILE)
	var strip := RectangleShape2D.new()
	strip.size = Vector2(tiles * TILE - 4.0, 6)
	for area: Area2D in [_feet, _lock]:
		var area_shape: CollisionShape2D = area.get_child(0)
		area_shape.shape = strip
		area_shape.position = Vector2(tiles * TILE / 2.0, -2)
	_lock.monitorable = underfoot
	_lock.opened.connect(crumble.bind(0.0))


func is_broken() -> bool:
	return _broken


func is_shaking() -> bool:
	return _shake_left >= 0.0


## Shakes for `seconds`, then gives way.
func crumble(seconds: float) -> void:
	if _broken:
		return
	if _shake_left >= 0.0:
		# Already on its way: the sooner end counts.
		_shake_left = minf(_shake_left, seconds)
		return
	_shake_left = seconds
	shaking.emit()


## For a trigger area's body_entered signal.
func cave_in(_body: Node2D = null) -> void:
	crumble(hold_time)


func restore() -> void:
	_shake_left = -1.0
	_broken = false
	_shape.set_deferred("disabled", false)
	show()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if underfoot and not _broken and _shake_left < 0.0:
		for body in _feet.get_overlapping_bodies():
			var sister := body as Sister
			if sister and sister.is_on_floor():
				cave_in()
	if _shake_left >= 0.0:
		_shake_left -= delta
		if _shake_left < 0.0:
			_break()
		queue_redraw()
	elif _broken and visible:
		_since_broken += delta
		queue_redraw()
		if _since_broken > 1.5:
			hide()


func _break() -> void:
	_broken = true
	_since_broken = 0.0
	_shape.set_deferred("disabled", true)
	broke.emit()


func _draw() -> void:
	for i in tiles:
		var at := Vector2(i * TILE, 0)
		if _broken:
			# Every block falls at its own time, turning into loose rock.
			var falling: float = maxf(_since_broken - (i * 7 % 5) * 0.04, 0.0)
			at.y += 0.5 * fall_gravity * falling * falling
			if falling > 0.0:
				Boulders.draw(self, at + Vector2(TILE, TILE) / 2.0, 2 + i % 2)
				Boulders.draw(self, at + Vector2(TILE / 2.0, TILE * 1.5), 2)
				continue
		elif _shake_left >= 0.0:
			at.y += (int(_shake_left * 20.0) + i) % 2
		_draw_tile(at, Vector2i(1 + i % 2, 0))
		_draw_tile(at + Vector2(0, TILE), Vector2i(3 + i % 2, 4))
		if underfoot:
			_draw_crack(at, i % 2 == 1)


## A pale crack from the surface down, leaning one way or the other.
func _draw_crack(at: Vector2, mirrored: bool) -> void:
	for step in CRACK.size():
		var x: float = TILE - 1.0 - CRACK[step] if mirrored else float(CRACK[step])
		draw_rect(Rect2(at + Vector2(x + 1, step * 2), Vector2(1, 2)), Color(0.03, 0.06, 0.07))
		draw_rect(Rect2(at + Vector2(x, step * 2), Vector2(1, 2)), CRACK_COLOR)


func _draw_tile(at: Vector2, cell: Vector2i) -> void:
	draw_texture_rect_region(TILES, Rect2(at.round(), Vector2(TILE, TILE)), Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)))
