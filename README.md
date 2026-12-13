# Grid Inventory & Crafting for Godot 4

[简体中文](README.zh-CN.md) · [MIT](LICENSE) · Micky · Godot 4.3

Add drag-and-drop stacks, a storage chest and batch crafting to a 2D game. The model is a single GDScript file with no scene or autoload dependency. The included Control draws an 18-slot backpack, six storage slots and three recipes in `_draw()`.

![Splitting 15 logs into stacks of 7 and 8 beside a three-recipe workbench](docs/preview.png)

## Try it in a minute

1. **Full repository** — Import `project.godot` and press **F5**. **AssetLib or ZIP** — Copy `addons/grid_inventory_craft/` into your project’s `addons/` folder and keep the license.
2. Open [demo.tscn](addons/grid_inventory_craft/demo.tscn) and press **F6**. Enabling the plugin adds **Project → Tools → Open Grid Inventory & Crafting Demo**. The scene also runs with the plugin disabled.
3. Right-click the 15 logs at the bottom left. Seven stay in the slot and eight follow the cursor. Right-click an empty slot twice to place two, then left-click to put down the other six.

| Input | Result |
| --- | --- |
| Drag or left-click twice | Move or swap stacks. Identical items merge up to 20. Overflow stays on the cursor. |
| Right-click | Take the larger half or deposit one item. |
| Shift + left-click | Fill matching stacks in the other grid first. Excess stays at the source. |
| Esc | Stow in the bag, then the chest. Any excess stays in hand. |
| Craft ×1 / ×5 | Make planks, ingots or crates from backpack items. A rejected batch changes nothing. |
| Save / Load / Reset | Save an in-memory snapshot, restore it, or reset the demo. The snapshot lasts for this session. |

## Reuse the model

```gdscript
const Inventory = preload("res://addons/grid_inventory_craft/inventory_craft_model.gd")

func _ready() -> void:
    var inv = Inventory.new(6, 3, 20, 6, 1)
    inv.add_item(Inventory.BAG, "wood", 15)
    inv.right_click(Inventory.BAG, 0)
    inv.left_click(Inventory.BAG, 1)
    var before = inv.totals()
    var cost = {"wood": 3}
    var output = {"plank": 2}
    if inv.craft(cost, output, 5):
        assert(inv.conserved(before, cost, output, 5))
        print(inv.totals())  # {"plank": 10}
```

`Inventory.new(columns, rows, max_stack, chest_columns, chest_rows)` accepts 1–128 cells per side and a shared stack limit of 1–1,000,000. Defaults are `6, 3, 20, 6, 1`. Indices start at zero and run across each row. Use `configure()` to reset both grids with new dimensions.

- `add_item(box, id, count)`, `quick_transfer(box, index)` and `stow(box)` return the number moved. Read copies via `slot(box, index)` and `hand()`.
- `can_craft(cost, output, times, box)` previews the same transaction as `craft()`. Both default to one batch in the bag. Supply nonempty dictionaries of item IDs and positive integer quantities. Each batch uses one grid. Inputs can free slots for outputs. The cursor never supplies ingredients.
- `totals()` includes both grids and the cursor. Check `conserved(before)` after a move. For a committed batch pass both recipe dictionaries and the multiplier as above.
- `export_json()` returns a versioned string with dimensions, capacity, both grids and the cursor. `import_json(text)` validates the entire snapshot before replacing state. Persist the string with your own save system.

Run the edge cases and 5,000 seeded steps from a full checkout with `godot --headless --path . --script res://tests/inventory_test.gd`.

## A component or a complete farm?

| Feature | Grid Inventory & Crafting | [CozyForge · $9.99](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit) |
| --- | --- | --- |
| Starting point | MIT component and a standalone workbench | Editable, playable Godot 4 farming project |
| Inventory | Two grids, stack splitting, transfers, JSON | Drag-and-drop inventory integrated with farm play |
| Crafting | Three sample recipes with atomic batch checks | Crafting connected to the farming loop |
| Farming | Bring your own crops and world | Grow and harvest crops in the included game |
| Terms | Free under MIT, retain the notice | Commercial template, see the itch.io license |

[Play CozyForge — Godot 4 Farming, Drag-and-Drop Inventory & Crafting Starter Kit ($9.99)](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit)

## [Seven playable Godot 4 source kits](https://lsk12345.github.io/tools/godot-4-starter-kits.html)

Each project is $9.99. Choose a genre to open its itch.io page.

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · Godot 4 Roguelike Deckbuilder Starter Kit
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · Godot 4 Bullet Heaven Vampire Survivors Template
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · Godot 4 Turn-Based Tactical Grid A* Knockback Template
- [NodeForge](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · Godot 4 Nodebuster Incremental Skill Tree Starter Kit
- [DungeonForge](https://lsk12345.itch.io/dungeonforge-godot4-roguelike-kit) · Godot 4 Procedural Dungeon Crawler & Twin-Stick Roguelike Kit
- [TowerForge](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · Godot 4 Dynamic Maze-Building & Synergy Tower Defense Kit
- [CozyForge](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit) · Godot 4 Farming, Drag-and-Drop Inventory & Crafting Starter Kit
