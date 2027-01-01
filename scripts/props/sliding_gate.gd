class_name SlidingGate
extends Area2D
## A wall of light that slides to and fro. Moving, nothing breaks it, and it
## burns whoever it runs into. Stopped by Hush's silence it is an
## EnergyBarrier like any other: Gigi dashes through, and it is gone for good.
## Its origin is its foot at the left end of its way.

## It has run into the active sister.
signal caught

@export var travel: float = 176.0
## Seconds there and back.
@export var period: float = 1.9
@export var height: float = 224.0
## How near her middle it may come.
@export var burn_reach: float = 11.0

## Set by the level.
var party: Party = null

var _time: float = 0.0
var _start: float = 0.0

@onready var _barrier: EnergyBarrier = $Barrier
@onready var _lock: AbilityLock = $Barrier/Lock
@onready var _wall: CollisionShape2D = $Barrier/CollisionShape2D


func _ready() -> void:
	_start = position.x
	# Only so that silence can tell how near it is.
	var box := RectangleShape2D.new()
	box.size = Vector2(8, height)
	var shape: CollisionShape2D = $CollisionShape2D
	shape.shape = box
	shape.position = Vector2(0, -height / 2.0)
	_hold(false)
	var stoppable: Stoppable = $Stoppable
	stoppable.stopped.connect(_hold.bind(true))
	stoppable.resumed.connect(_hold.bind(false))
	_barrier.broken.connect(queue_free, CONNECT_DEFERRED)


func _hold(still: bool) -> void:
	_lock.opens_for = &"dash" if still else &""
	# Moving, it would push her through; then it burns her instead.
	_wall.set_deferred(&"disabled", not still)


func _physics_process(delta: float) -> void:
	_time += delta
	position.x = roundf(_start + travel * (0.5 - 0.5 * cos(_time * TAU / period)))
	if party == null:
		return
	var sister: Sister = party.get_active()
	if not party.is_down(sister) and absf(sister.global_position.x - global_position.x) < burn_reach:
		caught.emit()
