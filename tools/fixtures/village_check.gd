extends SceneTree
## Plays the village slice the way a player would (stick, taps, buttons) and checks each step.
## Run by tools/fixtures/run_village_check.sh, one part per launch:
##   a  arriving, walking, the neighbour, the steps up to the arugu
##   b  the four places to sit outdoors
##   c  the well, the tulasi, on foot into the house, its cot, and out again
##   d  to the Meadow and back, with the Meadow's own screen and camera
##   e  the words that offer things, and changing the newcomer
##   f  walk and run, and the goshala: taking grass, feeding, stroking
##   g  up the lane to the square: the sage under the banyan, his bench
##   h  the four houses are solid, the white one's stair leads to its terrace
var part := "a"; var main: Node; var fails := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = a.trim_prefix("part=")
	_run()
func ok(name: String, good: bool, note: Variant = "") -> void:
	print(("PASS " if good else "FAIL ") + name + ("  " + str(note) if str(note) != "" else ""))
	if not good: fails += 1
func secs(t: float) -> void:
	var until := Engine.get_physics_frames() + int(t * Engine.physics_ticks_per_second)
	while Engine.get_physics_frames() < until: await physics_frame
func P() -> Node3D: return main.player
func at(x: float, z: float) -> float: return Vector2(P().global_position.x - x, P().global_position.z - z).length()
func im() -> Node: return root.get_node("InputManager")
func walk_to(x: float, z: float, limit := 22.0) -> bool:
	im().move_target_requested.emit(Vector3(x, P().global_position.y, z))
	var t := 0.0
	while t < limit:
		await secs(0.2); t += 0.2
		if at(x, z) < 0.6: return true
		if not P()._navigating and t > 0.6: break
	return at(x, z) < 0.9
## Walks with the stick, straight at a point of the village, as a thumb would.
func steer_to(x: float, z: float, limit := 14.0) -> bool:
	var t := 0.0
	while t < limit and at(x, z) > 0.25:
		var way := Vector2(x - P().global_position.x, z - P().global_position.z).normalized()
		im()._keyboard_vector = way.rotated(im()._view_yaw); im()._update_move_vector(); await physics_frame; t += 1.0 / Engine.physics_ticks_per_second
	im()._keyboard_vector = Vector2.ZERO; im()._update_move_vector(); await secs(0.3)
	return at(x, z) < 0.5
func use(path: String) -> Node:
	var thing: Node = main.area.get_node(path); im().interact_target_requested.emit(thing); return thing
func state() -> int: return P().get_animation_state()
func _run() -> void:
	await process_frame
	var began := Time.get_ticks_msec()
	main = load("res://scenes/village/MainVillage.tscn").instantiate(); root.add_child(main); current_scene = main
	await secs(1.0)
	var map: RID = main.area.get_world_3d().navigation_map
	var t := 0.0
	while t < 20.0 and NavigationServer3D.map_get_closest_point(map, P().global_position).distance_to(P().global_position) > 0.6: await secs(0.25); t += 0.25
	ok("walkable mesh ready", t < 19.0, "%.2f s after start" % t)
	if part == "a":
		ok("starts in the village", root.get_node("AreaRouter").get_current_area_id() == "village")
		await secs(2.2)
		ok("score hidden", not main.hud.get_node("TopArea/TopColumn/TopBar/PointsPill").is_visible_in_tree()); ok("journal still there", main.hud.journal_button.is_visible_in_tree())
		im()._keyboard_vector = Vector2(0, -1); await secs(3.0); im()._keyboard_vector = Vector2.ZERO; await secs(0.5)
		ok("stick walks up the lane", P().global_position.z < 11.5, P().global_position)
		ok("walk to the yard", await walk_to(-0.6, 5.0), P().global_position); await secs(0.6)
		var talk: Node = main.area.get_node("Neighbour/NpcTalk"); im().interact_target_requested.emit(talk); await secs(5.0)
		var panel = main.hud.speech_panel; ok("neighbour talks", panel.visible, panel.line_label.text if panel.visible else "")
		for i in 3: panel.advance(); await secs(0.2)
		ok("talk ends", not panel.visible); await secs(0.6); im().interact_target_requested.emit(talk); await secs(5.0)
		ok("and next time she says something new", panel.visible and not panel.line_label.text.begins_with("Oh, you have come"), panel.line_label.text if panel.visible else ""); panel.close(); await secs(0.3)
		ok("up the steps onto the arugu", await walk_to(0.0, -0.75) and P().global_position.y > 0.45, P().global_position); await secs(0.7)
	if part == "b":
		P().place_at(Transform3D(Basis(), Vector3(-1.5, 0.3, 8.0))); await secs(0.5)
		for s: Array in [["PondSeat", 0.42], ["CotSeat", 0.45], ["AruguSeat", 0.535], ["NeemSeat", 0.42]]:
			use(s[0]); var w := 0.0
			while w < 24.0 and state() != 3: await secs(0.25); w += 0.25
			var q: Transform3D = main.area.get_node(s[0]).get_seat_transform(); ok("sits: " + s[0], state() == 3, "%.1f s, stood %.2f m from the seat point, player %s seat %s" % [w, at(q.origin.x, q.origin.z), P().global_position, q.origin]); await secs(2.6)
			if s[0] == "PondSeat":
				var eye: Vector3 = root.get_camera_3d().global_position; ok("the camera stays out of the goshala", not (eye.x > 3.2 and eye.z > 11.6), eye)
				var sound: Node = main.area.get_node("Sound"); var aam: Node = root.get_node("AmbientAudioManager")
				ok("resting hears the village", aam._rest_player.stream == sound.day and aam._rest_player.playing)
				main.hud.mute_button.pressed.emit(); await secs(4.0); ok("mute quiets the village", sound._day_player.volume_db < -45.0 and sound.placed.volume_db < -45.0, sound._day_player.volume_db)
				main.hud.mute_button.pressed.emit(); await secs(4.0); ok("and lets it back", sound._day_player.volume_db > -20.0, sound._day_player.volume_db)
			P().stand(); await secs(2.0); ok("stands: " + s[0], state() != 3)
	if part == "c":
		P().place_at(Transform3D(Basis(), Vector3(-2.0, 0.3, -9.0))); await secs(0.5)
		var well := use("WellUse"); await secs(3.4); ok("well pot goes down", well.get_node("Pot").position.y < 0.6, well.get_node("Pot").position.y); await secs(5.5); ok("well pot comes back", well.get_node("Pot").position.y > 1.05 and not well._busy)
		P().place_at(Transform3D(Basis(), Vector3(1.0, 0.3, 4.8))); await secs(0.4); use("TulasiUse"); await secs(1.3)
		var room: Node = main.area.get_node("Room"); var cam: FollowCamera = main.follow_camera; var before: float = cam.get_zoom_distance()
		P().place_at(Transform3D(Basis(), Vector3(0.0, 0.2, 2.6))); await secs(0.8); ok("the door is shut from the yard", room._open < 0.01)
		im()._keyboard_vector = Vector2(0, -1); im()._update_move_vector(); await secs(5.0); im()._keyboard_vector = Vector2.ZERO; im()._update_move_vector(); await secs(1.2)
		ok("walks straight into the house", P().global_position.z < -3.0 and P().global_position.y > 0.45 and room.depth > 0.99, P().global_position)
		ok("nothing loaded, nothing tapped", root.get_node("AreaRouter").get_current_area_id() == "village"); ok("the door stood open", room._open > 0.95)
		var eye: Vector3 = root.get_camera_3d().global_position; ok("the camera came in close", eye.distance_to(P().global_position) < 3.8 and eye.z < -0.6, eye)
		ok("walks to the kitchen corner by tapping", await walk_to(1.6, -5.0), P().global_position); await secs(1.5)
		eye = root.get_camera_3d().global_position; ok("and the camera keeps inside the walls", absf(eye.x) < 3.4 and eye.z > -5.9 and eye.z < -1.8, eye)
		use("Room/CotSeat"); var w := 0.0
		while w < 12.0 and state() != 3: await secs(0.25); w += 0.25
		ok("sits on the home cot", state() == 3, w); await secs(2.0); eye = root.get_camera_3d().global_position; ok("seen from inside the room", absf(eye.x) < 3.4 and eye.z > -5.9 and eye.z < -1.8, eye); P().stand(); await secs(2.4)
		ok("walks out to the yard by tapping", await walk_to(0.0, 2.6), P().global_position); await secs(2.5)
		ok("the door closes behind them", room._open < 0.01); ok("and the camera is as it was", absf(cam.get_zoom_distance() - before) < 0.01 and absf(cam._spring_arm.spring_length - before) < 0.1 and room.depth == 0.0, "%.2f %.2f" % [cam.get_zoom_distance(), cam._spring_arm.spring_length])
	if part == "d":
		P().place_at(Transform3D(Basis(), Vector3(-1.7, 0.3, 17.6))); await secs(0.5); use("LaneToMeadow"); await secs(4.0)
		ok("walks to the Meadow", root.get_node("AreaRouter").get_current_area_id() == "meadow"); await secs(1.0)
		ok("the Meadow's own screen is back", main.hud.get_node("TopArea/TopColumn/TopBar/PointsPill").is_visible_in_tree()); ok("camera back to the Meadow's", absf(main.follow_camera.get_zoom_distance() - 11.0) < 0.01)
		await secs(1.0); var gate: Node = main.area.get_node("MeadowGate/Way"); im().interact_target_requested.emit(gate); var w := 0.0
		while w < 9.0 and root.get_node("AreaRouter").get_current_area_id() != "village": await secs(0.25); w += 0.25
		await secs(1.5); ok("and back to the village", root.get_node("AreaRouter").get_current_area_id() == "village", P().global_position)
		for h: Array in [[12.0, "noon"], [17.75, "evening"], [21.0, "night"]]:
			var tp = load("res://scripts/world_simulation/time_preview.gd"); tp.minutes = int(h[0] * 60.0); P().place_at(Transform3D(Basis(), Vector3(-0.8, 0.3, 6.4))); await secs(1.0)
	if part == "e":
		var pr: Control = main.village_hud.prompts
		for q: Array in [["tulasi", 1.6, 0.2, 4.4], ["seat", 3.6, 0.2, 8.3], ["well", -3.0, 0.2, -10.2], ["cot", -4.2, 0.2, 4.3], ["lane", -1.4, 0.2, 18.9]]:
			P().place_at(Transform3D(Basis(), Vector3(q[1], q[2], q[3]))); await secs(1.2)
			ok("words at the " + q[0], pr._pill.visible and pr._pill.modulate.a > 0.9 and Rect2(Vector2.ZERO, pr.size).encloses(Rect2(pr._pill.position, pr._pill.size)), "%s at %s of %s, group %d" % [pr._pill.text, pr._pill.position, pr.size, get_nodes_in_group(&"village_prompt").size()])
		main.hud.options_screen.open(); await secs(0.3); main.hud.options_screen.visible = false
		var c: Node = P().get_node("Visual/Character"); load("res://scripts/village/village_settings.gd").set_newcomer("woman"); await secs(0.4); load("res://scripts/village/village_settings.gd").set_newcomer("man"); await secs(0.5); ok("changes to the man", c.get_node("Model").has_node("KinemIQ_Mannequin") and c._body_scale > 0.95); im()._keyboard_vector = Vector2(0, -1); await secs(1.2); im()._keyboard_vector = Vector2.ZERO; load("res://scripts/village/village_settings.gd").set_newcomer("woman"); await secs(0.4); ok("and back", c._body_scale < 0.95)
	if part == "f":
		await secs(1.5)
		ok("walks by default", not P().running); im()._keyboard_vector = Vector2(0, -1); await secs(1.2); var v0 := Vector2(P().velocity.x, P().velocity.z).length()
		main.village_hud._gait.pressed.emit(); await secs(1.2); var v1 := Vector2(P().velocity.x, P().velocity.z).length(); im()._keyboard_vector = Vector2.ZERO
		ok("the button changes walk to run", v0 > 1.2 and v0 < 1.6 and v1 > 3.35 and v1 < 3.8, "%.2f then %.2f m/s" % [v0, v1]); main.village_hud._gait.pressed.emit(); await secs(0.6); ok("and back", not P().running)
		P().place_at(Transform3D(Basis(), Vector3(-1.6, 0.2, 14.4))); await secs(0.8)
		use("Goshala/Heap"); var w := 0.0
		while w < 9.0 and not P().holding_grass: await secs(0.25); w += 0.25
		ok("takes grass", P().holding_grass, "%.1f s" % w); await secs(0.8)
		use("Goshala/LakshmiCare"); var cow = main.area.get_node("Goshala/Lakshmi"); w = 0.0
		while w < 9.0 and not cow.is_eating():
			await secs(0.25); w += 0.25
			if P().get_node("Visual/Character")._giving: await secs(0.45)
		ok("gives it to the cow", cow.is_eating() and not P().holding_grass, "%.1f s, player %s" % [w, P().global_position]); await secs(3.2)
		var m: Vector3 = cow._skeleton.global_transform * cow._skeleton.get_bone_global_pose(cow._bones["jaw"]) * Vector3(0, -0.2, 0.33); ok("her muzzle reaches the manger", m.y < 0.62 and absf(m.x - 3.98) < 0.35, m)
		main.follow_camera.set_zoom_distance(4.2); main.follow_camera._set_yaw(-0.9); main.follow_camera._set_pitch(deg_to_rad(-9.0)); await secs(0.8)
		await secs(12.0); ok("she finishes", not cow.is_eating()); use("Goshala/NandiniCare"); await secs(3.4); ok("a stroke pleases her", main.area.get_node("Goshala/Nandini")._pleased > 0.3)
	if part == "g":
		P().place_at(Transform3D(Basis(), Vector3(-1.0, 0.3, -17.0))); await secs(0.5); var sage: Node = main.area.get_node("Sage"); var panel = main.hud.speech_panel
		ok("he sits quietly", sage._animation.current_animation == "idle"); ok("walks up the lane to the square by tapping", await walk_to(1.4, -34.0, 24.0), P().global_position)
		ok("he lifts a hand to them", sage._animation.current_animation == "greet", sage._animation.current_animation); await secs(0.8)
		im().interact_target_requested.emit(sage.get_node("NpcTalk")); await secs(4.5); ok("he talks", panel.visible and panel.line_label.text != "", panel.line_label.text if panel.visible else P().global_position)
		await secs(1.2); var lens := root.get_camera_3d(); var a := lens.global_position.direction_to(P().global_position); var b := lens.global_position.direction_to(sage.global_position); ok("seen beside them, not behind", rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))) != 0.0 and absf(rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))) > 6.0, rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))))
		ok("with his hands", sage._animation.current_animation == "talk"); ok("near him, on the ground or his platform", at(1.5, -38.08) < 3.9, P().global_position)
		var first: String = panel.line_label.text
		for i in 3: panel.advance(); await secs(0.2)
		ok("the talk ends", not panel.visible); await secs(1.5); ok("and he is still again", sage._animation.current_animation == "idle"); im().interact_target_requested.emit(sage.get_node("NpcTalk")); await secs(2.5)
		ok("next time he says something else", panel.visible and panel.line_label.text != first, panel.line_label.text); panel.close(); await secs(0.4)
		ok("up the steps to him", await steer_to(1.5, -37.0) and P().global_position.y > 0.45, P().global_position); await steer_to(1.5, -40.2, 3.0); ok("and never through him", at(1.5, -38.08) > 0.75, P().global_position)
		P().place_at(Transform3D(Basis(), Vector3(4.4, 0.3, -37.2))); await secs(1.2); ok("he looks at whoever comes", sage._yaw > 0.5, sage._yaw)
		P().place_at(Transform3D(Basis(), Vector3(0.2, 0.3, -33.2))); await secs(0.5); use("SageSeatLeft"); var w := 0.0
		while w < 14.0 and state() != 3: await secs(0.25); w += 0.25
		ok("sits on the bench before him", state() == 3, w); await secs(2.6); var eye := root.get_camera_3d(); ok("and sees him", eye.is_position_in_frustum(sage.global_position + Vector3.UP * 0.8), eye.global_position); P().stand(); await secs(2.0)
	if part == "h":
		for q: Array in [["sheet", -9.6, -47.6], ["midde", 12.6, -48.4], ["potter", 15.4, -34.4], ["weaver", -11.6, -33.0], ["banyan", 1.5, -40.5]]:
			var c := Vector3(q[1], 0.0, q[2]); var from := c + (Vector3(1.5, 0, -40.5) - c).normalized() * 7.0 if q[0] != "banyan" else Vector3(7.0, 0, -42.5)
			P().place_at(Transform3D(Basis(), from + Vector3.UP * 0.2)); await secs(0.3); await steer_to(c.x, c.z, 6.0); ok("%s is solid" % q[0], at(c.x, c.z) > 1.2, "%.2f m from its middle, at %s" % [at(c.x, c.z), P().global_position])
		var home := Transform3D(Basis(Vector3.UP, deg_to_rad(-46.0)), Vector3(12.6, 0, -48.4)); var foot := home * Vector3(-4.26, 0.2, 3.3); var top := home * Vector3(-4.26, 0, -3.0); var over := home * Vector3(-2.2, 0, -2.9); var edge := home * Vector3(-1.2, 0, 0.6)
		for straight: float in [-4.26, -4.10, -4.34]:                # dead straight up each side of the stair and back
			var a := home * Vector3(straight, 0.2, 3.3); var b := home * Vector3(straight, 0, -2.95); P().place_at(Transform3D(Basis(), a)); await secs(0.4)
			var climbs := await steer_to(b.x, b.z, 6.5) and P().global_position.y > 3.4; ok("straight up the stair at %.2f" % straight, climbs and await steer_to(a.x, a.z, 6.5) and P().global_position.y < 0.6, P().global_position)
		P().place_at(Transform3D(Basis(), foot)); await secs(0.5); ok("up the white house's stair", await steer_to(top.x, top.z, 12.0) and P().global_position.y > 3.2, P().global_position); ok("onto the terrace", await steer_to(over.x, over.z, 6.0) and P().global_position.y > 3.2, P().global_position); ok("which stays under the feet", main.area._climbing and float(load("res://assets/village/materials/village_midde.tres").get_shader_parameter("cut_height")) > 3.0)
		ok("across to look at the banyan", await steer_to(edge.x, edge.z, 8.0) and P().global_position.y > 3.2, P().global_position); var out := home * Vector3(-1.2, 0, 4.0); await steer_to(out.x, out.z, 3.0); ok("the parapet holds", P().global_position.y > 3.2, P().global_position)
		await steer_to(over.x, over.z, 8.0); await steer_to(top.x, top.z, 6.0); ok("and down again", await steer_to(foot.x, foot.z, 12.0) and P().global_position.y < 0.6, P().global_position); await secs(0.8); ok("the house is whole", main.area._cut.get("midde", 0.0) < 0.05 and not main.area._climbing)
		P().place_at(Transform3D(Basis(), Vector3(3.1, 0.3, -53.5))); await secs(0.3); await steer_to(3.1, -60.0, 5.0); ok("the road beyond is for another day", P().global_position.z > -56.6, P().global_position)
	print("PART %s: %s (%d ms)" % [part, "ALL PASS" if fails == 0 else "%d FAILED" % fails, Time.get_ticks_msec() - began]); quit(1 if fails else 0)
