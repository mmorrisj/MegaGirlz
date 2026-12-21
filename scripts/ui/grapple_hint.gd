class_name GrappleHint
extends CanvasLayer
## Teaches Lucy's rope: while a grapple point is in her reach (the one that
## glows), a line at the bottom of the screen says which button to hold.
## Once she has caught one, the hint never shows again this run.

## True once the player has grappled; shared by every Lucy this run.
static var learned: bool = false

@export var grapple: GrappleAbility
@export var keyboard_text: String = "HOLD SHIFT TO GRAPPLE"
@export var controller_text: String = "HOLD B TO GRAPPLE"

@onready var _label: PixelLabel = $Label


func _ready() -> void:
	hide()
	grapple.target_changed.connect(_on_target_changed)
	grapple.attached.connect(_on_attached)


func _on_target_changed(point: GrapplePoint) -> void:
	if learned or point == null:
		hide()
		return
	_label.text = controller_text if PlayerManager.player_one_joypad >= 0 else keyboard_text
	show()


func _on_attached() -> void:
	learned = true
	hide()
