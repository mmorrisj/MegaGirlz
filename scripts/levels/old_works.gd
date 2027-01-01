extends Node2D
## The Old Works, the first search for Dr. Vale: a yard at night, then halls
## full of machines that only Hush can stop. She is on the team here, and goes
## first. So far it ends after her three rooms.
##
## Being caught by a hammer costs 1 health and puts her back at the room's
## repair post.

## Emitted when the stage is over.
signal finished
## Emitted as she walks through the door.
signal cleared

@export var party: Party
@export var door: StageDoor
@export var music: MusicPlayer
## Seconds between the door and the stage finishing.
@export var finish_delay: float = 2.0


func _ready() -> void:
	door.entered.connect(_on_door_entered)
	($Lift as MadLift).party = party
	for node in get_children():
		var hammer := node as Hammer
		if hammer:
			hammer.party = party
			hammer.caught.connect(party.fall_into_pit)


func _on_door_entered() -> void:
	# Nothing may hurt her once the stage is won.
	for sister in party.members:
		sister.get_hurtbox().make_invulnerable(finish_delay + 1.0)
	music.fade_out(0.5)
	cleared.emit()
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()
