class_name SilenceRing
extends Node2D
## The ring of Hush's silence: spreads out from where she called for it and
## stops every Stoppable it reaches. Bosses don't stop, but one in the group
## HEARS is told (hear_silence), for an attack silence calls off.
## Drawn in code; frees itself when done.

const HEARS: StringName = &"hears_silence"

@export var reach: float = 64.0
@export var stop_time: float = 2.0
@export var spread_time: float = 0.2
@export var fade_time: float = 0.25
@export var color: Color = Color(0.49, 0.32, 0.81)
## Above 1.0 so it glows with HDR glow.
@export var brightness: float = 2.6

var _time: float = 0.0
## What it has stopped already.
var _done: Array[Stoppable] = []


func get_radius() -> float:
	return reach * minf(_time / spread_time, 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= spread_time + fade_time:
		queue_free()
		return
	if _time > spread_time + delta:
		return
	get_tree().call_group(HEARS, &"hear_silence", global_position, get_radius())
	for node in get_tree().get_nodes_in_group(Stoppable.GROUP):
		var stoppable := node as Stoppable
		if stoppable not in _done and stoppable.is_within(global_position, get_radius()):
			_done.append(stoppable)
			stoppable.stop(stop_time)


func _draw() -> void:
	var fade: float = 1.0 - clampf((_time - spread_time) / fade_time, 0.0, 1.0)
	var glow := Color(color.r * brightness, color.g * brightness, color.b * brightness, fade)
	draw_circle(Vector2.ZERO, get_radius(), Color(color, 0.16 * fade))
	draw_arc(Vector2.ZERO, get_radius(), 0.0, TAU, 48, glow, 2.0)
