class_name Checkout
extends Node3D
## The counter with the till, the customer queue and the scanning.
##
##   * Customers call join_queue() and walk to queue_spot(their place).
##   * The first one calls start() when it reaches the counter: its items are put
##     on the counter.
##   * The player looks at the counter or the till and presses E / click: one item
##     is scanned per press. When the last one is scanned the customer pays.
## The counter is built in code; the till is the CC0 sk_pos_till model.

signal scanning_changed
signal paid(amount: float)

const TILL := "res://assets/store/sk_pos_till.glb"
const COUNTER_SIZE := Vector3(2.2, 0.95, 0.8)
## Queue spots relative to the counter centre: the first one is at the counter,
## the rest line up towards the middle of the store.
const QUEUE := [Vector3(0.3, 0.0, -1.15), Vector3(1.3, 0.0, -1.3),
		Vector3(2.3, 0.0, -1.3), Vector3(3.3, 0.0, -1.3)]

var current: Customer
var items_on_counter: Array[String] = []
var scanned := 0
var total := 0.0

var _queue: Array[Customer] = []
var _item_nodes: Array[Node3D] = []
var _beep: AudioStreamPlayer
var _ding: AudioStreamPlayer


func _ready() -> void:
	_build_counter()
	var till: Node3D = (load(TILL) as PackedScene).instantiate()
	till.position = Vector3(-0.72, COUNTER_SIZE.y, 0.02)
	till.rotation.y = 0.0  # the drawer faces +Z, the cashier side
	add_child(till)
	Interact.add_body(self, COUNTER_SIZE + Vector3(0.0, 0.7, 0.0), Vector3(0.0, (COUNTER_SIZE.y + 0.7) * 0.5, 0.0))
	_beep = _tone_player(1760.0, 0.07, 0.35)
	_ding = _tone_player(1318.5, 0.25, 0.3)


# --- the queue -----------------------------------------------------------------
func join_queue(customer: Customer) -> void:
	if customer not in _queue:
		_queue.append(customer)


func place_in_queue(customer: Customer) -> int:
	return _queue.find(customer)


func queue_spot(index: int) -> Vector3:
	return to_global(QUEUE[mini(index, QUEUE.size() - 1)])


func is_busy() -> bool:
	return current != null


## The first customer puts its items on the counter.
func start(customer: Customer, basket: Array[String]) -> void:
	current = customer
	items_on_counter = basket.duplicate()
	scanned = 0
	total = 0.0
	for i in basket.size():
		var item := Products.instance(basket[i])
		item.position = Vector3(0.05 + i * 0.24, COUNTER_SIZE.y, -0.18)
		item.rotation.y = deg_to_rad(randf_range(-20.0, 20.0))
		add_child(item)
		_item_nodes.append(item)
	scanning_changed.emit()


func waiting_items() -> int:
	return items_on_counter.size() - scanned if current != null else 0


## Scans the next item. Returns true if something was scanned.
func scan_next() -> bool:
	if current == null or scanned >= items_on_counter.size():
		return false
	var id := items_on_counter[scanned]
	total += Products.price(id)
	var item := _item_nodes[scanned]
	scanned += 1
	_beep.play()
	# The item slides over the till into the bag (and vanishes).
	var tween := item.create_tween()
	tween.tween_property(item, "position", Vector3(-0.55, COUNTER_SIZE.y + 0.25, 0.1), 0.18)
	tween.tween_property(item, "scale", Vector3.ONE * 0.01, 0.1)
	tween.tween_callback(item.queue_free)
	scanning_changed.emit()
	if scanned >= items_on_counter.size():
		_finish()
	return true


func _finish() -> void:
	var amount := total
	var customer := current
	_ding.play()
	current = null
	items_on_counter.clear()
	_item_nodes.clear()
	_queue.erase(customer)
	customer.on_paid()
	paid.emit(amount)
	scanning_changed.emit()


## Called by a customer that gives up or leaves.
func leave_queue(customer: Customer) -> void:
	_queue.erase(customer)


# --- interaction (see Interact) ----------------------------------------------
func prompt(_player: Player) -> String:
	if current == null or scanned >= items_on_counter.size():
		return ""
	var id := items_on_counter[scanned]
	return "Scan %s  %s" % [Products.display_name(id), Products.money(Products.price(id))]


func can_use(_player: Player) -> bool:
	return waiting_items() > 0


func use(_player: Player) -> bool:
	return scan_next()


# --- building ------------------------------------------------------------------
func _build_counter() -> void:
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color("2f6f73")
	body_material.roughness = 0.55
	var top_material := StandardMaterial3D.new()
	top_material.albedo_color = Color("e9e3d6")
	top_material.roughness = 0.35
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color("f4b942")
	trim_material.roughness = 0.5

	var h := COUNTER_SIZE.y
	_box(Vector3(COUNTER_SIZE.x, h - 0.04, COUNTER_SIZE.z - 0.04), Vector3(0.0, (h - 0.04) * 0.5, 0.0), body_material)
	_box(Vector3(COUNTER_SIZE.x + 0.04, 0.04, COUNTER_SIZE.z), Vector3(0.0, h - 0.02, 0.0), top_material)
	# A yellow band on the customer side and a dark kick plate.
	_box(Vector3(COUNTER_SIZE.x + 0.002, 0.08, 0.01), Vector3(0.0, h - 0.16, -COUNTER_SIZE.z * 0.5 + 0.015), trim_material)
	var kick := StandardMaterial3D.new()
	kick.albedo_color = Color("1f3c3f")
	_box(Vector3(COUNTER_SIZE.x + 0.002, 0.1, COUNTER_SIZE.z - 0.02), Vector3(0.0, 0.05, 0.0), kick)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = COUNTER_SIZE
	shape.shape = box
	shape.position.y = h * 0.5
	body.add_child(shape)
	add_child(body)


func _box(size: Vector3, position: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)


## A short sine "beep" made in code (no audio files needed).
func _tone_player(frequency: float, length: float, volume: float) -> AudioStreamPlayer:
	var rate := 22050
	var count := int(rate * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var envelope := minf(1.0, i / 200.0) * (1.0 - float(i) / count)
		var sample := int(sin(TAU * frequency * t) * envelope * volume * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	return player
