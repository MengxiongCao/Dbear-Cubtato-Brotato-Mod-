extends Node

var content_loader: Resource
var _shop_badges: Script


func _init() -> void:
	var root: String = get_script().resource_path.get_base_dir()
	var loader: Script = load(root + "/loader/content_loader.gd")
	if loader != null:
		content_loader = loader.new()
		content_loader.register_scripts(root + "/loader/content_loader.tres")


func _ready() -> void:
	_shop_badges = load(get_script().resource_path.get_base_dir() + "/extensions/ui/shop_gain_badges.gd")
	get_tree().connect("node_added", self, "_on_node_added")


func _on_node_added(node: Node) -> void:
	if node.filename == "res://ui/menus/shop/shop.tscn" or node.filename == "res://ui/menus/shop/coop_shop.tscn":
		node.connect("ready", self, "_attach_shop_badges", [node], CONNECT_ONESHOT)


func _attach_shop_badges(shop: Node) -> void:
	shop.add_child(_shop_badges.new())
