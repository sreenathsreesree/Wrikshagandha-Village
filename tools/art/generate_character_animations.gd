extends SceneTree

## Builds the player character's animation library (2026-12-03) from the
## KinemIQ Free Animation Pack (CC0; motion from Quaternius' Universal
## Animation Library). Run headless:
##   godot --headless --path <project> -s res://tools/art/generate_character_animations.gd
##
## The clip GLBs (tools/art/source/kinemiq/, never exported) carry a bare
## joint hierarchy with no skin, so Godot loads their tracks as node tracks
## (".../root/pelvis/spine_01"). Each track is rewritten onto the mannequin's
## Skeleton3D (the same 66-bone skeleton, identical names and rests): the
## bone is the last name in the path. The walk, jog and sprint travel forward
## in the source (root motion on the pelvis); here they are made in-place —
## the pelvis's straight-line drift along the ground is removed, its sway and
## bounce kept — because the existing controller moves the body. Their
## distance per cycle is printed as the clip's natural speed (m/s), the speed
## the character script plays it at to keep the feet from sliding. Godot drops
## a track that never changes during a clip; such a bone still holds the
## clip's own pose (not the mannequin's T-pose rest), so it gets one constant
## key from the clip's joint — every clip poses all of its bones.
##
## One AnimationLibrary, saved once (assets/organic/character/
## kinemiq_animations.res): the character's AnimationPlayer is its only user.

const SOURCE_DIR := "res://tools/art/source/kinemiq/"
const OUTPUT := "res://assets/organic/character/kinemiq_animations.res"
## The mannequin's skeleton, from the root of its imported scene.
const SKELETON_PATH := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"
## source clip -> [library name, loops, in-place]
const CLIPS := {
	"Idle_relaxed": ["idle", true, false],
	"Walk_forwards": ["walk", true, true],
	"Run_jog_forwards": ["jog", true, true],
	"Run_sprint": ["sprint", true, true],
	"Action_sit_down": ["sit_down", false, false],
	"Idle_sitting": ["sitting", true, false],
	"Action_stand_up_from_sitting": ["stand_up", false, false],
}
## The pelvis's ground plane in its parent (the Z-up root bone): x across,
## y along the travel; z is height and is never touched.
const PELVIS := "pelvis"

func _initialize() -> void:
	var library := AnimationLibrary.new()
	for source: String in CLIPS:
		var spec: Array = CLIPS[source]
		var clip := _load_clip(SOURCE_DIR + source + ".glb")
		if clip == null:
			push_error("CHARACTER_ANIM could not load %s" % source)
			quit(1)
			return
		var anim := _retarget(clip)
		anim.loop_mode = Animation.LOOP_LINEAR if spec[1] else Animation.LOOP_NONE
		var travel := 0.0
		if spec[2]:
			travel = _make_in_place(anim)
		library.add_animation(spec[0], anim)
		print("CHARACTER_ANIM %s <- %s: %.3f s, %d tracks, loop %s%s" % [spec[0], source, anim.length, anim.get_track_count(), spec[1],
			(", in place (was %.3f m per cycle = %.3f m/s)" % [travel, travel / anim.length]) if spec[2] else ""])
	var err := ResourceSaver.save(library, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	print("CHARACTER_ANIM saved %s (%s)" % [OUTPUT, error_string(err)])
	quit(0 if err == OK else 1)

func _load_clip(path: String) -> Animation:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	var scene := doc.generate_scene(state)
	var players := scene.find_children("*", "AnimationPlayer", true, false)
	var anim: Animation = null
	if not players.is_empty():
		var player: AnimationPlayer = players[0]
		anim = player.get_animation(player.get_animation_list()[0]).duplicate(true)
		_hold_static_joints(anim, scene)
	scene.free()
	return anim

## A joint whose rotation track was dropped (constant over the clip) gets one
## key with its pose in this clip.
func _hold_static_joints(anim: Animation, scene: Node) -> void:
	var rotated := {}
	var moved := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			rotated[String(anim.track_get_path(i)).get_file()] = true
		elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
			moved[String(anim.track_get_path(i)).get_file()] = true
	var armature := scene.find_child("Armature", true, false)
	if armature == null:
		return
	var pelvis := armature.find_child(PELVIS, true, false)
	if pelvis != null and not moved.has(PELVIS):     # the one translated joint (e.g. the sitting idle's still hips)
		var p_track := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(p_track, armature.get_path_to(pelvis))
		anim.position_track_insert_key(p_track, 0.0, (pelvis as Node3D).position)
	for joint in armature.find_children("*", "Node3D", true, false):
		if rotated.has(String(joint.name)):
			continue
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, armature.get_path_to(joint))
		anim.rotation_track_insert_key(track, 0.0, (joint as Node3D).quaternion)

## Node tracks (".../pelvis/spine_01") onto the skeleton's bones.
func _retarget(source: Animation) -> Animation:
	var anim := source
	for i in anim.get_track_count():
		var path := String(anim.track_get_path(i))
		var bone := path.get_slice("/", path.get_slice_count("/") - 1).get_slice(":", 0)
		anim.track_set_path(i, NodePath("%s:%s" % [SKELETON_PATH, bone]))
	return anim

## Removes the pelvis's straight-line drift across the ground (start to end of
## the cycle), so the clip loops in place; returns the distance removed.
func _make_in_place(anim: Animation) -> float:
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_POSITION_3D or not String(anim.track_get_path(i)).ends_with(":" + PELVIS):
			continue
		var n := anim.track_get_key_count(i)
		var first: Vector3 = anim.track_get_key_value(i, 0)
		var last: Vector3 = anim.track_get_key_value(i, n - 1)
		var drift := Vector3(last.x - first.x, last.y - first.y, 0.0)
		var t_end := anim.track_get_key_time(i, n - 1)
		for k in n:
			var t := anim.track_get_key_time(i, k)
			anim.track_set_key_value(i, k, (anim.track_get_key_value(i, k) as Vector3) - drift * (t / t_end))
		return drift.length()
	return 0.0
