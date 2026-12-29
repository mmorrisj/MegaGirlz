class_name BossHealthBar
extends CanvasLayer
## Top-right health bar for a boss: one segment per hit point, in the boss's
## glow color, drawn in code on its own canvas layer.
##
## fill() shows it filling up from empty, the way a Mega Man boss makes its
## entrance; from then on it follows the boss's health.

## Emitted for each segment that lights up during fill().
signal segment_filled
## Emitted when fill() is done (not if it was cut short by clear()).
signal filled

var health: HealthComponent

## Top-right corner of the bar, measured from the top-right of the screen.
@export var margin: Vector2 = Vector2(10, 8)
@export var segment_size: Vector2 = Vector2(3, 6)
@export var segment_gap: float = 1.0
@export var fill_color: Color = Color(2.2, 0.8, 0.35)
@export var empty_color: Color = Color(0.12, 0.12, 0.16)
@export var frame_color: Color = Color(0.07, 0.07, 0.1)

## Seconds fill() takes.
@export var fill_time: float = 0.8
@export var fill_sound: SfxRecipe = preload("res://assets/audio/sfx/bar_fill.tres")

var _canvas: Node2D
## Seconds since fill() started, or -1 when it isn't filling.
var _fill_elapsed: float = -1.0
var _segments_lit: int = 0


func _ready() -> void:
	_canvas = Node2D.new()
	_canvas.name = "Segments"
	add_child(_canvas)
	_canvas.draw.connect(_draw_segments)
	var sound := SfxPlayer.new()
	sound.recipe = fill_sound
	sound.pitch_jitter = 0.0
	add_child(sound)
	segment_filled.connect(sound.play)


## Shows the bar and fills it from empty.
func fill() -> void:
	_fill_elapsed = 0.0
	_segments_lit = 0
	show()


## Hides the bar, stopping a fill halfway.
func clear() -> void:
	_fill_elapsed = -1.0
	hide()


## How many segments are lit right now.
func get_shown_health() -> int:
	if _fill_elapsed < 0.0:
		return health.health
	return mini(_segments_lit, health.health)


func _physics_process(delta: float) -> void:
	if _fill_elapsed < 0.0:
		return
	_fill_elapsed += delta
	var lit: int = mini(int(_fill_elapsed / fill_time * health.max_health), health.max_health)
	while _segments_lit < lit:
		_segments_lit += 1
		segment_filled.emit()
	if _segments_lit >= health.max_health:
		_fill_elapsed = -1.0
		filled.emit()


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
	var shown: int = get_shown_health()
	for i in health.max_health:
		var color: Color = fill_color if i < shown else empty_color
		_canvas.draw_rect(Rect2(top_left + Vector2(i * step, 0.0), segment_size), color)
