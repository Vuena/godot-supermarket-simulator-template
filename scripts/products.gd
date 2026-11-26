class_name Products
extends RefCounted
## The product table. Every product the store sells is one entry here.
##
## To add a product: drop its .glb into assets/store/, add an entry below, then
## give it a shelf and a pallet in store.gd (SHELVES and PILES).
##   name     shown in the HUD and on the pallet sign
##   price    what a customer pays for one
##   model    the .glb (origin at the bottom centre, front facing +Z)
##   size     width x height x depth in metres, used to lay out the shelf rows
##   columns  items side by side on one shelf board, rows = items front to back
##   box      how many items one delivery box holds

const ALL := {
	"soda": {
		"name": "Fizz Cola", "price": 1.20,
		"model": "res://assets/store/sk_prod_can_soda_a.glb",
		"size": Vector3(0.066, 0.115, 0.066), "columns": 10, "rows": 2, "box": 20,
	},
	"cereal": {
		"name": "Crunchy Oats", "price": 3.50,
		"model": "res://assets/store/sk_prod_cereal_l_a.glb",
		"size": Vector3(0.19, 0.29, 0.07), "columns": 5, "rows": 2, "box": 10,
	},
}

static var _scenes := {}


static func info(id: String) -> Dictionary:
	return ALL[id]


static func display_name(id: String) -> String:
	return ALL[id]["name"]


static func price(id: String) -> float:
	return ALL[id]["price"]


## A new instance of the product's model.
static func instance(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(ALL[id]["model"])
	return (_scenes[id] as PackedScene).instantiate()


static func money(value: float) -> String:
	return "$%.2f" % value
