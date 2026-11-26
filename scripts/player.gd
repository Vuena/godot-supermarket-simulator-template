class_name Player
extends CharacterBody3D
## First-person shopkeeper.
##   WASD move, Shift run, mouse look (click the game to capture the mouse, Esc
##   frees it), E or left click uses what is under the crosshair; hold it on a
##   shelf to keep stocking. Q puts the box you carry down (it is thrown away).
## The crosshair ray only hits the Interact layer; see interact.gd.

signal box_changed
signal target_changed

@export var walk_speed := 3.2
@export var run_speed := 5.2
@export var mouse_sensitivity := 0.0025
@export var reach := 2.6
## Seconds between items when the use button is held on a shelf.
@export var stock_repeat := 0.09

var carried_product := ""
var carried_count := 0
var target: Node3D            # what the crosshair is on (or null)

## Scripted control, used by the autopilot that records the README GIF.
var ai_active := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var _box_holder: Node3D = $Head/Camera3D/BoxHolder

var _repeat_time := 0.0
var _ignore_click := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _unhandled_input(event: InputEvent) -> void:
	if ai_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_ignore_click = true  # this click only grabs the mouse
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)
	elif event.is_action_pressed("interact"):
		if not _ignore_click:
			use_target()
			_repeat_time = 0.35  # a short pause before holding starts repeating
	elif event.is_action_released("interact"):
		_ignore_click = false
	elif event.is_action_pressed("drop_box"):
		drop_box()


func _physics_process(delta: float) -> void:
	if not ai_active:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var direction := global_basis * Vector3(input.x, 0.0, input.y)
		var speed := run_speed if Input.is_action_pressed("run") else walk_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	_update_target()

	# Holding the use button on a shelf keeps stocking.
	if not ai_active and target is Shelf and Input.is_action_pressed("interact") and not _ignore_click:
		_repeat_time -= delta
		if _repeat_time <= 0.0:
			_repeat_time = stock_repeat
			use_target()


## Turns the body (yaw) and the head (pitch). `amount` is in radians.
func look(amount: Vector2) -> void:
	rotate_y(-amount.x)
	head.rotation.x = clampf(head.rotation.x - amount.y, deg_to_rad(-80.0), deg_to_rad(80.0))


## Points the view at a world position (used by tests and the autopilot).
func look_at_point(point: Vector3) -> void:
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() > 0.01:
		rotation.y = atan2(-flat.x, -flat.z)
	var from := camera.global_position
	var horizontal := Vector2(point.x - from.x, point.z - from.z).length()
	head.rotation.x = atan2(point.y - from.y, horizontal)


## Uses whatever is under the crosshair. Returns true if something happened.
func use_target() -> bool:
	if target == null or not target.can_use(self):
		return false
	return target.use(self)


func pick_up_box(product_id: String, count: int) -> void:
	carried_product = product_id
	carried_count = count
	for child in _box_holder.get_children():
		child.queue_free()
	var box: Node3D = (load(StockPile.CARTON) as PackedScene).instantiate()
	box.scale = Vector3.ONE * StockPile.CARTON_SCALE
	_box_holder.add_child(box)
	box_changed.emit()


## Called by a shelf after it took one item out of the box.
func take_from_box() -> void:
	carried_count -= 1
	if carried_count <= 0:
		drop_box()
	else:
		box_changed.emit()


func drop_box() -> void:
	if carried_product == "":
		return
	carried_product = ""
	carried_count = 0
	for child in _box_holder.get_children():
		child.queue_free()
	box_changed.emit()


func _update_target() -> void:
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, Interact.LAYER_INTERACT)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var new_target := Interact.target_of(hit.get("collider"))
	if new_target != target:
		target = new_target
		target_changed.emit()
