extends SceneTree
## godot --headless --path . --script res://tests/inventory_test.gd

const Inventory := preload("res://addons/grid_inventory_craft/inventory_craft_model.gd")
const CASES := [
	[{"wood": 3}, {"plank": 2}],
	[{"ore": 2, "coal": 1}, {"ingot": 1}],
	[{"plank": 2, "ingot": 1}, {"crate": 1}],
	[{"crate": 1}, {"plank": 2, "ingot": 1}],
	[{"plank": 2}, {"wood": 3}],
	[{"ingot": 1}, {"ore": 2, "coal": 1}],
]
var _rng := 732031
var _errors := 0


func _next(bound: int) -> int:
	_rng = (48271 * _rng) % 2147483647
	return _rng % bound


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		_errors += 1


func _edges() -> void:
	var inv := Inventory.new(2, 1, 5, 1, 1)
	_check(inv.add_item(0, "wood", 8) == 8, "add")
	var before := inv.totals()
	_check(inv.right_click(0, 0) and inv.hand()["count"] == 3, "odd split")
	_check(inv.left_click(0, 1) and inv.hand()["count"] == 1, "overflow")
	_check(not inv.right_click(0, 1), "full")
	_check(inv.right_click(0, 0) and inv.hand().is_empty(), "place one")
	_check(inv.add_item(1, "wood", 4) == 4, "seed chest")
	before["wood"] += 4
	_check(inv.quick_transfer(0, 1) == 1 and inv.slot(0, 1)["count"] == 4, "partial shift")
	_check(inv.conserved(before), "stack totals")
	var snap := inv.export_json()
	_check(not inv.craft({"wood": 1}, {"iron": 2}), "no space")
	_check(not inv.craft({"wood": 4, "coal": 1}, {"iron": 1}), "missing second material")
	_check(not inv.craft({"wood": 7}, {"iron": 5, "coal": 6}), "second product overflows")
	_check(not inv.craft({"wood": 8}, {"iron": 1}), "chest excluded")
	_check(not inv.craft({"wood": -1}, {"iron": 1}), "negative cost")
	_check(not inv.craft({}, {"iron": 1}), "empty cost")
	_check(not inv.craft({"wood": 1}, {"iron": 0}), "zero product")
	_check(not inv.craft({"wood": 1}, {"iron": 1}, 0), "zero batch")
	_check(not inv.configure(0, 1, 8), "invalid size")
	_check(not inv.left_click(-1, 0) and not inv.right_click(0, -1), "invalid slot")
	_check(inv.export_json() == snap, "failed actions must roll back")
	_check(inv.craft({"wood": 3}, {"iron": 2}, 2), "reuse freed slot")
	_check(inv.conserved(before, {"wood": 3}, {"iron": 2}, 2), "recipe delta")
	_check(not inv.conserved(before), "detect missing recipe delta")
	inv.left_click(0, 0)
	_check(not inv.right_click(0, 1), "different type")
	_check(inv.left_click(0, 1) and inv.hand()["id"] == "wood", "swap")
	var saved := inv.export_json()
	var clone := Inventory.new()
	_check(clone.import_json(saved) and clone.export_json() == saved, "cursor round trip")
	var invalid: Dictionary = JSON.parse_string(saved)
	for amount in [0, -1, 0.5, 6, "4", true, null]:
		invalid["hand"]["count"] = amount
		_check(not clone.import_json(JSON.stringify(invalid)), "invalid count")
	for broken in ["{", "null", "[]", "{}", saved.replace('"version":1', '"version":2')]:
		_check(not clone.import_json(broken), "bad data")
	_check(clone.export_json() == saved, "import rollback")


## Independent ledger. Recompute from each slot and cursor, without using totals().
func _scan(inv: Variant) -> Dictionary:
	var tally := {}
	var items := [inv.hand()]
	for box in [0, 1]:
		for i in range(inv.columns_of(box) * inv.rows_of(box)):
			items.append(inv.slot(box, i))
	for cell in items:
		if not cell.is_empty():
			_check(cell["count"] > 0 and cell["count"] <= inv.stack_limit(), "stack bounds")
			tally[cell["id"]] = tally.get(cell["id"], 0) + cell["count"]
	return tally


func _randomized() -> void:
	var inv := Inventory.new()
	var committed := 0
	var rejected := 0
	var splits := 0
	var merges := 0
	var stats := [0, 0, 0, 0, 0, 0]
	for step in range(5000):
		if step % 100 == 0:
			inv.configure(4 + _next(4), 3, 6 + _next(15), 3, 2)
			for id in ["wood", "ore", "coal", "plank", "ingot", "crate"]:
				inv.add_item(0, id, 3 + _next(17))
		var before := _scan(inv)
		var expected := before.duplicate()
		var box := 1 if _next(4) == 0 else 0
		var index := _next(inv.columns_of(box) * inv.rows_of(box))
		var action := _next(6)
		stats[action] += 1
		if action == 0 or action == 1:
			var cursor := inv.hand()
			var cell := inv.slot(box, index)
			if inv.left_click(box, index) and not cursor.is_empty() and cell.get("id") == cursor["id"]:
				merges += 1
		elif action == 2:
			var empty := inv.hand().is_empty()
			if inv.right_click(box, index) and empty:
				splits += 1
		elif action == 3:
			inv.quick_transfer(box, index)
		elif action == 4:
			var recipe: Array = CASES[_next(CASES.size())]
			var times := 1 + _next(5)
			var snap := inv.export_json()
			var possible := inv.can_craft(recipe[0], recipe[1], times, box)
			_check(snap == inv.export_json(), "preview mutation")
			var ok := inv.craft(recipe[0], recipe[1], times, box)
			_check(ok == possible, "preview mismatch")
			if ok:
				committed += 1
				for id in recipe[0]:
					expected[id] -= times * recipe[0][id]
					if expected[id] == 0:
						expected.erase(id)
				for id in recipe[1]:
					expected[id] = expected.get(id, 0) + times * recipe[1][id]
				_check(inv.conserved(before, recipe[0], recipe[1], times), "craft totals")
			else:
				rejected += 1
				_check(snap == inv.export_json(), "partial craft")
		elif _next(2) == 0:
			inv.stow(box)
		else:
			var saved := inv.export_json()
			_check(inv.import_json(saved) and inv.export_json() == saved, "round trip")
		_check(inv.conserved(expected) and expected == _scan(inv), "ledger step %d" % step)
	_check(committed > 0 and rejected > 0 and splits > 0 and merges > 0, "operation coverage")
	print("5000 steps / left, left, right, shift, craft, stow or reload ", stats)
	print("Committed ", committed, " rejected ", rejected, " splits ", splits, " merges ", merges)


func _init() -> void:
	_edges()
	_randomized()
	print("Errors ", _errors)
	quit(1 if _errors else 0)
