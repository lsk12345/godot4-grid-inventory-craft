@tool
extends EditorPlugin

const DEMO := "res://addons/grid_inventory_craft/demo.tscn"
const MENU := "Open Grid Inventory & Crafting Demo"


func _enter_tree() -> void:
	add_tool_menu_item(MENU, _open_demo)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)


func _open_demo() -> void:
	EditorInterface.open_scene_from_path(DEMO)
