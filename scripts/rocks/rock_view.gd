class_name RockView
extends MeshInstance3D
## A rock in the 3D world (or inside a preview viewport), built from RockData.

const ROCK_SHADER := preload("res://shaders/rock.gdshader")


func show_rock(data: RockData) -> void:
	mesh = RockMeshBuilder.build(data)
	var material := ShaderMaterial.new()
	material.shader = ROCK_SHADER
	material.set_shader_parameter("base_color", data.base_color)
	material.set_shader_parameter("accent_color", data.accent_color)
	material.set_shader_parameter("speckle_amount", data.speckle_amount)
	material.set_shader_parameter("band_strength", data.band_strength)
	material.set_shader_parameter("vein_strength", data.vein_strength)
	material.set_shader_parameter("shininess", data.shininess)
	material.set_shader_parameter("seed_offset", float(data.noise_seed % 1000))
	material_override = material
	refresh_paint(data)


## Call after the rock's paint image is first created, or to re-sync the texture.
func refresh_paint(data: RockData) -> void:
	var material := material_override as ShaderMaterial
	if material == null or data.paint_texture == null:
		return
	material.set_shader_parameter("paint_texture", data.paint_texture)
	material.set_shader_parameter("use_paint", true)
