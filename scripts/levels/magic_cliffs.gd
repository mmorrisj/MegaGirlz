extends Node2D
## Magic Cliffs stage: a horizontal scrolling section with parallax layers.
##
## Falling into a pit costs the active sister 1 health and puts her back at
## the last checkpoint (see Party). Beating the boss finishes the stage a
## few seconds later (Main then returns to stage select).

## Emitted when the stage is over.
signal finished

@export var party: Party
@export var boss_arena: BossArena
@export var music: MusicPlayer
## Below this height the sister has fallen out of the stage.
@export var fall_limit_y: float = 320.0
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 4.0


func _ready() -> void:
	boss_arena.cleared.connect(_on_cleared)


func _on_cleared() -> void:
	# Fade the music so the Stage clear jingle plays alone.
	music.fade_out(1.0)
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()


func _physics_process(_delta: float) -> void:
	if party.get_active().global_position.y > fall_limit_y:
		party.fall_into_pit()
