class_name AmbientMotes
extends GPUParticles3D
## Slow drifting specks of light over the beach.


func _ready() -> void:
	amount = 70
	lifetime = 10.0
	preprocess = 10.0
	position = Vector3(0.0, 2.0, 5.0)
	visibility_aabb = AABB(Vector3(-25.0, -3.0, -15.0), Vector3(50.0, 8.0, 30.0))

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(20.0, 1.5, 10.0)
	particle_material.direction = Vector3(0.0, 1.0, 0.0)
	particle_material.spread = 180.0
	particle_material.initial_velocity_min = 0.05
	particle_material.initial_velocity_max = 0.25
	particle_material.gravity = Vector3.ZERO
	process_material = particle_material

	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var quad_material := StandardMaterial3D.new()
	quad_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad_material.albedo_color = Color(1.0, 0.95, 0.7, 0.7)
	quad.material = quad_material
	draw_pass_1 = quad
