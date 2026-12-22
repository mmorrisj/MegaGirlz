class_name DustPuff
## A small puff of ground dust, thrown up by feet.

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const COLOR: Color = Color(0.95, 0.92, 0.82)


## Adds a puff to `level` at `at`, drifting along `direction`.
static func spawn(level: Node, at: Vector2, direction: Vector2, amount: int, speed: float) -> CPUParticles2D:
	var dust: CPUParticles2D = SPARK_SCENE.instantiate()
	dust.color = COLOR
	dust.direction = direction
	dust.spread = 25.0
	# Dust hangs and settles, unlike sparks.
	dust.gravity = Vector2(0, 60)
	dust.damping_min = speed
	dust.damping_max = speed * 2.0
	dust.lifetime = 0.35
	dust.amount = maxi(amount, 1)
	dust.initial_velocity_min = speed * 0.5
	dust.initial_velocity_max = speed
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 3.0
	level.add_child(dust)
	dust.global_position = at
	return dust
