extends RefCounted
## Two grids and a cursor. Empty slots are {}, stacks are {"id": String, "count": int}.
## Read slots through slot() and hand() so callers cannot mutate a stack by reference.

const BAG := 0
const CHEST := 1
const MAX_SIDE := 128
const MAX_UNITS := 1000000
const MAX_BATCH := 10000

var _state: Dictionary = {}


func _init(columns: int = 6, rows: int = 3, max_stack: int = 20,
		chest_columns: int = 6, chest_rows: int = 1) -> void:
	if not configure(columns, rows, max_stack, chest_columns, chest_rows):
		configure(6, 3, 20)


## Reset both grids. Invalid dimensions leave the current game intact.
func configure(columns: int, rows: int, max_stack: int,
		chest_columns: int = 6, chest_rows: int = 1) -> bool:
	for side in [columns, rows, chest_columns, chest_rows]:
		if side < 1 or side > MAX_SIDE:
			return false
	if max_stack < 1 or max_stack > MAX_UNITS:
		return false
	var grids := [[], []]
	for i in range(columns * rows):
		grids[BAG].append({})
	for i in range(chest_columns * chest_rows):
		grids[CHEST].append({})
	_state = {"version": 1, "width": [columns, chest_columns], "height": [rows, chest_rows],
			"max_stack": max_stack, "grids": grids, "hand": {}}
	return true


func columns_of(box: int) -> int:
	return _state["width"][box] if box in [BAG, CHEST] else 0


func rows_of(box: int) -> int:
	return _state["height"][box] if box in [BAG, CHEST] else 0


func stack_limit() -> int:
	return _state["max_stack"]


func _valid(box: int, index: int) -> bool:
	return index >= 0 and index < columns_of(box) * rows_of(box)


func slot(box: int, index: int) -> Dictionary:
	if not _valid(box, index):
		return {}
	return _state["grids"][box][index].duplicate()


func hand() -> Dictionary:
	return _state["hand"].duplicate()


func _stack(id: String, count: int) -> Dictionary:
	return {"id": id, "count": count} if count > 0 else {}


func _valid_id(id: Variant) -> bool:
	return typeof(id) == TYPE_STRING and id.length() <= 128 and not id.strip_edges().is_empty()


## Fill partial stacks first. Return the number inserted, never the remainder.
func _insert(grid: Array, id: String, count: int) -> int:
	var left := count
	for only_empty in [false, true]:
		for i in range(grid.size()):
			var cell: Dictionary = grid[i]
			if cell.is_empty() != only_empty or cell.get("id", id) != id:
				continue
			var old: int = cell.get("count", 0)
			var moved := mini(stack_limit() - old, left)
			grid[i] = _stack(id, old + moved)
			left -= moved
			if left == 0:
				return count
	return count - left


func add_item(box: int, id: String, count: int) -> int:
	if not _valid(box, 0) or not _valid_id(id) or count <= 0:
		return 0
	return _insert(_state["grids"][box], id, count)


## Left click picks up, drops, merges up to the cap, or swaps unlike stacks.
func left_click(box: int, index: int) -> bool:
	if not _valid(box, index):
		return false
	var cell := slot(box, index)
	var held := hand()
	if cell.is_empty() and held.is_empty():
		return false
	if cell.is_empty() or held.is_empty() or cell["id"] != held["id"]:
		_state["grids"][box][index] = held
		_state["hand"] = cell
		return true
	return _deposit(box, index, held["count"])


## Take the larger half when empty-handed. Otherwise place exactly one.
func right_click(box: int, index: int) -> bool:
	if not _valid(box, index):
		return false
	if not hand().is_empty():
		return _deposit(box, index, 1)
	var cell := slot(box, index)
	if cell.is_empty():
		return false
	var rest: int = cell["count"] >> 1
	_state["hand"] = _stack(cell["id"], cell["count"] - rest)
	_state["grids"][box][index] = _stack(cell["id"], rest)
	return true


func _deposit(box: int, index: int, count: int) -> bool:
	var held := hand()
	var cell := slot(box, index)
	if cell.get("id", held["id"]) != held["id"]:
		return false
	var old: int = cell.get("count", 0)
	var moved := mini(stack_limit() - old, count)
	if moved == 0:
		return false
	_state["grids"][box][index] = _stack(held["id"], old + moved)
	_state["hand"] = _stack(held["id"], held["count"] - moved)
	return true


## Shift-click keeps any excess at the source and never touches the cursor.
func quick_transfer(box: int, index: int) -> int:
	var cell := slot(box, index)
	if cell.is_empty():
		return 0
	var moved := add_item(1 - box, cell["id"], cell["count"])
	_state["grids"][box][index] = _stack(cell["id"], cell["count"] - moved)
	return moved


func stow(box: int = BAG) -> int:
	var held := hand()
	if held.is_empty():
		return 0
	var moved := add_item(box, held["id"], held["count"])
	_state["hand"] = _stack(held["id"], held["count"] - moved)
	return moved


func _amounts_ok(amounts: Dictionary) -> bool:
	if amounts.is_empty():
		return false
	for id in amounts:
		if not _valid_id(id) or typeof(amounts[id]) != TYPE_INT:
			return false
		if amounts[id] <= 0 or amounts[id] > MAX_UNITS:
			return false
	return true


## Simulate the entire batch on a private copy. Input slots can become output slots.
## The cursor and other grid are never used as ingredients.
func _plan(cost: Dictionary, products: Dictionary, times: int, box: int) -> Array:
	if not _valid(box, 0) or times < 1 or times > MAX_BATCH:
		return []
	if not _amounts_ok(cost) or not _amounts_ok(products):
		return []
	var grid: Array = _state["grids"][box].duplicate(true)
	for id in cost:
		var needed: int = cost[id] * times
		for i in range(grid.size()):
			if grid[i].get("id", "") != id:
				continue
			var taken := mini(needed, grid[i]["count"])
			grid[i] = _stack(id, grid[i]["count"] - taken)
			needed -= taken
			if needed == 0:
				break
		if needed > 0:
			return []
	for id in products:
		var amount: int = products[id] * times
		if _insert(grid, id, amount) != amount:
			return []
	return grid


func can_craft(cost: Dictionary, products: Dictionary, times: int = 1, box: int = BAG) -> bool:
	return not _plan(cost, products, times, box).is_empty()


func craft(cost: Dictionary, products: Dictionary, times: int = 1, box: int = BAG) -> bool:
	var planned := _plan(cost, products, times, box)
	if planned.is_empty():
		return false
	_state["grids"][box] = planned
	return true


## Count per item, including any units still on the cursor.
func totals() -> Dictionary:
	var result := {}
	for grid in [_state["grids"][BAG], _state["grids"][CHEST], [hand()]]:
		for cell in grid:
			if not cell.is_empty():
				var id: String = cell["id"]
				result[id] = result.get(id, 0) + cell["count"]
	return result


## Pass recipe dictionaries only for a committed craft.
func conserved(before: Dictionary, cost: Dictionary = {}, products: Dictionary = {},
		times: int = 1) -> bool:
	if times < 1 or times > MAX_BATCH:
		return false
	if not cost.is_empty() or not products.is_empty():
		if not _amounts_ok(cost) or not _amounts_ok(products):
			return false
	var expected := before.duplicate()
	for id in cost:
		var left: int = expected.get(id, 0) - cost[id] * times
		if left < 0:
			return false
		if left == 0:
			expected.erase(id)
		else:
			expected[id] = left
	for id in products:
		expected[id] = expected.get(id, 0) + products[id] * times
	return expected == totals()


func export_json() -> String:
	return JSON.stringify(_state)


## Godot parses JSON numbers as floats. Accept only whole values in range.
func _whole(value: Variant, upper: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	return value >= 1 and value <= upper and value == int(value)


func _normalize(cell: Variant, limit: int) -> bool:
	if typeof(cell) != TYPE_DICTIONARY:
		return false
	if cell.is_empty():
		return true
	if cell.size() != 2 or not _valid_id(cell.get("id")) or not _whole(cell.get("count"), limit):
		return false
	cell["count"] = int(cell["count"])
	return true


## Validate the decoded copy in full before replacing the live state.
func import_json(text: String) -> bool:
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parser.data
	if data.size() != 6 or not _whole(data.get("version"), 1):
		return false
	if not _whole(data.get("max_stack"), MAX_UNITS):
		return false
	data["version"] = 1
	data["max_stack"] = int(data["max_stack"])
	if not _normalize(data.get("hand"), data["max_stack"]):
		return false
	for key in ["width", "height", "grids"]:
		if typeof(data.get(key)) != TYPE_ARRAY or data[key].size() != 2:
			return false
	for box in [BAG, CHEST]:
		for key in ["width", "height"]:
			if not _whole(data[key][box], MAX_SIDE):
				return false
			data[key][box] = int(data[key][box])
		var count: int = data["width"][box] * data["height"][box]
		if typeof(data["grids"][box]) != TYPE_ARRAY or data["grids"][box].size() != count:
			return false
		for cell in data["grids"][box]:
			if not _normalize(cell, data["max_stack"]):
				return false
	_state = data
	return true
