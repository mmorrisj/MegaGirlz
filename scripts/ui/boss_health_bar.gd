class_name BossHealthBar
extends CanvasLayer
## Top-right health bar for a boss: one segment per hit point, in the boss's
## glow color, drawn in code on its own canvas layer.

var health: HealthComponent

## Top-right corner of the bar, measured from the top-right of the screen.
@export var margin: Vector2 = Vector2(10, 8)
@export var segment_size: Vector2 = Vector2(3, 6)
@export var segment_gap: float = 1.0
@export var fill_color: Color = Color(2.2, 0.8, 0.35)
@export var empty_color: Color = Color(0.12, 0.12, 0.16)
@export var frame_color: Color = Color(0.07, 0.07, 0.1)

var _canvas: Node2D


func _ready() -> void:
	_canvas = Node2D.new()
	_canvas.name = "Segments"
	add_child(_canvas)
	_canvas.draw.connect(_draw_segments)


func _process(_delta: float) -> void:
	if visible:
		_canvas.queue_redraw()


func _draw_segments() -> void:
	if health == null or not is_instance_valid(health):
		return
	var step: float = segment_size.x + segment_gap
	var width: float = health.max_health * step - segment_gap
	var screen_w: float = _canvas.get_viewport_rect().size.x
	var top_left := Vector2(screen_w - margin.x - width, margin.y)
	_canvas.draw_rect(Rect2(top_left - Vector2.ONE, Vector2(width + 2.0, segment_size.y + 2.0)), frame_color)
	for i in health.max_health:
		var color: Color = fill_color if i < health.health else empty_color
		_canvas.draw_rect(Rect2(top_left + Vector2(i * step, 0.0), segment_size), color)
