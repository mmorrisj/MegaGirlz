class_name CrumblingFloor
extends StaticBody2D
## A stretch of cave floor that shakes, then breaks up and falls. restore()
## puts it back. Origin at the left end of its surface.

signal shaking
signal broke

const TILES: Texture2D = preload("res://assets/tiles/magic_cliffs/cave.png")
const TILE: float = 16.0

## Width in tiles.
@export var tiles: int = 4
@export var fall_gravity: float = 700.0

## Seconds left shaking, or -1.
var _shake_left: float = -1.0
var _broken: bool = false
var _since_broken: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tiles * TILE, 2.0 * TILE)
	_shape.shape = rect
	_shape.position = Vector2(tiles * TILE / 2.0, TILE)


func is_broken() -> bool:
	return _broken


## Shakes for `seconds`, then gives way.
func crumble(seconds: float) -> void:
	if _broken or _shake_left >= 0.0:
		return
	_shake_left = seconds
	shaking.emit()


func restore() -> void:
	_shake_left = -1.0
	_broken = false
	_shape.set_deferred("disabled", false)
	show()
	queue_redraw()


func _physics_process(delta: float) -> void:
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


func _draw_tile(at: Vector2, cell: Vector2i) -> void:
	draw_texture_rect_region(TILES, Rect2(at.round(), Vector2(TILE, TILE)), Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)))
