class_name KnockoutEffect
extends Node
## What a sister leaves behind when she is knocked out: she flashes white
## and bursts into a ring of sparks in her color, and the game freezes for a
## moment so it registers. Connect her health's died signal to play().

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

@export var body: Sister
@export var spark_amount: int = 28
@export var spark_speed: float = 120.0
@export var spark_time: float = 0.6
## Above 1.0 so the sparks and flash glow with HDR glow.
@export var brightness: float = 2.2
@export var flash_time: float = 0.35
@export var freeze_time: float = 0.2
@export_range(0.0, 1.0) var shake: float = 0.6


func play() -> void:
	var level: Node = body.get_parent()
	var flash: Afterimage = Afterimage.spawn(body, 1.0, flash_time)
	flash.modulate = Color(brightness, brightness, brightness)
	# In front of whoever takes over where she stood.
	level.move_child(flash, -1)
	var sparks: CPUParticles2D = SPARK_SCENE.instantiate()
	var color: Color = body.signature_color * brightness
	color.a = 1.0
	sparks.color = color
	sparks.amount = spark_amount
	sparks.lifetime = spark_time
	# A ring: every way at once, at nearly the same speed, without falling.
	sparks.spread = 180.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = spark_speed * 0.85
	sparks.initial_velocity_max = spark_speed
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 3.0
	level.add_child(sparks)
	sparks.global_position = body.global_position
	ShakeCamera.shake(get_tree(), shake)
	HitStop.freeze(get_tree(), freeze_time)
