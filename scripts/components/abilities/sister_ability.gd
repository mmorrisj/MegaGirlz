class_name SisterAbility
extends Node
## Base for a sister's ability. Add abilities as direct children of a Sister
## (she can have several); she calls these hooks from her physics step, so
## abilities run in a fixed order relative to her own movement. With several,
## child order decides who goes first (see Sister._ready).

var body: Sister


func _ready() -> void:
	body = get_parent() as Sister


## Runs before the sister's normal movement each physics frame. Return true
## while the ability controls movement; she then skips gravity, running, and
## jumping that frame.
func process_movement(_delta: float) -> bool:
	return false


## Called when jump is pressed but a normal jump isn't possible. Return true
## if the ability jumped.
func try_air_jump() -> bool:
	return false


## Called when attack is pressed. Return true if the ability handled it; the
## sister then does no normal attack (e.g. Lucy's smash).
func try_attack() -> bool:
	return false


## Animation to show instead of the movement animation, or empty for none.
func get_animation_override() -> StringName:
	return &""


## Frame of that animation to hold, for poses that follow the move instead of
## a clock (e.g. Lucy's swing), or -1 to play it normally.
func get_animation_frame() -> int:
	return -1


## True while this ability's move protects her from hits (e.g. an attack
## move that plows through enemies, like Lucy's smash).
func is_invulnerable() -> bool:
	return false


## Called when the sister leaves the stage (swapped out).
func cancel() -> void:
	pass


## Plays `recipe` each time `cue` fires. Abilities build their sound players
## in code, like their hitboxes, so every level that gives a sister an
## ability gets its sounds without wiring anything.
func add_sound(cue: Signal, recipe: SfxRecipe) -> SfxPlayer:
	var player := SfxPlayer.new()
	player.name = String(cue.get_name()).to_pascal_case() + "Sound"
	player.recipe = recipe
	add_child(player)
	cue.connect(player.play)
	return player
