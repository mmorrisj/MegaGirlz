class_name Checkpoint
extends Area2D
## A post with a lamp. When the active sister touches it, it becomes the
## team's respawn point and the lamp lights in her color. Place its origin on
## the ground. It reaches up past a double jump, so nobody clears it by
## accident. Found through a group, so levels need no wiring.

const GROUP: StringName = &"checkpoints"

signal reached(checkpoint: Checkpoint, sister: Sister)

@export var post_color: Color = Color(0.35, 0.33, 0.4)
@export var unlit_color: Color = Color(0.25, 0.25, 0.3)
## Lamp brightness when lit (above 1.0 glows).
@export var lit_brightness: float = 2.2

var _lit: bool = false
var _lit_color: Color = Color.WHITE


func _ready() -> void:
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)


func is_lit() -> bool:
	return _lit


## Where a sister reappears: standing next to the post.
func get_respawn_position() -> Vector2:
	return global_position + Vector2(0, -20)


## Counts as `sister` touching it, for a level that saves without her doing so.
func reach(sister: Sister) -> void:
	reached.emit(self, sister)


func set_lit(lit: bool, color: Color) -> void:
	_lit = lit
	_lit_color = color
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	var sister := body as Sister
	if sister:
		reach(sister)


func _draw() -> void:
	draw_rect(Rect2(-1, -22, 2, 22), post_color)
	draw_rect(Rect2(-3, -1, 6, 1), post_color)
	var lamp: Color = unlit_color
	if _lit:
		lamp = _lit_color * lit_brightness
		lamp.a = 1.0
	draw_rect(Rect2(-2, -27, 4, 5), lamp)
