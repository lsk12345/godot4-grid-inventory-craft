# Godot 4 网格背包与配方合成

[English](README.md) · [MIT 许可](LICENSE) · Micky · Godot 4.3

把拖拽分堆、跨箱转移和批量合成接入 2D 游戏。模型只需一个 GDScript 文件，无需场景或自动加载项。演示用一个 Control 的 `_draw()` 绘制 18 格背包、6 格储物箱和 3 张配方卡。

![15 根木头分成 7 根和手持的 8 根，右侧是三配方工作台](docs/preview.png)

## 一分钟试用

1. **完整仓库**可直接导入 `project.godot`，按 **F5** 启动。使用 **AssetLib 或 ZIP 包**时，把 `addons/grid_inventory_craft/` 放入项目的 `addons/` 目录，并保留许可证。
2. 打开 [demo.tscn](addons/grid_inventory_craft/demo.tscn)，按 **F6**。启用插件后也可从 **项目 → 工具 → Open Grid Inventory & Crafting Demo** 打开场景。直接运行场景无需启用插件。
3. 右键点背包左下角的 15 根木头，原位留下 7 根，鼠标拿起 8 根。在空槽连点两次右键放下 2 根，再左键放下余下的 6 根。

| 操作 | 效果 |
| --- | --- |
| 左键拖放或点选两次 | 移动或交换。相同物品合并至 20 件，溢出部分留在手中。 |
| 右键 | 空手取一半，奇数向上取整。有物品时每次放 1 件。 |
| Shift + 左键 | 优先补满另一容器中的同类堆叠，放不下的留在原位。 |
| Esc | 依次尝试收回背包和箱子，剩余物品仍由鼠标持有。 |
| Craft ×1 / ×5 | 使用背包材料合成木板、铁锭或木箱。整批材料或空间不足时不改变库存。 |
| Save / Load / Reset | 在内存中保存快照、恢复快照或重置演示。关闭场景后快照失效。 |

## 接入自己的项目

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

`Inventory.new(列数, 行数, 堆叠上限, 箱子列数, 箱子行数)` 默认使用 `6, 3, 20, 6, 1`。每边 1–128 格，共用堆叠上限 1–1,000,000。格子从 0 开始逐行编号。`configure()` 会以新尺寸重置两个容器。

- `add_item(box, id, count)`、`quick_transfer(box, index)` 和 `stow(box)` 返回实际移动的数量。`slot(box, index)` 和 `hand()` 返回副本。
- `can_craft(cost, output, times, box)` 与 `craft()` 共用同一套校验。默认在背包合成一批。材料和产物都用非空字典表示，物品 ID 对应正整数数量。合成只读写选中的容器，可复用消耗材料后腾出的格子，不扣鼠标手中的物品。
- `totals()` 按物品种类统计两个容器和鼠标手中的总量。移动后调用 `conserved(before)`。合成成功后，按示例传入材料、产物和批次数。
- `export_json()` 返回带版本号的字符串，保存尺寸、容量、两个网格和鼠标状态。`import_json(text)` 校验整份快照后才替换当前状态。可将字符串接入自己的存档系统。

完整仓库含边界用例和 5,000 步固定种子随机测试。在仓库根目录运行 `godot --headless --path . --script res://tests/inventory_test.gd`。

## 选择独立组件或完整农场

| 功能 | Grid Inventory & Crafting | [CozyForge · $9.99](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit) |
| --- | --- | --- |
| 工程形态 | MIT 独立组件与工作台演示 | 可玩、可编辑的 Godot 4 种田经营工程 |
| 背包 | 双容器、分堆、转移与 JSON 快照 | 农场玩法中的拖拽背包 |
| 合成 | 三种示例配方，整批校验后提交 | 与种田循环相连的配方合成 |
| 种植 | 自行接入作物与场景 | 在游戏中种植和收获 |
| 许可 | 免费 MIT，保留署名及许可声明 | 商业模板，授权条款见 itch.io 商品页 |

[试玩 CozyForge — Godot 4 Farming, Drag-and-Drop Inventory & Crafting Starter Kit ($9.99)](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit)

## [全部七套 Godot 4 可玩源码模板](https://lsk12345.github.io/tools/godot-4-starter-kits.html)

每套 $9.99。点击名称进入对应的 itch.io 商品页。

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · 卡牌构筑与战斗
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · 弹幕生存
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · 回合制网格战棋与击退
- [NodeForge](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · 放置增量与技能树
- [DungeonForge](https://lsk12345.itch.io/dungeonforge-godot4-roguelike-kit) · 程序地牢与双摇杆冒险
- [TowerForge](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · 动态迷宫与协同塔防
- [CozyForge](https://lsk12345.itch.io/cozyforge-godot4-farming-inventory-kit) · 种田经营、背包拖拽与合成
