extends Node3D
## Wires the template together: money, customers arriving, and the HUD.
##
## Scene tree (scenes/main.tscn):
##   Main  (this script)
##   |- Store       builds the room, shelves, pallets, checkout   (store.gd)
##   |- Customers   shoppers are spawned in here                  (customer.gd)
##   |- Player      first-person shopkeeper                       (player.gd)
##   `- HUD         money, crosshair, prompts, messages           (hud.gd)
##
## The loop: pick up a box at a pallet -> stock the shelf -> customers take items
## and queue -> scan their items at the counter -> they pay -> repeat.

const CUSTOMER_SCENE := preload("res://scenes/customer.tscn")
## Seconds between customers (random in this range) and how many can be inside.
const ARRIVAL_SECONDS := Vector2(9.0, 15.0)
const MAX_CUSTOMERS := 3

var money := 20.0
var served := 0
var lost := 0

@onready var store: Store = $Store
@onready var player: Player = $Player
@onready var hud: Hud = $HUD
@onready var _customers: Node3D = $Customers

var _next_customer := 3.0
var spawning := true


func _ready() -> void:
	InputSetup.register()
	player.global_position = Store.PLAYER_START
	store.checkout.paid.connect(_on_paid)
	hud.setup(self)

	# `--autopilot` (used by tools/record.sh) drives the demo by script. See autopilot.gd.
	if "--autopilot" in OS.get_cmdline_user_args():
		var autopilot := Autopilot.new()
		autopilot.main = self
		add_child(autopilot)


func _process(delta: float) -> void:
	if not spawning:
		return
	_next_customer -= delta
	if _next_customer <= 0.0:
		_next_customer = randf_range(ARRIVAL_SECONDS.x, ARRIVAL_SECONDS.y)
		if _customers.get_child_count() < MAX_CUSTOMERS:
			spawn_customer()


## Sends a new customer in. Without a list it wants 1-3 random items.
func spawn_customer(shopping_list := {}, character := "", start_inside := false) -> Customer:
	var customer: Customer = CUSTOMER_SCENE.instantiate()
	customer.store = store
	customer.character = character
	customer.start_inside = start_inside
	var wanted := shopping_list.duplicate()
	if wanted.is_empty():
		for i in randi_range(1, 3):
			var id: String = Products.ALL.keys().pick_random()
			wanted[id] = wanted.get(id, 0) + 1
	customer.shopping_list = wanted
	customer.position = store.door_inside() if start_inside else store.street_exit()
	customer.gave_up.connect(_on_gave_up)
	_customers.add_child(customer)
	return customer


func _on_paid(amount: float) -> void:
	money += amount
	served += 1
	hud.toast("+%s  thank you!" % Products.money(amount), Hud.MONEY)
	hud.refresh()


func _on_gave_up() -> void:
	lost += 1
	hud.toast("A customer left: the shelves were empty", Hud.WARN)
	hud.refresh()
