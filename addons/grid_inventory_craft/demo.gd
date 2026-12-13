extends Control
## One scalable canvas. All hit tests use the same virtual coordinates as _draw().

const Inventory := preload("res://addons/grid_inventory_craft/inventory_craft_model.gd")
const Pixels := preload("res://addons/grid_inventory_craft/pixels.gd")
const VIEW := Vector2(1200, 630)
const PAPER := Color("#fff1ce")
const GOLD := Color("#ffca65")
const MINT := Color("#78ebbb")
const DIM := Color("#a4bdca")
const DARK := Color("#0b1926")
const PANEL := Color("#172c3c")
const EDGE := Color("#355063")
const TILE := Color("#203b4c")
const RECIPES := [
	{"name": "Oak planks", "cost": {"wood": 3}, "out": {"plank": 2}},
	{"name": "Iron ingot", "cost": {"ore": 2, "coal": 1}, "out": {"ingot": 1}},
	{"name": "Field crate", "cost": {"plank": 2, "ingot": 1}, "out": {"crate": 1}},
]
const NAMES := {
	"wood": "Oak log", "ore": "Iron ore", "coal": "Coal", "plank": "Oak plank",
	"ingot": "Iron ingot", "crate": "Field crate", "apple": "Apple",
	"carrot": "Carrot", "leaf": "Herb",
}

var model := Inventory.new()
var _point := Vector2(-100, -100)
var _origin := -1
var _drag := false
var _saved := ""
var _note := ""
var _valid_count := true


func _ready() -> void:
	resized.connect(queue_redraw)
	_reset()


func _reset() -> void:
	model.configure(6, 3, 20)
	var supplies := {"wood": 35, "ore": 14, "coal": 9, "plank": 8, "ingot": 3,
			"carrot": 6, "apple": 12, "leaf": 9, "crate": 2}
	for id in supplies:
		model.add_item(0, id, supplies[id])
	for pair in [[1, 12], [9, 11], [7, 8], [3, 7]]:
		model.left_click(0, pair[0])
		model.left_click(0, pair[1])
		model.stow()
	model.add_item(1, "wood", 7)
	model.add_item(1, "apple", 5)
	model.add_item(1, "ore", 4)
	_drag = false
	_origin = -1
	_valid_count = true
	_note = "Right-click a stack to take half."
	queue_redraw()


func _zoom() -> float:
	return minf(size.x / VIEW.x, size.y / VIEW.y)


func _offset() -> Vector2:
	return (size - VIEW * _zoom()) * 0.5


func _pos(i: int) -> Vector2:
	return Vector2(54 + (i % 6) * 94, 449 if i >= 18 else 146 + floori(i / 6.0) * 92)


func _hit() -> int:
	for i in range(24):
		if Rect2(_pos(i), Vector2(84, 82)).has_point(_point):
			return i
	return -1


func _button(i: int, bulk: bool) -> Rect2:
	return Rect2(1054, 155 + i * 106 + (42 if bulk else 0), 86, 34)


func _use_slot(i: int, right: bool, quick: bool) -> void:
	var box := 1 if i >= 18 else 0
	var index := i % 18
	var before := model.totals()
	var old := model.hand()
	if quick:
		var moved := model.quick_transfer(box, index)
		_note = "Transferred %d items." % moved if moved else "Nothing to transfer or grid full."
	elif right:
		var changed := model.right_click(box, index)
		if changed and old.is_empty():
			_origin = i
			_note = "Split stack. Right-click to place one."
		elif changed:
			_note = "Placed one item."
		else:
			_note = "Use an empty or matching slot."
	else:
		var changed := model.left_click(box, index)
		if changed and old.is_empty():
			_origin = i
			_drag = true
			_note = "Release over a slot or click to drop."
		elif not changed:
			_note = "Stack full." if not old.is_empty() else "Choose a stack."
		else:
			_note = "Stack placed." if model.hand().is_empty() else "Items left on cursor."
	if model.hand().is_empty():
		_origin = -1
	_valid_count = _valid_count and model.conserved(before)


func _make(i: int, times: int) -> void:
	var recipe: Dictionary = RECIPES[i]
	var before := model.totals()
	if model.craft(recipe["cost"], recipe["out"], times):
		_valid_count = _valid_count and model.conserved(before, recipe["cost"], recipe["out"], times)
		_note = "%s  /  %d batches crafted." % [recipe["name"], times]
	else:
		_valid_count = _valid_count and model.conserved(before)
		_note = "Need materials or space in the bag."


func _action(i: int) -> void:
	if i == 0:
		_saved = model.export_json()
		_note = "Saved in memory, including cursor."
	elif i == 1:
		if not _saved.is_empty() and model.import_json(_saved):
			_origin = -1
			_drag = false
			_note = "Restored session snapshot."
		else:
			_note = "Save a snapshot first."
	else:
		_reset()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var before := model.totals()
			model.stow(0)
			model.stow(1)
			_drag = false
			_valid_count = _valid_count and model.conserved(before)
			if model.hand().is_empty():
				_origin = -1
				_note = "Cursor empty."
			else:
				_note = "Both grids full. Keep holding items."
			queue_redraw()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or _zoom() <= 0.0:
		return
	_point = (event.position - _offset()) / _zoom()
	queue_redraw()
	if not (event is InputEventMouseButton):
		return
	var i := _hit()
	if event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _drag and i >= 0 and i != _origin:
				_use_slot(i, false, false)
			_drag = false
			return
		if i >= 0:
			_use_slot(i, false, event.shift_pressed)
			return
		for n in range(3):
			if Rect2(834 + 114 * n, 28, 104, 40).has_point(_point):
				_action(n)
				return
			for bulk in [false, true]:
				if _button(n, bulk).has_point(_point):
					_make(n, 5 if bulk else 1)
					return
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and i >= 0:
		_drag = false
		_use_slot(i, true, false)


func _panel(x: float, y: float, w: float, h: float, fill: Color, rim: Color) -> void:
	for inset in [0, 2]:
		var color: Color = rim if inset == 0 else fill
		var a := x + float(inset)
		var b := y + float(inset)
		var wide := w - 2.0 * float(inset)
		var tall := h - 2.0 * float(inset)
		draw_rect(Rect2(a + 5, b, wide - 10, tall), color)
		draw_rect(Rect2(a + 2, b + 2, wide - 4, tall - 4), color)
		draw_rect(Rect2(a, b + 5, wide, tall - 10), color)


func _text(x: float, y: float, s: String, px: int, color: Color, bold: bool = false) -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	if bold:
		draw_string(font, Vector2(x + 0.75, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _sprite(id: String, x: float, y: float, unit: int) -> void:
	var rows: Array = Pixels.ART[id]
	for j in range(rows.size()):
		var row: String = rows[j]
		var start := 0
		while start < row.length():
			var end := start + 1
			while end < row.length() and row[end] == row[start]:
				end += 1
			if row[start] != ".":
				draw_rect(Rect2(x + start * unit, y + j * unit, (end - start) * unit, unit),
						Pixels.PALETTE[row[start]])
			start = end


func _draw_cell(i: int, active: int, holding: bool) -> void:
	var p := _pos(i)
	var cell := model.slot(1 if i >= 18 else 0, i % 18)
	var edge := EDGE if not cell.is_empty() else Color("#274154")
	var fill := TILE if not cell.is_empty() else Color("#102332")
	if holding and i == _origin:
		edge = GOLD
	if i == active:
		edge = MINT
		fill = Color("#23504e")
	_panel(p.x, p.y, 84, 82, fill, edge)
	if not cell.is_empty():
		_sprite(cell["id"], p.x + 9, p.y + 6, 4)
		_panel(p.x + 48, p.y + 51, 32, 25, DARK, DARK)
		var ink := GOLD if cell["count"] == model.stack_limit() else PAPER
		_text(p.x + (53 if cell["count"] >= 10 else 59), p.y + 70, str(cell["count"]), 17, ink, true)
	elif i == active:
		_text(p.x + 32, p.y + 51, "+", 28, MINT)


func _draw_recipe(i: int) -> void:
	var recipe: Dictionary = RECIPES[i]
	var products: Dictionary = recipe["out"]
	var cost: Dictionary = recipe["cost"]
	var id: String = products.keys()[0]
	var y := 146 + 106 * i
	_panel(670, y, 478, 94, TILE, EDGE)
	_panel(682, y + 11, 72, 72, DARK, DARK)
	_sprite(id, 686, y + 15, 4)
	_text(772, y + 37, "%s  ×%d" % [recipe["name"], products[id]], 22, PAPER, true)
	var x := 772
	for key in cost:
		_sprite(key, x, y + 48, 2)
		_text(x + 37, y + 72, "%d %s" % [cost[key], key], 16, DIM)
		x += 126
	for bulk in [false, true]:
		var n := 5 if bulk else 1
		var b := _button(i, bulk)
		var enabled := model.can_craft(cost, products, n)
		var fill := MINT if enabled else PANEL
		if enabled and b.has_point(_point):
			fill = GOLD
		_panel(b.position.x, b.position.y, 86, 34, fill, fill if enabled else EDGE)
		_text(b.position.x + 10, b.position.y + 23, "Craft ×%d" % n, 15, DARK if enabled else DIM, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	draw_set_transform(_offset(), 0, Vector2.ONE * _zoom())
	_sprite("pack", 29, 13, 2)
	_text(108, 56, "Grid Inventory & Crafting", 35, PAPER, true)
	_text(587, 54, "Micky   /   Godot 4.3", 16, DIM)
	for n in range(3):
		var x: int = 834 + 114 * n
		var hover := Rect2(x, 28, 104, 40).has_point(_point)
		_panel(x, 28, 104, 40, TILE if hover else PANEL, MINT if hover else EDGE)
		_text(x + 30, 54, ["Save", "Load", "Reset"][n], 17, PAPER, true)
	_panel(30, 90, 602, 462, PANEL, EDGE)
	_text(54, 127, "Backpack", 25, GOLD, true)
	_text(412, 125, "18 slots   /   Max stack 20", 16, DIM)
	_text(54, 436, "Storage chest", 20, GOLD, true)
	_text(443, 435, "Shift + click to move", 16, DIM)
	var active := _hit()
	var held := model.hand()
	for i in range(24):
		_draw_cell(i, active, not held.is_empty())
	_panel(648, 90, 522, 462, PANEL, EDGE)
	_text(670, 127, "Workbench", 25, GOLD, true)
	_text(951, 125, "Atomic batch crafting", 17, MINT, true)
	for i in range(3):
		_draw_recipe(i)
	_text(672, 489, "Uses backpack items only", 15, DIM)
	_text(972, 489, "Counts verified" if _valid_count else "Check counts", 15, MINT if _valid_count else GOLD)
	var note := _note
	if active >= 0 and held.is_empty():
		var item := model.slot(1 if active >= 18 else 0, active % 18)
		if not item.is_empty():
			note = "%s   /   %d of 20" % [NAMES[item["id"]], item["count"]]
	_text(672, 526, note, 19, PAPER)
	_text(37, 599, "Left", 18, GOLD, true)
	_text(87, 599, "Drag or merge", 18, PAPER)
	_text(287, 599, "Right", 18, GOLD, true)
	_text(350, 599, "Split or place one", 18, PAPER)
	_text(592, 599, "Shift + left", 18, GOLD, true)
	_text(705, 599, "Quick transfer", 18, PAPER)
	_text(941, 599, "Esc", 18, GOLD, true)
	_text(986, 599, "Stow items", 18, PAPER)
	if not held.is_empty():
		var point := _point.clamp(Vector2(16, 52), VIEW - Vector2(62, 40))
		if _origin >= 0:
			draw_dashed_line(_pos(_origin) + Vector2(42, 41), point, GOLD, 3, 7)
		_sprite(held["id"], point.x - 15, point.y - 50, 4)
		_panel(point.x + 26, point.y - 11, 34, 26, GOLD, GOLD)
		_text(point.x + (32 if held["count"] >= 10 else 38), point.y + 9, str(held["count"]), 17, DARK, true)
