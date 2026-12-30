class_name Hitbox
extends Area2D
## An attack's hit area. While monitoring (the attack's active frames), it
## damages every Hurtbox it touches.

signal hit_landed(hurtbox: Hurtbox)
## A shield stopped it (see Hurtbox.blocker).
signal hit_blocked(hurtbox: Hurtbox)

@export var damage: int = 1
## Which attack this is (e.g. &"sword", &"smash"), so whatever it hits can
## be weak or tough against it. See Hurtbox.damage_filter.
@export var attack: StringName = &""
## Keep hitting whatever it still overlaps, not just on first touch (e.g. an
## enemy's body). The hurtbox's invulnerability spaces the hits out.
@export var continuous: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if not continuous or not monitoring:
		return
	for area in get_overlapping_areas():
		_on_area_entered(area)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null:
		return
	if hurtbox.try_block(global_position, attack):
		hit_blocked.emit(hurtbox)
	elif hurtbox.receive_hit(damage, global_position, attack):
		hit_landed.emit(hurtbox)
