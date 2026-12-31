class_name CargoRoom
extends Node2D
## One room of Sunset Harbor's cargo hall: a belt that drags her back to a
## press. Being caught, or falling into the water, costs 1 health and puts her
## back on the ledge at `start`, with everything in the room as it was at first.

const WIDTH: float = 480.0
const HUM: SfxRecipe = preload("res://assets/audio/sfx/belt_hum.tres")
## The belt speed at which the hum has its own pitch.
const HUM_SPEED: float = 90.0

@export var party: Party
@export var press: CargoPress
## Where she goes on after a miss: her middle, standing on the ledge.
@export var start: Marker2D
## Every belt in the room, the one to the press first.
@export var belts: Array[ConveyorBelt] = []
## Optional.
@export var chute: CrateChute
## What a try can use up: made anew for every try. Optional.
@export var obstacles: PackedScene
## Her middle is this low: she is in the water.
@export var water_y: float = 284.0

var _made: Node2D = null
var _hum: AudioStreamPlayer


func _ready() -> void:
	press.party = party
	press.caught.connect(_on_caught)
	if chute:
		chute.party = party
	party.team_respawned.connect(reset)
	_hum = AudioStreamPlayer.new()
	_hum.name = "Hum"
	_hum.bus = VolumeSettings.SFX
	_hum.stream = HUM.get_loop()
	add_child(_hum)
	reset()


func reset() -> void:
	for belt in belts:
		belt.reset()
	if chute:
		chute.reset()
	if obstacles == null:
		return
	if _made:
		remove_child(_made)
		_made.queue_free()
	_made = obstacles.instantiate()
	add_child(_made)


## What this try is made of, or null.
func get_obstacles() -> Node2D:
	return _made


## Everything in it stops for good.
func stand_still() -> void:
	press.stand_still()
	for belt in belts:
		belt.stand_still()


func has(sister: Sister) -> bool:
	var x: float = sister.global_position.x - global_position.x
	return x >= 0.0 and x < WIDTH


func is_humming() -> bool:
	return _hum.playing


func _physics_process(_delta: float) -> void:
	var sister: Sister = party.get_active()
	var inside: bool = has(sister)
	_update_hum(inside)
	if not inside or party.is_down(sister):
		return
	if sister.global_position.y - global_position.y > water_y:
		_on_caught()
	elif sister.is_on_floor() and not is_zero_approx(sister.get_platform_velocity().x):
		for belt in belts:
			belt.wake()


func _update_hum(inside: bool) -> void:
	var speed: float = absf(belts[0].get_speed())
	var audible: bool = inside and speed > 0.0
	if audible != _hum.playing:
		_hum.playing = audible
	if audible:
		_hum.pitch_scale = clampf(speed / HUM_SPEED, 0.6, 1.8)


func _on_caught() -> void:
	party.fall_back_to(start.global_position)
	reset()
