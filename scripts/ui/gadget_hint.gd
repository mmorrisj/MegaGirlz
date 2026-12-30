class_name GadgetHint
extends PixelLabel
## Teaches a gadget: while the sister on stage carries one the player hasn't
## used yet, a line at the bottom of the screen names it and its button.

## Kinds the player has used this run.
static var learned: Array[GadgetKind] = []

@export var keyboard_button: String = "I"
@export var controller_button: String = "Y"


## Shows or hides itself for the sister on stage.
func update_for(sister: Sister) -> void:
	var gadget: Gadget = sister.get_gadget_slot().get_gadget()
	if gadget and not gadget.is_full() and not learned.has(gadget.kind):
		learned.append(gadget.kind)
	visible = gadget != null and not learned.has(gadget.kind)
	if visible:
		var button: String = controller_button if PlayerManager.player_one_joypad >= 0 else keyboard_button
		text = "%s - PRESS %s" % [gadget.kind.display_name, button]
