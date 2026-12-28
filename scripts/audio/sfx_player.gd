class_name SfxPlayer
extends Node
## Plays a synthesized sound effect. Connect any signal to play(), the same
## way SquashStretch listens for jumps (use unbinds in the connection when
## the signal carries arguments).
##
## Each sound gets its own short-lived AudioStreamPlayer under the scene
## root, so overlapping sounds don't cut each other off and a sound keeps
## playing after its owner is freed (an enemy's explosion, a pickup's chime).

signal played

@export var recipe: SfxRecipe
## Random pitch change per play, as a fraction. Stops repeats sounding robotic.
@export_range(0.0, 0.5) var pitch_jitter: float = 0.05
@export var volume_db: float = 0.0
@export var bus: StringName = VolumeSettings.SFX


func _ready() -> void:
	# Synthesize while the scene loads. Left to the first play, the longer
	# sounds take most of a frame or more in the middle of the action.
	if recipe:
		recipe.get_stream()


func play() -> void:
	if recipe == null or not is_inside_tree():
		return
	var stream: AudioStreamWAV = recipe.get_stream()
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = bus
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	# Keeps playing when the game pauses: a sound already started should
	# finish, and menu sounds play while the game is paused.
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(player)
	player.play()
	# Freed on a real-time timer rather than `finished`, which never fires
	# under the dummy audio driver used by headless runs.
	var seconds: float = stream.get_length() / player.pitch_scale + 0.1
	get_tree().create_timer(seconds, true, false, true).timeout.connect(player.queue_free)
	played.emit()
