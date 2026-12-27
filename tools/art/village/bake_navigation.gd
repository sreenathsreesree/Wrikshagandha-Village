extends SceneTree

## Bakes the village's walkable mesh (the player's house, inside too) from its
## solid shapes and keeps it as a resource, so walking by tap is ready the moment
## the game opens (GameArea skips a region that already has its mesh). Run it
## again whenever a solid shape moves:
##   godot --headless --path <project> -s res://tools/art/village/bake_navigation.gd

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	for spec: Array in [["res://scenes/village/Village.tscn", "res://assets/village/meshes/village_navigation.res"]]:
		var area := (load(spec[0]) as PackedScene).instantiate()
		area.set_script(null)
		root.add_child(area)
		await process_frame
		var region := area.get_node("NavigationRegion3D") as NavigationRegion3D
		var mesh := region.navigation_mesh.duplicate() as NavigationMesh
		mesh.clear()
		# the whole walkable ground, the square included, and nothing up on the roofs
		mesh.filter_baking_aabb = AABB(Vector3(-18.5, -1.5, -57.5), Vector3(41.5, 2.6, 79.0))
		var source := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(mesh, source, area)
		NavigationServer3D.bake_from_source_geometry_data(mesh, source)
		print("VILLAGE navigation %s: %d polygons (%s)" % [spec[0].get_file(), mesh.get_polygon_count(), error_string(ResourceSaver.save(mesh, spec[1], ResourceSaver.FLAG_COMPRESS))])
		area.queue_free()
		await process_frame
	quit()
