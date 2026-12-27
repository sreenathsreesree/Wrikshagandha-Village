extends SceneTree

## Puts the house of the founder's own sheet into the village: reads
## house_concept.glb (made by tex.py, make.py and export.py beside this file)
## and writes its middle and light models, the lantern's glow, and the material.
## The painted textures are copied to assets/village/textures/sheet_house_*.png
## and imported first.
##   godot --headless --path <project> -s res://tools/art/village/sheet_house/generate_sheet_house.gd -- in=<house_concept.glb>

const ROOT := "res://assets/village/"

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	var state := GLTFState.new()
	var document := GLTFDocument.new()
	if document.append_from_file(from, state) != OK:
		push_error("SHEET could not read " + from)
		quit(1)
		return
	var scene := document.generate_scene(state)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/village/village_sheet_house.gdshader")
	material.set_shader_parameter("paint", load(ROOT + "textures/sheet_house_paint.png"))
	material.set_shader_parameter("form", load(ROOT + "textures/sheet_house_form.png"))
	_keep(material, "materials/village_sheet.tres")
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.74, 0.36)
	_keep(glow, "materials/village_glow.tres")
	for spec: Array in [["House_LOD1", "sheet_near", material], ["House_LOD2", "sheet_far", material], ["LanternGlow", "sheet_lantern", glow]]:
		var node := scene.find_child(spec[0], true, false)
		var plain := node as MeshInstance3D
		var source: Mesh
		if plain != null:
			source = plain.mesh
		else:
			source = (node as ImporterMeshInstance3D).mesh.get_mesh()
		var mesh := ArrayMesh.new()
		var arrays := source.surface_get_arrays(0)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(0, spec[1])
		mesh.surface_set_material(0, spec[2])
		_keep(mesh, "meshes/%s.res" % spec[1])
		print("SHEET %s: %d triangles, colours %s" % [spec[1], (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, arrays[Mesh.ARRAY_COLOR] != null])
	scene.free()
	quit()

func _keep(resource: Resource, path: String) -> void:
	var err := ResourceSaver.save(resource, ROOT + path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("SHEET could not save %s: %s" % [path, error_string(err)])
	resource.take_over_path(ROOT + path)
