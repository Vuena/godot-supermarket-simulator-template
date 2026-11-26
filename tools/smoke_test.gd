extends SceneTree
## Headless smoke test:
##   godot --headless --fixed-fps 60 --path . --script res://tools/smoke_test.gd
## Plays the whole loop through the same crosshair ray and input actions a player
## uses: walk, pick up a box, stock a shelf (and refuse the wrong shelf), a customer
## shops, queues and is scanned at the till, money goes up; a customer facing empty
## shelves gives up. Prints one line per check, exits with code 1 if any fails.

var _failures := 0
var _main: Node3D
var _player: Player


func _init() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(20)
	_main.spawning = false  # the test sends customers in itself
	_player = _main.player
	var store: Store = _main.store
	var checkout: Checkout = store.checkout

	_check(store.shelves.size() == 6, "6 shelves built (got %d)" % store.shelves.size())
	for shelf: Shelf in store.shelves:
		_check(shelf.stock > 0 and shelf.stock < shelf.capacity(),
				"%s shelf starts part-full (%d / %d)" % [shelf.product_id, shelf.stock, shelf.capacity()])

	# --- walking -------------------------------------------------------------
	_player.rotation.y = -PI * 0.5  # face +X, along the free aisle behind the counter
	var start := _player.global_position
	Input.action_press("move_forward")
	await _frames(40)
	Input.action_release("move_forward")
	_check(_player.global_position.distance_to(start) > 0.5, "the player walks forward")

	# --- pick up a box at the cola pallet -----------------------------------------
	var pile: StockPile = store.piles[0]
	await _aim(pile.global_position + Vector3(0.0, 0.0, 1.4), pile.global_position + Vector3(0, 0.5, 0))
	_check(_player.target == pile, "crosshair finds the cola pallet")
	_press("interact")
	await _frames(2)
	_check(_player.carried_product == "soda" and _player.carried_count == 20,
			"E picks up a box of 20 colas (%s, %d)" % [_player.carried_product, _player.carried_count])

	# --- the wrong shelf refuses, the right one takes items -----------------------
	var cereal_shelf: Shelf = store.shelves[2]
	var cereal_before := cereal_shelf.stock
	await _aim(cereal_shelf.to_global(Vector3(0, 0, 1.3)), cereal_shelf.to_global(Vector3(0, 1.0, 0.2)))
	_check(_player.target == cereal_shelf, "crosshair finds the cereal shelf")
	_press("interact")
	await _frames(2)
	_check(cereal_shelf.stock == cereal_before and _player.carried_count == 20, "a cola box does not go on the cereal shelf")

	var soda_shelf: Shelf = store.shelves[1]
	var soda_before := soda_shelf.stock
	await _aim(soda_shelf.to_global(Vector3(0, 0, 1.3)), soda_shelf.to_global(Vector3(0, 1.0, 0.2)))
	for i in 5:
		_press("interact")
		await _frames(2)
	_check(soda_shelf.stock == soda_before + 5 and _player.carried_count == 15,
			"5 presses put 5 colas on the shelf (%d -> %d, %d left in box)" % [soda_before, soda_shelf.stock, _player.carried_count])
	# Holding the button keeps stocking.
	Input.action_press("interact")
	await _frames(60)
	Input.action_release("interact")
	await _frames(2)
	_check(soda_shelf.stock > soda_before + 8, "holding E keeps stocking (%d on the shelf)" % soda_shelf.stock)
	_press("drop_box")
	await _frames(2)
	_check(_player.carried_product == "", "Q drops the box")

	# --- a customer shops, queues and pays -----------------------------------------
	var money_before: float = _main.money
	var cereal_total_before := _stock_of(store, "cereal")
	var customer: Customer = _main.spawn_customer({"cereal": 2, "soda": 1}, "", true)
	var reached := false
	for i in 60 * 40:
		await process_frame
		if checkout.current == customer:
			reached = true
			break
	_check(reached, "the customer shops and reaches the counter")
	_check(customer.basket.size() == 3, "the customer took 3 items (%s)" % [customer.basket])
	_check(_stock_of(store, "cereal") == cereal_total_before - 2, "2 cereal boxes left the shelves")
	await _aim(Store.PLAYER_START, checkout.to_global(Vector3(0.35, 0.98, -0.2)))
	_check(_player.target == checkout, "crosshair finds the counter")
	for i in 3:
		_press("interact")
		await _frames(3)
	var expected := 2 * Products.price("cereal") + Products.price("soda")
	_check(is_equal_approx(_main.money, money_before + expected),
			"3 scans, the customer pays %s (money %s -> %s)" % [Products.money(expected), Products.money(money_before), Products.money(_main.money)])
	_check(_main.served == 1 and checkout.current == null, "served count is 1 and the till is free")
	var left := false
	for i in 60 * 15:
		await process_frame
		if not is_instance_valid(customer):
			left = true
			break
	_check(left, "the customer walks out and is removed")

	# --- empty shelves: the next customer gives up -------------------------------------
	for shelf: Shelf in store.shelves:
		while shelf.take_item():
			pass
	await _frames(20)
	var unlucky: Customer = _main.spawn_customer({"soda": 1}, "", true)
	for i in 60 * 10:
		await process_frame
		if _main.lost > 0:
			break
	_check(_main.lost == 1, "a customer facing empty shelves gives up")
	_check(unlucky.basket.is_empty(), "and buys nothing")

	print("SMOKE TEST: %s" % ("PASSED" if _failures == 0 else "FAILED (%d)" % _failures))
	_main.queue_free()
	await _frames(2)
	quit(1 if _failures > 0 else 0)


## Puts the player at `stand` and points the crosshair at `point`, then waits for
## the physics ray to update.
func _aim(stand: Vector3, point: Vector3) -> void:
	_player.global_position = stand
	_player.velocity = Vector3.ZERO
	await physics_frame
	_player.look_at_point(point)
	await physics_frame
	await physics_frame


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _stock_of(store: Store, product: String) -> int:
	var total := 0
	for shelf: Shelf in store.shelves:
		if shelf.product_id == product:
			total += shelf.stock
	return total


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok    ", message)
	else:
		print("  FAIL  ", message)
		_failures += 1
