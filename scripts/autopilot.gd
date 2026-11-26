class_name Autopilot
extends Node
## Scripted demo used to record the README GIF (see tools/record.sh). Only added
## when the game is started with the user argument `--autopilot`.
## The shopkeeper grabs a box of cola, fills a shelf, walks to the counter and
## scans the first customer's items.

var main: Node

var _player: Player
var _steps: Array = []
var _look_target := Vector3.ZERO
var _look := Vector3.ZERO
var _timer := 0.0


func _ready() -> void:
	_player = main.player
	_player.ai_active = true
	main.spawning = false
	var store: Store = main.store
	var pile: StockPile = store.piles[0]
	var shelf: Shelf = store.shelves[1]
	var checkout: Checkout = store.checkout

	_player.global_position = pile.global_position + Vector3(-0.2, 0.0, 1.35)
	_look = pile.global_position + Vector3(0.0, 0.55, 0.0)
	_look_target = _look
	# One customer is already inside and wants 2 cereal boxes and 1 cola.
	main.spawn_customer({"cereal": 2, "soda": 1}, Customer.CHARACTERS[5], true)

	var shelf_front := shelf.to_global(Vector3(0.1, 0.0, 1.35))
	_steps = [
		["wait", 0.7],
		["use", 1, 0.0],
		["look", shelf.to_global(Vector3(0.0, 0.95, 0.2))],
		["move", shelf_front, 2.6],
		["wait", 0.2],
		["use", 20, 0.09],
		["wait", 0.3],
		["look", Vector3(0.0, 1.4, 2.0)],
		["move", Vector3(-0.6, 0.0, 0.3), 3.4],
		["move", Vector3(-0.8, 0.0, 2.75), 3.4],
		["look", checkout.to_global(Vector3(0.3, 1.1, -0.9))],
		["move", Store.PLAYER_START, 2.6],
		["wait_customer"],
		["wait", 0.5],
		["look", checkout.to_global(Vector3(0.35, 0.98, -0.2))],
		["wait", 0.4],
		["use", 3, 0.5],
		["wait", 0.6],
		["look", Vector3(1.2, 1.3, -2.0)],
		["wait", 99.0],
	]


func _process(delta: float) -> void:
	# Smooth look.
	_look = _look.lerp(_look_target, 1.0 - exp(-6.0 * delta))
	_player.look_at_point(_look)
	if _steps.is_empty():
		return
	var step: Array = _steps[0]
	match step[0]:
		"wait":
			_timer += delta
			if _timer >= step[1]:
				_next()
		"look":
			_look_target = step[1]
			_next()
		"move":
			var target: Vector3 = step[1]
			var to_target := target - _player.global_position
			to_target.y = 0.0
			var distance := to_target.length()
			if distance < 0.05:
				_next()
			else:
				_player.global_position += to_target / distance * minf(step[2] * delta, distance)
		"use":
			_timer -= delta
			if _timer <= 0.0:
				_player.use_target()
				_timer = step[2]
				step[1] -= 1
				if step[1] <= 0:
					_next()
		"wait_customer":
			if (main.store.checkout as Checkout).waiting_items() > 0:
				_next()


func _next() -> void:
	_steps.pop_front()
	_timer = 0.0
