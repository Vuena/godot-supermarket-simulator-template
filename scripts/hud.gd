class_name Hud
extends CanvasLayer
## The on-screen interface, built in code so it is easy to read and restyle.
##   top left:      money and customers served
##   top centre:    the checkout panel while someone is at the counter
##   centre:        crosshair and the "what E does" prompt under it
##   bottom right:  the box you are carrying
##   bottom left:   controls (H hides them)
##   top right:     short messages
## Colours and the font are at the top; change them to restyle everything.

const FONT := preload("res://assets/fonts/Fredoka-Bold.ttf")
const INK := Color(0.09, 0.10, 0.17, 0.84)
const INK_LINE := Color(1, 1, 1, 0.10)
const TEXT := Color("fff8ef")
const TEXT_DIM := Color(1, 0.97, 0.93, 0.62)
const MONEY := Color("ffd166")
const GO := Color("7be0a5")
const WARN := Color("ff8f70")
const KEY_COLOR := Color("ffe7a8")

const CONTROLS := [
	["WASD", "move"], ["Mouse", "look"], ["E / Click", "use"], ["Hold", "stock fast"],
	["Q", "drop box"], ["Shift", "run"], ["Esc", "free mouse"], ["H", "hide help"],
]

var _main: Node
var _money: Label
var _served: Label
var _checkout_panel: PanelContainer
var _checkout_label: Label
var _crosshair: Panel
var _prompt: PanelContainer
var _prompt_key: Label
var _prompt_label: Label
var _box_panel: PanelContainer
var _box_label: Label
var _help: PanelContainer
var _toasts: VBoxContainer
var _mouse_hint: PanelContainer


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 18
	root.theme = theme
	add_child(root)

	# Money and served.
	var stats := HBoxContainer.new()
	stats.position = Vector2(18, 16)
	stats.add_theme_constant_override("separation", 8)
	var money_panel := _panel(INK, 10)
	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 8)
	money_row.add_child(_coin())
	_money = _label("$0.00", 24, MONEY)
	money_row.add_child(_money)
	money_panel.add_child(money_row)
	stats.add_child(money_panel)
	var served_panel := _panel(INK, 10)
	_served = _label("", 18, TEXT)
	_served.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	served_panel.add_child(_served)
	stats.add_child(served_panel)
	root.add_child(stats)

	# Checkout panel.
	_checkout_panel = _panel(INK, 10)
	_checkout_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_checkout_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_checkout_panel.offset_top = 16
	_checkout_label = _label("", 19, TEXT)
	_checkout_panel.add_child(_checkout_label)
	_checkout_panel.visible = false
	root.add_child(_checkout_panel)

	# Crosshair and prompt.
	_crosshair = Panel.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)
	_set_crosshair(false)
	_prompt = _panel(Color(0.09, 0.10, 0.17, 0.88), 10)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = 34
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 10)
	var key := _key_cap("E")
	_prompt_key = key.get_child(0)
	prompt_row.add_child(key)
	_prompt_label = _label("", 19, TEXT)
	prompt_row.add_child(_prompt_label)
	_prompt.add_child(prompt_row)
	_prompt.visible = false
	root.add_child(_prompt)

	# Carried box.
	_box_panel = _panel(INK, 10)
	_box_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_box_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_box_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box_panel.offset_right = -18
	_box_panel.offset_bottom = -16
	_box_label = _label("", 18, TEXT)
	_box_panel.add_child(_box_label)
	_box_panel.visible = false
	root.add_child(_box_panel)

	# Controls.
	_help = _panel(INK, 12)
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help.offset_left = 18
	_help.offset_bottom = -16
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	for entry: Array in CONTROLS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(_key_cap(entry[0], 14))
		row.add_child(_label(entry[1], 15, TEXT_DIM))
		grid.add_child(row)
	_help.add_child(grid)
	root.add_child(_help)

	# "Click to look around" while the mouse is free.
	_mouse_hint = _panel(Color(0.09, 0.10, 0.17, 0.88), 10)
	_mouse_hint.set_anchors_preset(Control.PRESET_CENTER)
	_mouse_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_mouse_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_mouse_hint.offset_bottom = -30
	_mouse_hint.add_child(_label("Click to look around", 19, MONEY))
	_mouse_hint.visible = false
	root.add_child(_mouse_hint)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_right = -18
	_toasts.offset_top = 16
	_toasts.add_theme_constant_override("separation", 6)
	root.add_child(_toasts)


## Called once by main.gd.
func setup(main: Node) -> void:
	_main = main
	var player: Player = main.player
	player.box_changed.connect(refresh)
	player.target_changed.connect(refresh)
	main.store.checkout.scanning_changed.connect(refresh)
	for shelf: Shelf in main.store.shelves:
		shelf.stock_changed.connect(_on_shelf_changed.bind(shelf))
	refresh()


func _process(_delta: float) -> void:
	# The prompt text depends on what the player carries and looks at; cheap to redo.
	if _main != null:
		_update_prompt()
		_mouse_hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED 				and not _main.player.ai_active and DisplayServer.get_name() != "headless"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_help.visible = not _help.visible


func refresh() -> void:
	if _main == null:
		return
	_money.text = Products.money(_main.money)
	_served.text = "Served  %d" % _main.served
	var player: Player = _main.player
	_box_panel.visible = player.carried_product != ""
	if _box_panel.visible:
		_box_label.text = "Box of %s   %d left   [Q] drop" % [Products.display_name(player.carried_product), player.carried_count]
	var checkout: Checkout = _main.store.checkout
	_checkout_panel.visible = checkout.current != null
	if _checkout_panel.visible:
		_checkout_label.text = "Checkout   %d / %d scanned   Total %s" % [
				checkout.scanned, checkout.items_on_counter.size(), Products.money(checkout.total)]
	_update_prompt()


## A message in the top right corner that fades out after a few seconds.
func toast(text: String, color := TEXT) -> void:
	var panel := _panel(INK, 8)
	panel.add_child(_label(text, 17, color))
	_toasts.add_child(panel)
	var tween := panel.create_tween()
	tween.tween_interval(2.8)
	tween.tween_property(panel, "modulate:a", 0.0, 0.5)
	tween.tween_callback(panel.queue_free)


func _update_prompt() -> void:
	var player: Player = _main.player
	var text := ""
	var usable := false
	if player.target != null:
		text = player.target.prompt(player)
		usable = player.target.can_use(player)
	_prompt.visible = text != ""
	_prompt_label.text = text
	(_prompt_key.get_parent() as Control).visible = usable
	_prompt_label.add_theme_color_override("font_color", TEXT if usable else TEXT_DIM)
	_set_crosshair(usable)


func _on_shelf_changed(shelf: Shelf) -> void:
	if shelf.stock == 0:
		toast("%s shelf is empty" % Products.display_name(shelf.product_id), WARN)


# --- small builders ----------------------------------------------------------
func _set_crosshair(active: bool) -> void:
	var size := 12.0 if active else 6.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0) if active else Color(1, 1, 1, 0.9)
	style.set_corner_radius_all(int(size))
	style.border_color = GO
	style.set_border_width_all(3 if active else 0)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 2
	_crosshair.add_theme_stylebox_override("panel", style)
	_crosshair.custom_minimum_size = Vector2(size, size)
	_crosshair.size = Vector2(size, size)
	_crosshair.position = -_crosshair.size * 0.5
	_crosshair.offset_left = -size * 0.5
	_crosshair.offset_top = -size * 0.5
	_crosshair.offset_right = size * 0.5
	_crosshair.offset_bottom = size * 0.5


func _coin() -> Panel:
	var coin := Panel.new()
	coin.custom_minimum_size = Vector2(22, 22)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = MONEY
	style.set_corner_radius_all(11)
	style.border_color = Color("c9962c")
	style.set_border_width_all(3)
	coin.add_theme_stylebox_override("panel", style)
	return coin


func _panel(color: Color, padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	style.set_content_margin_all(padding)
	style.content_margin_left = padding + 4
	style.content_margin_right = padding + 4
	style.border_color = INK_LINE
	style.set_border_width_all(1)
	style.shadow_color = Color(0, 0, 0, 0.18)
	style.shadow_size = 6
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _key_cap(text: String, size := 18) -> PanelContainer:
	var cap := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = KEY_COLOR
	style.set_corner_radius_all(6)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 0
	style.content_margin_bottom = 1
	style.border_color = Color("c99a4a")
	style.border_width_bottom = 3
	cap.add_theme_stylebox_override("panel", style)
	cap.add_child(_label(text, size, Color("3a2a12")))
	return cap
