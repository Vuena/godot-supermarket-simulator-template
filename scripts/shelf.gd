class_name Shelf
extends Node3D
## One wall shelf (the CC0 sk_shelf_wall_120 model) that holds one product.
##
## The shelf has 4 boards. Each board gets `columns x rows` slots from the product
## table (Products.ALL), so a different product lays itself out on its own.
## Items are added and taken in a fixed order (eye-level board first), so the
## shelf empties from where you stocked last.
##
## Interaction: look at the shelf while carrying a box of the same product and
## press E / click (hold to keep stocking).

signal stock_changed

const MODEL := "res://assets/store/sk_shelf_wall_120.glb"
## Heights of the 4 board tops, the usable width and the depth of a board (metres,
## measured from the model). The board front edge is at z = BOARD_FRONT.
const BOARDS := [0.291, 0.691, 1.091, 1.491]
const FILL_ORDER := [2, 1, 3, 0]   # eye level first, bottom board last
const INNER_WIDTH := 1.10
const BOARD_FRONT := 0.385
const SIZE := Vector3(1.2, 1.96, 0.425)

@export var product_id := "soda"
## How full the shelf is when the game starts (0 to 1).
@export_range(0.0, 1.0) var start_fill := 0.5

var stock := 0
var _slots: Array[Transform3D] = []
var _items: Array[Node3D] = []


func _ready() -> void:
	add_child((load(MODEL) as PackedScene).instantiate())
	_build_slots()
	_add_price_tags()
	Interact.add_body(self, Vector3(SIZE.x, SIZE.y, SIZE.z + 0.1), Vector3(0.0, SIZE.y * 0.5, SIZE.z * 0.5))
	# Solid for the player.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	shape.shape = box
	shape.position = Vector3(0.0, SIZE.y * 0.5, SIZE.z * 0.5)
	body.add_child(shape)
	add_child(body)
	for i in int(round(capacity() * start_fill)):
		add_item(false)


func capacity() -> int:
	return _slots.size()


func is_full() -> bool:
	return stock >= capacity()


## Puts one item on the next free slot. Returns false if the shelf is full.
func add_item(animate := true) -> bool:
	if is_full():
		return false
	var item := Products.instance(product_id)
	item.transform = _slots[stock]
	add_child(item)
	_items.append(item)
	stock += 1
	if animate:
		item.scale = Vector3.ONE * 0.6
		item.create_tween().tween_property(item, "scale", Vector3.ONE, 0.12) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stock_changed.emit()
	return true


## Takes the last stocked item away (a customer picks it). Returns false if empty.
func take_item() -> bool:
	if stock <= 0:
		return false
	stock -= 1
	var item: Node3D = _items.pop_back()
	var tween := item.create_tween()
	tween.tween_property(item, "scale", Vector3.ONE * 0.01, 0.15)
	tween.tween_callback(item.queue_free)
	stock_changed.emit()
	return true


## Where a customer stands to take something from this shelf (world space).
func customer_spot() -> Vector3:
	return to_global(Vector3(randf_range(-0.35, 0.35), 0.0, SIZE.z + 0.55))


# --- interaction (see Interact) ----------------------------------------------
func prompt(player: Player) -> String:
	var name_text := Products.display_name(product_id)
	if player.carried_product == "":
		return "%s  %d / %d" % [name_text, stock, capacity()]
	if player.carried_product != product_id:
		return "This shelf is for %s" % name_text
	if is_full():
		return "Shelf full"
	return "Stock %s" % name_text


func can_use(player: Player) -> bool:
	return player.carried_product == product_id and not is_full()


func use(player: Player) -> bool:
	if not can_use(player):
		return false
	if add_item():
		player.take_from_box()
		return true
	return false


# --- layout --------------------------------------------------------------------
func _build_slots() -> void:
	var info := Products.info(product_id)
	var size: Vector3 = info["size"]
	var columns: int = info["columns"]
	var rows: int = info["rows"]
	var step_x := INNER_WIDTH / columns
	for board: int in FILL_ORDER:
		for column in columns:
			for row in rows:
				var x := -INNER_WIDTH * 0.5 + (column + 0.5) * step_x
				var z := BOARD_FRONT - size.z * 0.5 - 0.01 - row * (size.z + 0.03)
				# A tiny random turn so a full shelf does not look copy-pasted.
				var yaw := deg_to_rad(randf_range(-4.0, 4.0))
				_slots.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, BOARDS[board] + 0.001, z)))


## The model has a price strip with example prices printed on it. We cover each
## strip with a plain label strip (2 mm in front of it, so nothing z-fights) and
## print the real product name and price on that.
func _add_price_tags() -> void:
	var strip_material := StandardMaterial3D.new()
	strip_material.albedo_color = Color("f4f1e8")
	strip_material.roughness = 0.6
	var tag_material := StandardMaterial3D.new()
	tag_material.albedo_color = Color("ffd166")
	tag_material.roughness = 0.6
	for board: float in BOARDS:
		_strip_box(Vector3(1.10, 0.058, 0.004), Vector3(0.0, board + 0.009, 0.407), strip_material)
		_strip_box(Vector3(0.12, 0.05, 0.002), Vector3(-0.40, board + 0.009, 0.410), tag_material)
		_strip_label(Products.money(Products.price(product_id)), Vector3(-0.40, board + 0.009, 0.4115), 0.00034)
		_strip_label(Products.display_name(product_id), Vector3(0.05, board + 0.009, 0.4095), 0.00028)


func _strip_box(size: Vector3, position: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)


func _strip_label(text: String, position: Vector3, pixel_size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Hud.FONT
	label.font_size = 96
	label.pixel_size = pixel_size
	label.modulate = Color("1d2230")
	label.outline_size = 0
	label.double_sided = false
	label.position = position
	add_child(label)
