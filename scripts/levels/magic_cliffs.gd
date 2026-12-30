extends Node2D
## Magic Cliffs stage: a horizontal scrolling section with parallax layers.
##
## Falling into a pit, or being caught by the avalanche in its cave, costs the
## active sister 1 health and puts her back at the last checkpoint (see Party).
## Beating the boss finishes the stage a few seconds later (Main then returns
## to stage select).

## Emitted when the stage is over.
signal finished

@export var party: Party
@export var room_camera: RoomCamera
@export var avalanche: Avalanche
@export var boss_arena: BossArena
@export var music: MusicPlayer
## This far below the screen the sister has fallen out of the stage.
@export var fall_margin: float = 80.0
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 4.0


func _ready() -> void:
	boss_arena.cleared.connect(_on_cleared)
	avalanche.caught.connect(party.fall_into_pit)
	avalanche.fell.connect(party.fall_back_to)


func _on_cleared() -> void:
	# Fade the music so the Stage clear jingle plays alone.
	music.fade_out(1.0)
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()


func _physics_process(_delta: float) -> void:
	if room_camera.has_fallen_out(fall_margin):
		party.fall_into_pit()
