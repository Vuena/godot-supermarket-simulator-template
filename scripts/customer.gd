class_name Customer
extends Node3D
## A shopper. It walks along straight lines between points (the store is one open
## room, so no navigation mesh is needed), takes items from shelves, queues at the
## checkout, waits to be scanned, pays and leaves.
##
## ENTER -> SHOP (walk to a shelf, take items) -> QUEUE -> AT_COUNTER -> LEAVE
## If the shelves it wants are empty it leaves without buying (signal gave_up).

signal served(amount: float)
signal gave_up

enum State { ENTER, SHOP, QUEUE, AT_COUNTER, LEAVE }

const CHARACTERS := [
	"res://assets/characters/blocky_01_hero.glb",
	"res://assets/characters/blocky_05_wizard.glb",
	"res://assets/characters/blocky_06_pirate.glb",
	"res://assets/characters/blocky_07_astronaut.glb",
	"res://assets/characters/blocky_08_robot.glb",
	"res://assets/characters/blocky_19_princess.glb",
]
const WALK_SPEED := 1.6
const TAKE_TIME := 0.55

## Set by whoever spawns the customer (main.gd).
var store: Store
## What it wants to buy: product id -> how many.
var shopping_list := {}
var basket: Array[String] = []
var state := State.ENTER
var character := ""
## Skip walking in from the street (used by the autopilot and the tests).
var start_inside := false

var _path: Array[Vector3] = []
var _animation_player: AnimationPlayer
var _model: Node3D
var _current_clip := ""
var _shelf: Shelf
var _timer := 0.0
var _paid := 0.0


func _ready() -> void:
	if character == "":
		character = CHARACTERS.pick_random()
	_model = (load(character) as PackedScene).instantiate()
	add_child(_model)
	_animation_player = AnimUtil.find_animation_player(_model)
	AnimUtil.set_looping(_animation_player, ["idle", "walk"])
	if not start_inside:
		_path = [store.door_outside(), store.door_inside()]
	_play("walk")


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
	if not _path.is_empty():
		_walk(delta)
		return
	match state:
		State.ENTER:
			_go_to_next_shelf()
		State.SHOP:
			_take_items()
		State.QUEUE:
			_queue_step()
		State.AT_COUNTER:
			_face(store.checkout.global_basis.z)  # face the cashier side (+Z of the counter)
			_play("idle")
		State.LEAVE:
			queue_free()


## Called by the checkout when the last item is scanned.
func on_paid() -> void:
	_paid = 0.0
	for id: String in basket:
		_paid += Products.price(id)
	served.emit(_paid)
	_play("wave", true)
	_timer = 1.0
	_leave()


# --- shopping ----------------------------------------------------------------
func _go_to_next_shelf() -> void:
	# Pick a shelf that has something on our list in stock.
	for id: String in shopping_list:
		if shopping_list[id] <= 0:
			continue
		var options: Array = store.shelves.filter(func(s: Shelf) -> bool: return s.product_id == id and s.stock > 0)
		if options.is_empty():
			shopping_list[id] = 0  # sold out: forget it
			continue
		_shelf = options.pick_random()
		state = State.SHOP
		_path = [_shelf.customer_spot()]
		return
	# Nothing left to look for.
	if basket.is_empty():
		gave_up.emit()
		_leave()
	else:
		state = State.QUEUE
		store.checkout.join_queue(self)
		_path = [store.checkout.queue_spot(store.checkout.place_in_queue(self))]


func _take_items() -> void:
	_face(-_shelf.global_basis.z)  # the shelf front faces its +Z
	if _timer > 0.0:
		return
	var id := _shelf.product_id
	if shopping_list.get(id, 0) > 0 and _shelf.take_item():
		basket.append(id)
		shopping_list[id] -= 1
		_play("idle")
		_timer = TAKE_TIME
		return
	if shopping_list.get(id, 0) > 0:
		shopping_list[id] = 0  # this shelf ran out; try another one or move on
	state = State.ENTER


func _queue_step() -> void:
	var place := store.checkout.place_in_queue(self)
	var spot := store.checkout.queue_spot(place)
	if _flat_distance(spot) > 0.1:
		_path = [spot]  # the queue moved up
		return
	if place == 0 and not store.checkout.is_busy():
		state = State.AT_COUNTER
		store.checkout.start(self, basket)
		return
	_face(store.checkout.global_position - global_position)
	_play("idle")


func _leave() -> void:
	store.checkout.leave_queue(self)
	state = State.LEAVE
	_path = [store.aisle_point(), store.door_inside(), store.door_outside(), store.street_exit()]


# --- moving --------------------------------------------------------------------
func _walk(delta: float) -> void:
	if _timer > 0.0:
		return  # finishing a wave or a pick
	var target: Vector3 = _path[0]
	var to_target := target - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.05:
		_path.pop_front()
		if _path.is_empty():
			_play("idle")
		return
	var step := minf(WALK_SPEED * delta, distance)
	global_position += to_target / distance * step
	_face(to_target)
	_play("walk")


func _face(direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length() < 0.01:
		return
	var yaw := atan2(direction.x, direction.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 0.2)


func _flat_distance(point: Vector3) -> float:
	var d := point - global_position
	d.y = 0.0
	return d.length()


func _play(clip: String, restart := false) -> void:
	if _animation_player == null or not _animation_player.has_animation(clip):
		return
	if clip == _current_clip and not restart:
		return
	_current_clip = clip
	_animation_player.play(clip, 0.15)
