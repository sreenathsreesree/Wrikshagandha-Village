extends SceneTree

## Gives the village's larger shapes lighter versions of themselves, kept inside the
## same file: Godot draws the lightest one that looks no different at that size (a
## pixel), in the picture and in the shadows. Edges of a shape stay where they are,
## so pieces of ground still meet. Run after anything has been made anew:
##   godot --headless --path . -s res://tools/art/village/lighten.gd

const WHERE := ["res://assets/village/people", "res://assets/village/animals", "res://assets/village/banyan", "res://assets/village/meshes", "res://assets/village/library", "res://assets/village/planting", "res://assets/village/blockout"]
const FROM := 600
## Turned farther than this, two faces are not made one (degrees).
const CORNER := 35.0
## Leaves are cards, each on its own: taking some away thins a crown, so these stay.
const LEAVES := ["leaves", "neem", "shrub", "grass", "paddy", "reed", "marigold", "ground"]

func _init() -> void:
	var before := 0
	var after := 0
	for d: String in WHERE:
		for f in DirAccess.get_files_at(d):
			if f.get_extension() != "res":
				continue
			var path := d.path_join(f)
			var mesh := load(path) as ArrayMesh
			if mesh == null or mesh.get_blend_shape_count() > 0:
				continue
			var whole := mesh.get_faces().size() / 3
			if whole < FROM:
				continue
			if has_lighter(mesh) or LEAVES.any(func(w: String) -> bool: return w in f):
				continue
			var work := ImporterMesh.from_mesh(mesh)
			work.generate_lods(CORNER, -1.0, [])
			var last := whole
			var steps := PackedStringArray()
			var levels := 0
			for s in work.get_surface_count():
				levels = maxi(levels, work.get_surface_lod_count(s))
			for l in levels:
				var n := 0
				for s in work.get_surface_count():
					var c := work.get_surface_lod_count(s)
					n += (work.get_surface_lod_indices(s, mini(l, c - 1)).size() if c > 0 else (work.get_surface_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()) / 3
				steps.append(str(n))
				last = n
			before += whole
			after += last
			print("LIGHT %7d > %s  %s" % [whole, " ".join(steps), path.trim_prefix("res://assets/village/")])
			if last > whole * 0.8 or "look" in OS.get_cmdline_user_args():
				continue
			var out := work.get_mesh()
			for s in out.get_surface_count():
				out.surface_set_name(s, mesh.surface_get_name(s))
			out.custom_aabb = mesh.custom_aabb
			var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				push_error("LIGHT could not save " + path)
	print("LIGHT all: %d, at the farthest %d" % [before, after])
	quit()

static func has_lighter(mesh: Mesh) -> bool:
	for s in mesh.get_surface_count():
		if not (RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []) as Array).is_empty():
			return true
	return false
