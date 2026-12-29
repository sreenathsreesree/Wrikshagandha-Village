extends RefCounted
class_name VillageKite

## One paper kite (VillageKites): whose hand holds it, where it stands in the wind, its tail.

var node: Node3D
var hand := Callable()                               # where the string is held, in the world; none: it is free
var aside := 0.0
var up := 0.8
var long := 2.0
var goal := 22.0
var at := Vector3.ZERO
var goes := Vector3.ZERO
var tail := PackedVector3Array()
var seed_ := 0.0
var flies := false
var free_for := 0.0
var colour := Color.WHITE
