class_name StarSwitch
extends Node2D
## A switch only Evie's shuriken sets off. It holds `gate` shut until then, or
## keeps `signs` dark, or both. Or it turns `belt` round for a while, and
## can be set off again once that runs back.
## Where it hangs decides the throw it takes, e.g. set into a wall's upper
## corner, only a diagonal one reaches it.
##
## It ties them together for the player: her mark on the gate (or the first
## sign), and a line of light running from there to the switch.

signal switched
## Something else hit it.
signal resisted

const DASH: float = 4.0
const GAP: float = 4.0
## Pixels per second the dashes drift toward the switch.
const DRIFT: float = 12.0

@export var gate: ArenaGate
## Signs to stand on that it lights for good (NeonSign.waits_for_switch).
@export var signs: Array[NeonSign] = []
## A belt right under it, which it turns round (ConveyorBelt.turn).
@export var belt: ConveyorBelt
@export var size: Vector2 = Vector2(16, 28)
@export var housing_color: Color = Color(0.2, 0.15, 0.32)

var _gate_mark: SisterMark
var _drift: float = 0.0

@onready var _lock: AbilityLock = $Lock
@onready var _mark: SisterMark = $Mark


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	($Lock/CollisionShape2D as CollisionShape2D).shape = box
	_lock.opened.connect(_on_opened)
	_lock.refused.connect(resisted.emit)
	if gate:
		# The gate opens itself as it gets ready, which may be after this.
		gate.close.call_deferred()
	_gate_mark = SisterMark.new()
	_gate_mark.name = "SwitchMark"
	_gate_mark.who = _mark.who
	_gate_mark.position = Vector2(0, -gate.height / 2.0) if gate else Vector2(0, -14)
	if belt:
		_gate_mark.position = belt.to_local(global_position) * Vector2(1, 0) + Vector2(0, ConveyorBelt.HEIGHT / 2.0)
		belt.turned_back.connect(_on_turned_back)
	# Later: it may still be adding its own children.
	_get_target().add_child.call_deferred(_gate_mark)


func _process(delta: float) -> void:
	if is_on():
		return
	var before: int = int(_drift)
	_drift = fposmod(_drift + DRIFT * delta, DASH + GAP)
	if int(_drift) != before:
		queue_redraw()


func is_on() -> bool:
	return _lock.is_open()


func _get_target() -> Node2D:
	if belt:
		return belt
	return gate if gate else signs[0]


func _on_opened() -> void:
	if gate:
		gate.open()
	for neon in signs:
		neon.switch_on()
	if belt:
		belt.turn()
	elif not gate:
		_gate_mark.hide()
	_mark.modulate = Color(0.4, 0.4, 0.4)
	queue_redraw()
	switched.emit()


func _on_turned_back() -> void:
	_lock.lock()
	_mark.modulate = Color.WHITE
	queue_redraw()


## From the top edge of what it works to this switch: along, then straight up or down.
func get_line() -> PackedVector2Array:
	if belt:
		return PackedVector2Array([Vector2(0, belt.global_position.y - global_position.y), Vector2(0, size.y / 2.0)])
	var top: Vector2 = to_local(_get_target().global_position - Vector2(0, gate.height if gate else 0.0)).round()
	return PackedVector2Array([top, Vector2(0, top.y), Vector2(0, size.y / 2.0)])


func _draw_line_to_gate() -> void:
	var line: PackedVector2Array = get_line()
	var walked: float = 0.0
	for i in line.size() - 1:
		var length: float = line[i].distance_to(line[i + 1])
		for step in int(length):
			if fposmod(walked + step - floorf(_drift), DASH + GAP) < DASH:
				var at: Vector2 = line[i].move_toward(line[i + 1], step).round()
				draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), _mark.color)
		walked += length


func _draw() -> void:
	if not is_on():
		_draw_line_to_gate()
	var box := Rect2(-size / 2.0, size)
	draw_rect(box, housing_color)
	var rim: Color = _mark.color if not is_on() else housing_color.lightened(0.3)
	draw_rect(Rect2(box.position, Vector2(1, size.y)), rim)
	draw_rect(Rect2(box.position + Vector2(0, size.y - 1), Vector2(size.x, 1)), rim)
	draw_rect(Rect2(box.position, Vector2(size.x, 1)), rim)
