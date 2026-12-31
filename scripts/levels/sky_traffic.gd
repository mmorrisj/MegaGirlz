class_name SkyTraffic
extends Node2D
## What makes a SkyRun feel fast: bikes that overtake in the background, and
## buildings that rush by. Connect a run's `started` and `stopped` to it.
##
## Its Sprite2D children are the bikes. They are only a backdrop: dimmed, behind
## everything, and nothing on them glows.

## A bike comes into view (its engine plays then).
signal passed

## Layers that rush by while a run is on.
@export var layers: Array[Parallax2D] = []
## How fast each of them does, in pixels per second.
@export var layer_speeds: Array[float] = []
## Seconds until they rush at full speed, and until they are calm again.
@export var ease_time: float = 1.5
## Pixels per second a bike flies.
@export var bike_speed: float = 330.0
## Seconds between one bike and the next.
@export var gap: float = 2.8

var _on: bool = false
var _rush: float = 0.0
var _wait: float = 0.0
var _next: int = 0
var _bikes: Array[Sprite2D] = []


func _ready() -> void:
	for child in get_children():
		if child is Sprite2D:
			_bikes.append(child)
			child.hide()


func start() -> void:
	_on = true
	_wait = gap / 2.0


func stop() -> void:
	_on = false


func is_on() -> bool:
	return _on


## How fast the buildings rush right now, from 0 to 1.
func get_rush() -> float:
	return _rush


func _physics_process(delta: float) -> void:
	_rush = move_toward(_rush, 1.0 if _on else 0.0, delta / ease_time)
	if _rush > 0.0:
		for i in layers.size():
			var layer: Parallax2D = layers[i]
			# The layer repeats, so going round once changes nothing.
			layer.scroll_offset.x = fposmod(layer.scroll_offset.x - layer_speeds[i] * _rush * delta, layer.repeat_size.x)
	_move_bikes(delta)


func _move_bikes(delta: float) -> void:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	for bike in _bikes:
		if bike.visible:
			bike.global_position.x += bike_speed * delta
			if bike.global_position.x > view.end.x + bike.texture.get_width():
				bike.hide()
	if not _on or _bikes.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = gap
	var bike: Sprite2D = _bikes[_next]
	_next = (_next + 1) % _bikes.size()
	bike.global_position.x = view.position.x - bike.texture.get_width() / 2.0
	bike.show()
	passed.emit()
