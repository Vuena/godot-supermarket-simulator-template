class_name Interact
extends RefCounted
## How things become "usable": a node adds an invisible box on the INTERACT layer
## with Interact.add_body(). The player's crosshair ray only hits that layer and
## asks the node three things:
##   prompt(player) -> String   what to show under the crosshair ("" = nothing)
##   can_use(player) -> bool     whether E / click does something right now
##   use(player) -> bool         do it; returns true if something happened
## Shelf, StockPile and Checkout implement these. Add your own the same way.

const LAYER_WORLD := 1      # walls, shelves, counter: the player collides with these
const LAYER_INTERACT := 2   # invisible boxes the crosshair ray looks for
const LAYER_PLAYER := 4


static func add_body(target: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACT
	body.collision_mask = 0
	body.set_meta("target", target)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)
	target.add_child(body)
	return body


## The node behind a ray hit, or null.
static func target_of(collider: Object) -> Node3D:
	if collider != null and collider.has_meta("target"):
		return collider.get_meta("target")
	return null
