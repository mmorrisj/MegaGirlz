class_name ReadyBanner
extends CanvasLayer
## Flashes READY as a stage starts, then removes itself. It never takes
## control away: she can run off while it shows. Place it in a stage.
##
## Only the word blinks; the dark plate behind it, which keeps it readable on
## any background, stays still.

@export var flash_count: int = 4
## Seconds the word is shown and hidden in each flash. Together at least a
## third of a second: faster flashing can be uncomfortable to look at.
@export var on_time: float = 0.25
@export var off_time: float = 0.12

var _time: float = 0.0

@onready var _label: PixelLabel = $Label


func _physics_process(delta: float) -> void:
	_time += delta
	var period: float = on_time + off_time
	_label.visible = fmod(_time, period) < on_time
	if _time >= period * flash_count - off_time:
		queue_free()
