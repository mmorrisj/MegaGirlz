class_name BotHatch
extends Node2D
## A hatch in the wall that puts out another robot when its own is destroyed,
## so one that is needed as a step can't be lost. The robot is its child, set
## up in the level as it should be each time.

## Seconds until the next one.
@export var rebuild_time: float = 1.5
@export var size: Vector2 = Vector2(36, 30)
@export var frame_color: Color = Color(0.22, 0.28, 0.28)
@export var dark_color: Color = Color(0.06, 0.08, 0.08)
## Above 1.0 so it glows: blinks while it makes another.
@export var lamp_color: Color = Color(2.2, 0.6, 0.25)

## What each robot is copied from; never in the level itself.
var _pattern: Node2D = null
var _time_left: float = 0.0


func _ready() -> void:
	var bot := get_child(0) as Node2D
	_pattern = bot.duplicate() as Node2D
	bot.tree_exited.connect(_on_bot_lost)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_pattern):
		_pattern.free()


func _on_bot_lost() -> void:
	# Also heard when the whole level goes away: then it never counts down.
	_time_left = rebuild_time


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	queue_redraw()
	_time_left -= delta
	if _time_left <= 0.0:
		var bot := _pattern.duplicate() as Node2D
		add_child(bot)
		bot.tree_exited.connect(_on_bot_lost)


func _draw() -> void:
	draw_rect(Rect2(-size / 2.0 - Vector2(2, 2), size + Vector2(4, 4)), frame_color)
	draw_rect(Rect2(-size / 2.0, size), dark_color)
	var lit: bool = _time_left > 0.0 and int(_time_left * 8.0) % 2 == 0
	draw_rect(Rect2(-3, -size.y / 2.0 - 6.0, 6, 2), lamp_color if lit else frame_color)
