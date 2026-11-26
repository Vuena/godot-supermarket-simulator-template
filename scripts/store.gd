class_name Store
extends Node3D
## Builds the little shop from code: light, floor, walls with windows and a door,
## ceiling lights, the shelves, the delivery pallets, the checkout and a few plants.
## Change the SHELVES / PILES tables to rearrange it.
##
## The room is 9 x 7 m: x from -4.5 to 4.5, z from -3.5 (back wall) to 3.5
## (front wall with the door). The player starts behind the counter.

const HALF := Vector2(4.5, 3.5)
const HEIGHT := 3.2
const DOOR_X := Vector2(1.9, 3.3)   # the door gap in the front wall

## [product, position, turn in degrees, how full at the start]
## Back wall shelves face +Z (turn 0); right wall shelves face -X (turn -90).
const SHELVES := [
	["soda", Vector3(-3.3, 0.0, -HALF.y + 0.005), 0.0, 0.55],
	["soda", Vector3(-2.1, 0.0, -HALF.y + 0.005), 0.0, 0.3],
	["cereal", Vector3(-0.9, 0.0, -HALF.y + 0.005), 0.0, 0.6],
	["cereal", Vector3(0.3, 0.0, -HALF.y + 0.005), 0.0, 0.35],
	["soda", Vector3(HALF.x - 0.005, 0.0, -0.9), -90.0, 0.8],
	["cereal", Vector3(HALF.x - 0.005, 0.0, 0.3), -90.0, 0.8],
]
## [product, x, z] of the delivery pallets in the back corner.
const PILES := [["soda", 2.1, -2.85], ["cereal", 3.55, -2.85]]
const CHECKOUT_POSITION := Vector3(-2.4, 0.0, 1.7)
const PLAYER_START := Vector3(-1.95, 0.0, 2.75)

var shelves: Array[Shelf] = []
var piles: Array[StockPile] = []
var checkout: Checkout


func _ready() -> void:
	_build_environment()
	_build_room()
	_build_lights()
	for entry: Array in SHELVES:
		var shelf := Shelf.new()
		shelf.product_id = entry[0]
		shelf.start_fill = entry[3]
		shelf.position = entry[1]
		shelf.rotation_degrees.y = entry[2]
		add_child(shelf)
		shelves.append(shelf)
	for entry: Array in PILES:
		var pile := StockPile.new()
		pile.product_id = entry[0]
		pile.position = Vector3(entry[1], 0.0, entry[2])
		add_child(pile)
		piles.append(pile)
	checkout = Checkout.new()
	checkout.position = CHECKOUT_POSITION
	add_child(checkout)
	_build_decor()


func door_inside() -> Vector3:
	return Vector3((DOOR_X.x + DOOR_X.y) * 0.5, 0.0, HALF.y - 0.8)


func door_outside() -> Vector3:
	return Vector3((DOOR_X.x + DOOR_X.y) * 0.5, 0.0, HALF.y + 1.1)


## A point in the middle of the shop floor; leaving customers pass it so they do
## not brush past the cashier.
func aisle_point() -> Vector3:
	return Vector3(0.9, 0.0, 0.1)


## Where customers come from and go to (off to the side, outside).
func street_exit() -> Vector3:
	return Vector3(8.5, 0.0, HALF.y + 3.0)


# --- light and sky -------------------------------------------------------------
func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("5c93d1")
	sky_material.sky_horizon_color = Color("cfe2f2")
	sky_material.ground_horizon_color = Color("cfe2f2")
	sky_material.ground_bottom_color = Color("8a9aa8")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff4e6")
	environment.ambient_light_energy = 0.38
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 0.6
	environment.ssao_intensity = 1.4
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	# Afternoon sun through the front windows.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 160.0, 0.0)
	sun.light_energy = 1.1
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)


func _build_lights() -> void:
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color("fffaf0")
	panel_material.emission_enabled = true
	panel_material.emission = Color("fff6e0")
	panel_material.emission_energy_multiplier = 2.0
	for p: Vector3 in [Vector3(-2.7, 0, -1.6), Vector3(0.0, 0, -1.6), Vector3(2.7, 0, -1.6),
			Vector3(-2.4, 0, 1.6), Vector3(0.6, 0, 1.4)]:
		_box(Vector3(1.4, 0.04, 0.35), Vector3(p.x, HEIGHT - 0.02, p.z), panel_material, false)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(p.x, HEIGHT - 0.3, p.z)
		lamp.omni_range = 6.0
		lamp.light_energy = 0.75
		lamp.light_color = Color("fff3dd")
		add_child(lamp)


# --- room ----------------------------------------------------------------------
func _build_room() -> void:
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_texture = _tile_texture()
	floor_material.uv1_scale = Vector3(HALF.x, HALF.y, 1.0)  # 2 x 2 tiles per texture = 1 m
	floor_material.roughness = 0.35
	_plane(Vector2(HALF.x * 2.0, HALF.y * 2.0), Vector3.ZERO, floor_material)
	_static_box(Vector3(40.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))

	# Outside: pavement and a strip of road.
	var pavement := _flat(Color("b7b3ab"), 0.9)
	_plane(Vector2(40.0, 12.0), Vector3(0.0, -0.01, HALF.y + 6.0), pavement)
	_box(Vector3(40.0, 0.02, 6.0), Vector3(0.0, -0.005, HALF.y + 9.0), _flat(Color("4a4f57"), 0.9), false)
	_plane(Vector2(40.0, 30.0), Vector3(0.0, -0.06, 0.0), _flat(Color("9fb07f"), 1.0))

	var wall := _flat(Color("eef1ea"), 0.85)
	var accent_wall := _flat(Color("cfe8dc"), 0.85)
	var band := _flat(Color("2f6f73"), 0.6)
	var trim := _flat(Color("f4b942"), 0.5)
	var t := 0.2
	# Back and side walls: light upper part, teal lower band with a yellow line.
	_wall(Vector3(HALF.x * 2.0 + 2 * t, HEIGHT, t), Vector3(0.0, HEIGHT * 0.5, -HALF.y - t * 0.5), accent_wall)
	_wall(Vector3(t, HEIGHT, HALF.y * 2.0), Vector3(-HALF.x - t * 0.5, HEIGHT * 0.5, 0.0), wall)
	_wall(Vector3(t, HEIGHT, HALF.y * 2.0), Vector3(HALF.x + t * 0.5, HEIGHT * 0.5, 0.0), wall)
	_box(Vector3(HALF.x * 2.0, 0.9, 0.01), Vector3(0.0, 0.45, -HALF.y + 0.005), band, false)
	_box(Vector3(HALF.x * 2.0, 0.05, 0.012), Vector3(0.0, 0.925, -HALF.y + 0.006), trim, false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.01, 0.9, HALF.y * 2.0), Vector3(side * (HALF.x - 0.005), 0.45, 0.0), band, false)
		_box(Vector3(0.012, 0.05, HALF.y * 2.0), Vector3(side * (HALF.x - 0.006), 0.925, 0.0), trim, false)

	# Front wall: solid below 0.9 m and above 2.5 m, windows between, a door gap.
	var front_z := HALF.y + t * 0.5
	for segment: Vector2 in [Vector2(-HALF.x - t, DOOR_X.x), Vector2(DOOR_X.y, HALF.x + t)]:
		var width := segment.y - segment.x
		var center := (segment.x + segment.y) * 0.5
		_wall(Vector3(width, 0.9, t), Vector3(center, 0.45, front_z), band)
		_wall(Vector3(width, HEIGHT - 2.5, t), Vector3(center, (HEIGHT + 2.5) * 0.5, front_z), wall)
		_glass(Vector3(width, 1.6, 0.02), Vector3(center, 1.7, front_z))
		_static_box(Vector3(width, 1.6, t), Vector3(center, 1.7, front_z))
		# Window frames.
		var frame := _flat(Color("1f3c3f"), 0.5)
		_box(Vector3(width, 0.06, t + 0.02), Vector3(center, 0.93, front_z), frame, false)
		_box(Vector3(width, 0.06, t + 0.02), Vector3(center, 2.47, front_z), frame, false)
		var mullions := int(width / 1.6)
		for i in mullions + 1:
			var x := segment.x + 0.03 + i * (width - 0.06) / maxf(mullions, 1)
			_box(Vector3(0.06, 1.6, t + 0.02), Vector3(x, 1.7, front_z), frame, false)
	# Above the door.
	_wall(Vector3(DOOR_X.y - DOOR_X.x, HEIGHT - 2.3, t), Vector3((DOOR_X.x + DOOR_X.y) * 0.5, (HEIGHT + 2.3) * 0.5, front_z), wall)
	_box(Vector3(DOOR_X.y - DOOR_X.x + 0.12, 0.08, t + 0.04), Vector3((DOOR_X.x + DOOR_X.y) * 0.5, 2.3, front_z), _flat(Color("1f3c3f"), 0.5), false)

	# Ceiling (no shadow, so the sun still reaches in through the windows).
	var ceiling := _flat(Color("f7f5ef"), 0.9)
	_box(Vector3(HALF.x * 2.0 + 0.4, 0.1, HALF.y * 2.0 + 0.4), Vector3(0.0, HEIGHT + 0.05, 0.0), ceiling, false)


func _build_decor() -> void:
	var plant_scene: PackedScene = load("res://assets/props/ap_plant_small.glb")
	for p: Vector3 in [Vector3(DOOR_X.x - 0.35, 0.0, HALF.y - 0.35), Vector3(DOOR_X.y + 0.35, 0.0, HALF.y - 0.35),
			Vector3(-HALF.x + 0.35, 0.0, HALF.y - 0.35)]:
		var plant: Node3D = plant_scene.instantiate()
		plant.position = p
		plant.scale = Vector3.ONE * 3.0
		plant.rotation.y = randf() * TAU
		add_child(plant)
	# The delivery corner: two closed cases and a forklift sign on the side wall.
	var case_scene: PackedScene = load("res://assets/props/fk_box_closed.glb")
	for p: Vector3 in [Vector3(4.12, 0.0, -1.95), Vector3(4.12, 0.401, -1.97)]:
		var case: Node3D = case_scene.instantiate()
		case.position = p
		case.rotation_degrees.y = 90.0 if p.y == 0.0 else 93.0
		add_child(case)
	_static_box(Vector3(0.42, 0.8, 0.62), Vector3(4.12, 0.4, -1.95))
	var forklift_sign: Node3D = (load("res://assets/props/fk_sign_forklift.glb") as PackedScene).instantiate()
	forklift_sign.position = Vector3(HALF.x - 0.004, 1.45, -2.6)
	forklift_sign.rotation_degrees.y = -90.0
	add_child(forklift_sign)
	# Entrance mat.
	_box(Vector3(DOOR_X.y - DOOR_X.x, 0.012, 1.0), Vector3((DOOR_X.x + DOOR_X.y) * 0.5, 0.006, HALF.y - 0.55),
			_flat(Color("3b3f46"), 1.0), false)
	# Aisle signs above the shelves.
	_sign("DRINKS", Vector3(-2.7, 2.45, -HALF.y + 0.02))
	_sign("BREAKFAST", Vector3(-0.3, 2.45, -HALF.y + 0.02))
	_sign("DELIVERIES", Vector3(2.8, 2.45, -HALF.y + 0.02))
	_sign("MINI MART", Vector3((DOOR_X.x + DOOR_X.y) * 0.5, 2.75, HALF.y + 0.22))


func _sign(text: String, position: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Hud.FONT
	label.font_size = 96
	label.pixel_size = 0.0035
	label.modulate = Color("2f6f73")
	label.outline_size = 0
	label.position = position
	label.double_sided = false
	add_child(label)
	return label


# --- helpers ---------------------------------------------------------------------
## Floor tiles: 2 x 2 tiles with grout lines in a 64 px texture.
func _tile_texture() -> Texture2D:
	var size := 64
	var image := Image.create_empty(size, size, true, Image.FORMAT_RGBA8)
	var a := Color("f2eee6")
	var b := Color("dcd6ca")
	var grout := Color("c4bdb0")
	for y in size:
		for x in size:
			var tile := int(x >= size / 2) + int(y >= size / 2)
			var color := a if tile % 2 == 0 else b
			if x % (size / 2) == 0 or y % (size / 2) == 0:
				color = grout
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _flat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _glass(size: Vector3, position: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.75, 0.88, 0.95, 0.18)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05
	material.metallic_specular = 0.9
	var mesh_instance := _box(size, position, material, false)
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _box(size: Vector3, position: Vector3, material: Material, cast_shadow := true) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	if not cast_shadow:
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	return mesh_instance


func _plane(size: Vector2, position: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)


## A visible wall that the player cannot walk through.
func _wall(size: Vector3, position: Vector3, material: Material) -> void:
	_box(size, position, material)
	_static_box(size, position)


func _static_box(size: Vector3, position: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = position
	body.add_child(shape)
	add_child(body)
