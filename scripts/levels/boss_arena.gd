class_name BossArena
extends Node2D
## A Mega Man style boss room inside a scrolling stage. When the active
## sister walks past the trigger, gates close on both sides, the camera
## pans to frame the arena and stays there, the boss health bar appears, and the boss wakes up.
##
## A team wipe during the fight opens the room again and resets the boss, so
## the next attempt starts from the checkpoint outside. Beating the boss
## opens the gates for good and shows "Stage clear".

signal fight_started
signal cleared

enum State { WAITING, FIGHTING, CLEARED }

@export var boss: GuardianBot
@export var party: Party
@export var camera: Camera2D
## Camera limits while the fight is on, in world x.
@export var camera_left: int = 0
@export var camera_right: int = 480

var state: State = State.WAITING

var _saved_limits: Vector2i

@onready var _trigger: Area2D = $Trigger
@onready var _gates: Array[ArenaGate] = [$LeftGate, $RightGate]
@onready var _health_bar: BossHealthBar = $BossHealthBar
@onready var _clear_banner: CanvasLayer = $ClearBanner
@onready var _camera_pan: CameraLimitsPan = $CameraPan


func _ready() -> void:
	_trigger.body_entered.connect(_on_trigger_body_entered)
	boss.defeated.connect(_on_boss_defeated)
	party.team_respawned.connect(_on_team_respawned)
	_camera_pan.camera = camera
	_health_bar.health = boss.get_health()
	_health_bar.hide()
	_clear_banner.hide()


func _on_trigger_body_entered(body: Node2D) -> void:
	if state != State.WAITING or body != party.get_active():
		return
	state = State.FIGHTING
	for gate in _gates:
		gate.close()
	_saved_limits = Vector2i(camera.limit_left, camera.limit_right)
	_camera_pan.pan_to(camera_left, camera_right)
	_health_bar.show()
	boss.start_fight()
	fight_started.emit()


func _on_team_respawned() -> void:
	if state != State.FIGHTING:
		return
	state = State.WAITING
	_open_room()
	boss.reset_fight()


func _on_boss_defeated() -> void:
	state = State.CLEARED
	_open_room()
	_clear_banner.show()
	cleared.emit()


func _open_room() -> void:
	for gate in _gates:
		gate.open()
	_camera_pan.pan_to(_saved_limits.x, _saved_limits.y)
	_health_bar.hide()
