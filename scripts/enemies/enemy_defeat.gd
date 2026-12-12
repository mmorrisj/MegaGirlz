class_name EnemyDefeat
## What every enemy does when destroyed: a burst of sparks in its color, a
## screen shake, and sometimes a health pickup left behind.

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/props/health_pickup.tscn")


static func burst(enemy: Node2D, color: Color, drop_chance: float, shake: float) -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.color = color
	spark.amount = 16
	enemy.get_parent().add_child(spark)
	spark.global_position = enemy.global_position
	ShakeCamera.shake(enemy.get_tree(), shake)
	if randf() < drop_chance:
		var pickup: HealthPickup = PICKUP_SCENE.instantiate()
		pickup.position = enemy.global_position + Vector2(0, -4)
		# Deferred: adding an Area2D during a physics callback is not allowed.
		enemy.get_parent().add_child.call_deferred(pickup)
