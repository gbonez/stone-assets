class_name WaterEffects
extends RefCounted
## Short-lived ripples and splashes. Every effect cleans itself up.


static func ripple(parent: Node, at: Vector3, max_radius: float = 1.6) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.46
	torus.outer_radius = 0.5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.7)
	var instance := MeshInstance3D.new()
	instance.mesh = torus
	instance.material_override = material
	instance.position = Vector3(at.x, WorldShape.WATER_LEVEL + 0.08, at.z)
	instance.scale = Vector3(0.3, 1.0, 0.3)
	parent.add_child(instance)

	var spread := max_radius / 0.5
	var tween := instance.create_tween()
	tween.tween_property(instance, "scale", Vector3(spread, 1.0, spread), 1.2)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 1.2)
	tween.tween_callback(instance.queue_free)


static func splash(parent: Node, at: Vector3) -> void:
	var droplet := SphereMesh.new()
	droplet.radius = 0.04
	droplet.height = 0.08
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.9, 0.95, 1.0)
	droplet.material = material

	var particles := CPUParticles3D.new()
	particles.position = Vector3(at.x, WorldShape.WATER_LEVEL + 0.05, at.z)
	particles.amount = 24
	particles.lifetime = 0.9
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 35.0
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 4.0
	particles.gravity = Vector3(0.0, -9.8, 0.0)
	particles.mesh = droplet
	parent.add_child(particles)
	particles.emitting = true

	var cleanup := particles.create_tween()
	cleanup.tween_interval(2.0)
	cleanup.tween_callback(particles.queue_free)
