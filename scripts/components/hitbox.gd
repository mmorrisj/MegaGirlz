class_name Hitbox
extends Area2D
## An attack's hit area. While monitoring (the attack's active frames), it
## damages every Hurtbox it touches.

signal hit_landed(hurtbox: Hurtbox)

@export var damage: int = 1


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox and hurtbox.receive_hit(damage, global_position):
		hit_landed.emit(hurtbox)
