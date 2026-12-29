class_name BossArena
extends Node2D
## A Mega Man style boss fight. When the active sister walks past the
## trigger, gates close on both sides, the boss health bar fills up, and
## then the boss wakes. She keeps control meanwhile. (The camera is the level's job: the arena sits in its own
## CameraRoom, so the screen scrolls to it as she walks in.)
##
## A team wipe during the fight opens the room again and resets the boss, so
## the next attempt starts from the checkpoint outside. Beating the boss
## opens the gates for good and shows "Stage clear" if the arena has a
## ClearBanner (a stage that ends at a door shows its own there).

signal fight_started
signal cleared

enum State { WAITING, FIGHTING, CLEARED }

@export var boss: Boss
@export var party: Party

var state: State = State.WAITING

@onready var _trigger: Area2D = $Trigger
@onready var _gates: Array[ArenaGate] = [$LeftGate, $RightGate]
@onready var _health_bar: BossHealthBar = $BossHealthBar
@onready var _clear_banner: CanvasLayer = get_node_or_null(^"ClearBanner")


func _ready() -> void:
	_trigger.body_entered.connect(_on_trigger_body_entered)
	boss.defeated.connect(_on_boss_defeated)
	party.team_respawned.connect(_on_team_respawned)
	_health_bar.health = boss.get_health()
	_health_bar.filled.connect(boss.start_fight)
	_health_bar.clear()
	if _clear_banner:
		_clear_banner.hide()


func _on_trigger_body_entered(body: Node2D) -> void:
	if state != State.WAITING or body != party.get_active():
		return
	state = State.FIGHTING
	for gate in _gates:
		gate.close()
	_health_bar.fill()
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
	if _clear_banner:
		_clear_banner.show()
	cleared.emit()


func _open_room() -> void:
	for gate in _gates:
		gate.open()
	_health_bar.clear()
