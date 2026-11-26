class_name StockPile
extends Node3D
## A pallet of delivery boxes for one product. It never runs out: this template
## has no ordering or money for stock (that is where you would add a shop computer).
## Look at it and press E / click to pick up a box; do it again with a box in
## your hands to put the box back.

const PALLET := "res://assets/props/fk_pallet_wood.glb"
const CARTON := "res://assets/store/sk_carton_s.glb"
const CARTON_SCALE := 1.5   # the CC0 carton is 30 x 17 x 20 cm; scaled up to read as a case
const PALLET_TOP := 0.144

@export var product_id := "soda"


func _ready() -> void:
	add_child((load(PALLET) as PackedScene).instantiate())
	var carton_scene: PackedScene = load(CARTON)
	# 2 x 2 cartons per layer, 3 layers (one missing on top), a tiny random turn each.
	var carton_size := Vector3(0.30, 0.17, 0.20) * CARTON_SCALE
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(product_id)
	for layer in 3:
		for ix in 2:
			for iz in 2:
				if layer == 2 and ix == 1 and iz == 0:
					continue  # leave a gap on top so it looks used
				var carton: Node3D = carton_scene.instantiate()
				carton.scale = Vector3.ONE * CARTON_SCALE
				carton.position = Vector3(
						(ix - 0.5) * (carton_size.x + 0.02),
						PALLET_TOP + layer * carton_size.y,
						(iz - 0.5) * (carton_size.z + 0.02))
				carton.rotation.y = deg_to_rad(rng.randf_range(-2.0, 2.0))
				add_child(carton)
	_add_sign()
	var height := PALLET_TOP + carton_size.y * 3.0
	Interact.add_body(self, Vector3(1.2, height, 0.8), Vector3(0.0, height * 0.5, 0.0))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, height, 0.8)
	shape.shape = box
	shape.position.y = height * 0.5
	body.add_child(shape)
	add_child(body)


func prompt(player: Player) -> String:
	var name_text := Products.display_name(product_id)
	if player.carried_product == "":
		return "Pick up a box of %s" % name_text
	return "Put the box back"


func can_use(_player: Player) -> bool:
	return true


func use(player: Player) -> bool:
	if player.carried_product != "":
		player.drop_box()
		return true
	player.pick_up_box(product_id, Products.info(product_id)["box"])
	return true


## A label on the front of the stack.
func _add_sign() -> void:
	var label := Label3D.new()
	label.text = Products.display_name(product_id).to_upper()
	label.font = Hud.FONT
	label.font_size = 96
	label.pixel_size = 0.0016
	label.outline_size = 18
	label.outline_modulate = Color("1d2230")
	label.modulate = Color("fff3d6")
	label.double_sided = false
	label.position = Vector3(0.0, PALLET_TOP + 0.17 * CARTON_SCALE * 1.5, 0.335)
	add_child(label)
