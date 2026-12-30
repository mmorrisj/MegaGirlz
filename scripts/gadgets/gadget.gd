class_name Gadget
extends SisterAbility
## Base for a robotic attachment a sister picks up. It is an ability with its
## own button and a limited number of uses, added and removed while playing
## by her GadgetSlot. Override _can_use() and _use().
##
## It comes after her own abilities, so while one of those moves her (a dash,
## a slide, the rope) the button does nothing and costs nothing.

## Emitted for each use.
signal used
## Emitted when it breaks off: used up, or she was knocked out.
signal popped

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

@export var pop_sound: SfxRecipe = preload("res://assets/audio/sfx/gadget_pop.tres")
## Drawn over her in every pose. Must mirror the shared sprite's animations.
@export var steel_frames: SpriteFrames
## The glowing parts, tinted in her signature color.
@export var glow_frames: SpriteFrames
## Brightness of the glowing parts (above 1.0 glows).
@export var glow_brightness: float = 1.8

## Set by the GadgetSlot before it is added.
var kind: GadgetKind
var uses_left: int = 0

var _overlays: Array[SpriteOverlay] = []


func _ready() -> void:
	super()
	refill()
	add_sound(popped, pop_sound)
	_add_overlay(steel_frames, Color.WHITE)
	var glow: Color = body.signature_color.lerp(Color.WHITE, 0.4) * glow_brightness
	glow.a = 1.0
	_add_overlay(glow_frames, glow)


func _exit_tree() -> void:
	for overlay in _overlays:
		if is_instance_valid(overlay):
			overlay.queue_free()
	_overlays.clear()


func refill() -> void:
	uses_left = kind.max_uses


func is_full() -> bool:
	return uses_left == kind.max_uses


func process_movement(_delta: float) -> bool:
	if uses_left == 0:
		_pop_when_spent()
	elif body.input and body.input.is_gadget_just_pressed() and _can_use():
		uses_left -= 1
		_use()
		used.emit()
	return false


## Leaving the stage or being hurt with no uses left: it's gone.
func cancel() -> void:
	if uses_left == 0:
		_pop_when_spent()


## Breaks it off in a burst of sparks. The GadgetSlot then removes it.
func pop() -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.amount = 16
	spark.color = body.signature_color.lerp(Color.WHITE, 0.4) * glow_brightness
	spark.direction = Vector2.UP
	spark.top_level = true
	body.get_parent().add_child(spark)
	spark.global_position = body.global_position + Vector2(body.facing * 8, 0)
	popped.emit()


## Whether a press does anything now. A press that can't costs no use.
func _can_use() -> bool:
	return true


func _use() -> void:
	pass


## True while its last use is still showing (e.g. the firing pose).
func _is_busy() -> bool:
	return false


func _pop_when_spent() -> void:
	if not _is_busy():
		# Deferred: she may be going through her abilities right now.
		body.get_gadget_slot().lose_spent.call_deferred()


func _add_overlay(frames: SpriteFrames, tint: Color) -> void:
	var sprite: AnimatedSprite2D = body.get_sprite()
	var overlay := SpriteOverlay.new()
	overlay.name = "GadgetOverlay"
	overlay.source = sprite
	overlay.sprite_frames = frames
	overlay.position = sprite.position
	overlay.self_modulate = tint
	_overlays.append(overlay)
	sprite.get_parent().add_child(overlay)
