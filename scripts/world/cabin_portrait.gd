@tool
extends Node3D

const PORTRAIT_DIRECTORY := "res://assets/portraits"
const SUPPORTED_EXTENSIONS := ["png", "jpg", "jpeg", "webp"]
const MAX_SIZE := Vector2(1.35, 1.35)


func _ready() -> void:
	var files := ResourceLoader.list_directory(PORTRAIT_DIRECTORY)
	if files.is_empty() and DirAccess.dir_exists_absolute(PORTRAIT_DIRECTORY):
		files = DirAccess.get_files_at(PORTRAIT_DIRECTORY)
	files.sort()
	var image_path := ""
	for file in files:
		if file.get_extension().to_lower() in SUPPORTED_EXTENSIONS:
			image_path = PORTRAIT_DIRECTORY.path_join(file)
			break
	if image_path.is_empty():
		push_warning("No portrait image found in %s." % PORTRAIT_DIRECTORY)
		visible = false
		return
	var texture: Texture2D
	if ResourceLoader.exists(image_path, "Texture2D"):
		texture = load(image_path) as Texture2D
	else:
		var image := Image.new()
		var error := image.load(image_path)
		if error != OK:
			push_error("Could not load portrait %s: %s" % [image_path, error_string(error)])
			visible = false
			return
		texture = ImageTexture.create_from_image(image)
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
		push_error("Invalid portrait image: %s" % image_path)
		visible = false
		return
	var aspect := float(texture.get_width()) / float(texture.get_height())
	var size := Vector2(minf(MAX_SIZE.x, MAX_SIZE.y * aspect), minf(MAX_SIZE.y, MAX_SIZE.x / aspect))
	var frame := $Frame as MeshInstance3D
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(size.x + 0.16, size.y + 0.16, 0.1)
	frame.mesh = frame_mesh
	var photo := $Photo as MeshInstance3D
	var photo_mesh := QuadMesh.new()
	photo_mesh.size = size
	photo.mesh = photo_mesh
	var photo_material := StandardMaterial3D.new()
	photo_material.albedo_texture = texture
	photo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	photo.material_override = photo_material
